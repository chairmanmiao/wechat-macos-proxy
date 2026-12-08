#!/bin/bash
# WeChat macOS Proxy 主脚本

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/config.sh"

# 使用说明
usage() {
    echo "WeChat macOS Proxy - 微信代聊助手"
    echo ""
    echo "用法:"
    echo "  $0 listen                          # 启动消息监听模式"
    echo "  $0 send \"联系人\" \"消息内容\"      # 发送消息给指定联系人"
    echo "  $0 read \"联系人\"                  # 读取指定联系人的最新消息"
    echo "  $0 check                           # 快速检查是否有新消息"
    echo "  $0 stop                            # 停止监听模式"
    echo "  $0 test                            # 测试微信连接"
    echo "  $0 batch-send <csv文件>            # 批量发送消息（CSV格式: 联系人,消息）"
    echo "  $0 export \"联系人\" [数量]         # 导出聊天记录为Markdown"
    echo ""
    echo "示例:"
    echo "  $0 send \"张三\" \"晚上一起吃饭吗？\""
    echo "  $0 read \"李四\""
    echo "  $0 batch-send ./contacts.csv       # CSV格式: 联系人,消息内容"
    echo "  $0 export \"工作群\" 50             # 导出最近50条消息"
}

# 测试微信连接
cmd_test() {
    log "测试微信连接..."
    check_peekaboo
    
    if check_wechat_running; then
        log "✓ 微信正在运行"
        
        # 尝试激活微信
        focus_wechat
        sleep 1
        
        # 截图测试
        local screenshot_path="$TEMP_DIR/test_screenshot.png"
        screenshot "$screenshot_path"
        if [ -f "$screenshot_path" ]; then
            log "✓ 截图成功: $screenshot_path"
            log "请检查截图是否正确显示微信界面"
            return 0
        else
            log "✗ 截图失败"
            return 1
        fi
    else
        log "✗ 微信未运行"
        return 1
    fi
}

# 把联系人名转成可安全用于文件名/目录名的字符串（去掉路径分隔符等）
safe_filename() {
    local name
    name=$(printf '%s' "$1" | tr '/\\:*?"<>|' '_')
    name="${name#"${name%%[!.]*}"}"   # 去掉开头的点，避免 .. 与隐藏文件
    [ -z "$name" ] && name="_"
    printf '%s' "$name"
}

# 校验当前打开的聊天确实是目标联系人（借助 peekaboo see --analyze）。
# 无法确认时视为失败，避免把消息发给错误的人。
# 设置 WECHAT_SKIP_VERIFY=1 可跳过（风险自负）。
verify_chat_opened() {
    local contact_name="$1"
    [ "${WECHAT_SKIP_VERIFY:-0}" = "1" ] && return 0

    local shot="$TEMP_DIR/verify_$(date +%s).png"
    screenshot "$shot" > /dev/null || return 1

    local answer
    answer=$(peekaboo see --path "$shot" --analyze "当前微信聊天窗口顶部显示的聊天对象名称是否为「${contact_name}」？只回答 YES 或 NO。" 2>/dev/null </dev/null)
    rm -f "$shot"

    if printf '%s' "$answer" | tr '[:lower:]' '[:upper:]' | grep -q '^[[:space:]]*YES'; then
        return 0
    fi
    log "✗ 无法确认已打开与「$contact_name」的聊天（可设置 WECHAT_SKIP_VERIFY=1 跳过校验）"
    return 1
}

# 查找联系人并打开聊天；失败返回非 0
cmd_find_and_click_chat() {
    local contact_name="$1"
    log "查找联系人: $contact_name"
    
    focus_wechat
    sleep 1
    
    # 打开搜索 (Cmd+F)
    log "打开搜索..."
    peekaboo hotkey --keys "cmd,f" --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
    sleep 0.8
    
    # 输入联系人名称
    log "输入搜索关键词: $contact_name"
    peekaboo type "$contact_name" --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
    sleep 1
    
    # 按回车选中第一个搜索结果
    log "选中搜索结果..."
    peekaboo press return --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
    sleep 0.8
    
    # 旧版会再按一次回车；若输入框里有未发送草稿，第二次回车会把草稿发出去，
    # 因此默认不再按，需要时设置 WECHAT_DOUBLE_ENTER=1 恢复旧行为
    if [ "${WECHAT_DOUBLE_ENTER:-0}" = "1" ]; then
        log "打开聊天..."
        peekaboo press return --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
        sleep 1
    fi
    
    # 关闭搜索框（如果还在）
    peekaboo press escape --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
    sleep 0.5
    
    if ! verify_chat_opened "$contact_name"; then
        return 1
    fi
    log "已打开与 $contact_name 的聊天"
    return 0
}

# 在当前已打开的聊天中输入并发送消息
type_and_send_message() {
    local message="$1"
    
    # 点击输入框区域（屏幕底部中央）
    log "聚焦输入框..."
    peekaboo click --coords 960,750 --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
    sleep 0.5
    
    log "输入消息: $message"
    peekaboo type "$message" --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
    sleep 0.5
    
    log "发送消息..."
    peekaboo press return --app "$WECHAT_APP_NAME" 2>/dev/null </dev/null
    sleep 0.5
}

# 发送消息
cmd_send() {
    local contact_name="$1"
    local message="$2"
    
    if [ -z "$contact_name" ] || [ -z "$message" ]; then
        echo "错误: 需要提供联系人和消息内容"
        usage
        exit 1
    fi
    
    log "准备发送消息给 $contact_name"
    check_peekaboo
    check_wechat_running || exit 1
    
    # 打开并确认聊天；失败则不发送
    if ! cmd_find_and_click_chat "$contact_name"; then
        log "✗ 未发送：没有打开目标聊天"
        exit 1
    fi
    sleep 1.5
    
    type_and_send_message "$message"
    log "✓ 消息已发送"
}

# 读取最新消息
cmd_read() {
    local contact_name="$1"
    
    if [ -z "$contact_name" ]; then
        echo "错误: 需要提供联系人名称"
        exit 1
    fi
    
    log "读取 $contact_name 的最新消息"
    check_peekaboo
    check_wechat_running || exit 1
    
    # 查找并点击联系人
    cmd_find_and_click_chat "$contact_name" || exit 1
    sleep 1
    
    # 截图聊天区域
    local chat_screenshot="$TEMP_DIR/chat_$(safe_filename "$contact_name")_$(date +%s).png"
    screenshot "$chat_screenshot"
    
    log "✓ 已截图聊天界面: $chat_screenshot"
    log "提示: 可以使用 peekaboo see --analyze 来分析消息内容"
    
    # 返回截图路径
    echo "CHAT_SCREENSHOT:$chat_screenshot"
}

# 检查新消息（红点检测）
cmd_check() {
    log "检查新消息..."
    check_peekaboo
    check_wechat_running || exit 1
    
    focus_wechat
    sleep 0.5
    
    # 截图聊天列表面板
    local list_screenshot="$TEMP_DIR/chat_list_$(date +%s).png"
    screenshot "$list_screenshot"
    
    log "已截图聊天列表: $list_screenshot"
    
    # 使用 see 命令分析（可以尝试检测红点或新消息提示）
    local analysis_output="$TEMP_DIR/analysis_$(date +%s).txt"
    peekaboo see --path "$list_screenshot" --analyze "找出有新消息的聊天，列出联系人名称和新消息数量" > "$analysis_output" 2>/dev/null
    
    if [ -f "$analysis_output" ] && [ -s "$analysis_output" ]; then
        log "分析结果:"
        cat "$analysis_output"
    else
        log "未检测到新消息或分析失败"
    fi
}

# 监听模式
cmd_listen() {
    log "启动监听模式 (模式: $MODE)"
    check_peekaboo
    check_wechat_running || exit 1
    
    # 创建 PID 文件
    echo $$ > "$TEMP_DIR/listener.pid"
    trap 'rm -f "$TEMP_DIR/listener.pid"' EXIT
    trap 'exit 0' INT TERM
    log "监听进程 PID: $$"
    
    log "按 Ctrl+C 停止监听"
    echo ""
    
    local last_check_time=0
    
    while [ -f "$TEMP_DIR/listener.pid" ]; do
        current_time=$(date +%s)
        
        # 按间隔检查
        if [ $((current_time - last_check_time)) -ge "$CHECK_INTERVAL" ]; then
            last_check_time=$current_time
            
            # 截图并分析
            focus_wechat
            sleep 0.5
            
            local screenshot_path="$TEMP_DIR/listen_$(date +%s).png"
            screenshot "$screenshot_path"
            
            # 分析是否有新消息（简化实现）
            # 实际实现中这里应该调用更复杂的检测逻辑
            log "[$(date '+%H:%M:%S')] 检查新消息..."
        fi
        
        sleep 1
    done
    
    log "监听已停止"
}

# 停止监听
cmd_stop() {
    if [ -f "$TEMP_DIR/listener.pid" ]; then
        local pid
        pid=$(cat "$TEMP_DIR/listener.pid")
        rm -f "$TEMP_DIR/listener.pid"
        # PID 可能已被其他进程复用，只终止确实是本脚本的进程
        if [[ "$pid" =~ ^[0-9]+$ ]] && ps -p "$pid" -o command= 2>/dev/null | grep -q "wechat_proxy.sh"; then
            log "停止监听进程: $pid"
            kill "$pid" 2>/dev/null
            log "✓ 监听已停止"
        else
            log "监听进程已不存在（已清理残留 PID 文件）"
        fi
    else
        log "没有正在运行的监听进程"
    fi
}

# 批量发送消息
cmd_batch_send() {
    local csv_file="$1"
    
    if [ -z "$csv_file" ] || [ ! -f "$csv_file" ]; then
        echo "错误: 需要提供有效的 CSV 文件路径"
        echo "CSV 格式: 联系人名称,消息内容"
        echo "示例:"
        echo "  张三,晚上一起吃饭吗？"
        echo "  李四,明天会议改到下午"
        exit 1
    fi
    
    log "开始批量发送消息，数据源: $csv_file"
    check_peekaboo
    check_wechat_running || exit 1
    
    local total=0
    local success=0
    local failed=0
    
    # 读取 CSV 文件（用 fd 3，避免循环内命令吞掉 stdin；兼容末行无换行）
    while IFS=',' read -r contact message <&3 || [ -n "$contact" ]; do
        # 去除前后空白（含 Windows 换行产生的 \r）
        contact=$(printf '%s' "$contact" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        message=$(printf '%s' "${message:-}" | sed 's/^[[:space:]]*//;s/[[:space:]]*$//')
        
        # 跳过空行和注释行
        if [ -z "$contact" ] || [[ "$contact" =~ ^# ]]; then
            contact=""
            continue
        fi
        
        total=$((total + 1))
        
        if [ -z "$message" ]; then
            failed=$((failed + 1))
            log "[$total] $contact: 消息为空，已跳过"
            contact=""
            continue
        fi
        
        log "[$total] 发送给 $contact: $message"
        
        # 打开并确认聊天；失败则不发送
        if cmd_find_and_click_chat "$contact" &>/dev/null; then
            sleep 1.5
            type_and_send_message "$message" &>/dev/null
            sleep 1
            success=$((success + 1))
            log "  ✓ 发送成功"
        else
            failed=$((failed + 1))
            log "  ✗ 发送失败（未能确认打开目标聊天，已跳过）"
        fi
        
        contact=""
        # 间隔避免触发风控
        sleep 2
    done 3< "$csv_file"
    
    log ""
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    log "批量发送完成"
    log "总计: $total | 成功: $success | 失败: $failed"
    log "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
}

# 导出聊天记录
cmd_export() {
    local contact_name="$1"
    local message_count="${2:-30}"
    
    if [ -z "$contact_name" ]; then
        echo "错误: 需要提供联系人名称"
        echo "用法: $0 export \"联系人\" [消息数量]"
        exit 1
    fi
    
    # 数量必须是正整数（防止算术表达式注入）
    if ! [[ "$message_count" =~ ^[0-9]+$ ]] || [ "$message_count" -lt 1 ] || [ "$message_count" -gt 1000 ]; then
        echo "错误: 消息数量必须是 1-1000 的整数"
        exit 1
    fi
    
    log "导出 $contact_name 的聊天记录（最近 $message_count 条）"
    check_peekaboo
    check_wechat_running || exit 1
    
    # 打开聊天
    cmd_find_and_click_chat "$contact_name" || exit 1
    sleep 2
    
    # 创建导出目录（联系人名经过清洗，防止路径穿越）
    local safe_name
    safe_name=$(safe_filename "$contact_name")
    local export_dir="$TEMP_DIR/export/$safe_name"
    mkdir -p "$export_dir"
    
    local timestamp=$(date '+%Y%m%d_%H%M%S')
    local md_file="$export_dir/${safe_name}_${timestamp}.md"
    
    # Markdown 头部
    cat > "$md_file" << EOF
# $contact_name 聊天记录

- 导出时间: $(date '+%Y-%m-%d %H:%M:%S')
- 消息数量: $message_count
- 导出工具: WeChat macOS Proxy

---

EOF
    
    log "正在截图聊天记录..."
    
    # 滚动并截图
    local screenshot_count=0
    local max_screenshots=$((message_count / 10 + 1))
    
    for i in $(seq 1 $max_screenshots); do
        local screenshot_path="$export_dir/chat_${i}.png"
        screenshot "$screenshot_path"
        
        if [ -f "$screenshot_path" ]; then
            screenshot_count=$((screenshot_count + 1))
            echo "![聊天记录 $i](./chat_${i}.png)" >> "$md_file"
            echo "" >> "$md_file"
            
            # 向上滚动查看更多历史消息
            peekaboo scroll --direction up --amount 5 --smooth --app "$WECHAT_APP_NAME" 2>/dev/null
            sleep 0.5
        fi
    done
    
    # 添加备注
    cat >> "$md_file" << EOF
---

## 备注

- 截图数量: $screenshot_count
- 如需提取文字内容，请使用 OCR 工具分析截图
- 原始图片位置: $export_dir

EOF
    
    log "✓ 聊天记录已导出"
    log "  Markdown 文件: $md_file"
    log "  截图文件夹: $export_dir"
    log ""
    log "提示: 使用以下命令查看"
    log "  open \"$md_file\""
    
    # 返回文件路径
    echo "EXPORT_MD:$md_file"
    echo "EXPORT_DIR:$export_dir"
}

# 主命令分发
case "${1:-}" in
    test)
        cmd_test
        ;;
    send)
        shift
        cmd_send "$@"
        ;;
    batch-send)
        shift
        cmd_batch_send "$@"
        ;;
    read)
        shift
        cmd_read "$@"
        ;;
    check)
        cmd_check
        ;;
    listen)
        cmd_listen
        ;;
    stop)
        cmd_stop
        ;;
    export)
        shift
        cmd_export "$@"
        ;;
    *)
        usage
        exit 1
        ;;
esac
