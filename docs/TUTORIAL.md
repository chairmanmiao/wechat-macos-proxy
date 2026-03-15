# 使用教程

## 目录

- [快速开始](#快速开始)
- [完整功能指南](#完整功能指南)
- [使用场景示例](#使用场景示例)
- [常见问题](#常见问题)
- [故障排除](#故障排除)

---

## 快速开始

### 1. 安装

```bash
# 方式一：ClawHub（推荐）
clawhub install wechat-macos-proxy

# 方式二：GitHub
git clone https://github.com/chairmanmiao/wechat-macos-proxy.git
mv wechat-macos-proxy ~/.openclaw/skills/
```

### 2. 授权

首次使用需要授予两个权限：

```bash
# 打开系统设置
open "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
```

添加 **peekaboo** 到屏幕录制，添加 **终端** 到辅助功能。

### 3. 测试

```bash
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh test
```

看到 "✓ 截图成功" 表示配置正确。

### 4. 发送第一条消息

```bash
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh send "文件传输助手" "Hello World!"
```

---

## 完整功能指南

### 发送消息 `send`

给单个联系人发送消息。

```bash
wechat_proxy.sh send "联系人名称" "消息内容"

# 示例
wechat_proxy.sh send "张三" "晚上一起吃饭吗？"
wechat_proxy.sh send "李四" "明天会议改到下午3点"
```

**注意**：联系人名称必须完全匹配微信中的显示名。

---

### 批量发送 `batch-send`

从 CSV 文件批量发送消息，适合节日祝福、群发通知。

#### 创建 CSV 文件

```bash
cat > ./contacts.csv << EOF
# 这是注释行
张三,新年快乐！🎉
李四,新年快乐！🎉
王五,新年快乐！🎉
EOF
```

**CSV 格式**：
- 每行一条记录：`联系人名称,消息内容`
- 以 `#` 开头的行为注释
- 支持中文联系人

#### 执行批量发送

```bash
wechat_proxy.sh batch-send ./contacts.csv
```

**特点**：
- 自动间隔 2 秒，避免触发微信风控
- 显示发送进度和统计

---

### 读取消息 `read`

截图指定聊天的最新消息。

```bash
wechat_proxy.sh read "联系人名称"

# 示例
wechat_proxy.sh read "张三"
```

**输出**：
- 截图保存到 `/tmp/wechat_proxy/chat_联系人_时间戳.png`
- 可使用 AI 分析消息内容

---

### 导出聊天记录 `export`

导出聊天记录为 Markdown + 截图，适合备份重要对话。

```bash
# 导出最近 30 条（默认）
wechat_proxy.sh export "联系人名称"

# 导出最近 50 条
wechat_proxy.sh export "工作群" 50
```

**输出结构**：
```
/tmp/wechat_proxy/export/联系人名称/
├── 联系人名称_20260315_120000.md    # Markdown 索引
├── chat_1.png                        # 截图1
├── chat_2.png                        # 截图2
└── ...
```

**Markdown 内容包括**：
- 导出时间和消息数量
- 截图索引
- 备注信息

---

### 检查新消息 `check`

快速检查聊天列表是否有新消息（红点检测）。

```bash
wechat_proxy.sh check
```

**输出**：
- 聊天列表面板截图
- AI 分析结果（如果有新消息）

---

### 监听模式 `listen`（实验性）

持续监控新消息，可配合配置实现自动回复。

```bash
# 启动监听
wechat_proxy.sh listen

# 停止监听
wechat_proxy.sh stop
```

**配置**（编辑 `scripts/config.sh`）：
```bash
MODE="semi"                      # auto(全自动) | semi(建议) | manual(仅通知)
AUTO_REPLY_THRESHOLD=0.85        # 自动回复置信度阈值
CHECK_INTERVAL=5                 # 检查间隔（秒）
```

---

## 使用场景示例

### 场景1：群发节日祝福

```bash
# 创建祝福列表
cat > ./holiday.csv << EOF
家人群,祝大家新年快乐，万事如意！🎊
朋友群,新年快乐！今年也要一起出去玩～
同事群,新年快乐！工作顺利，身体健康！
EOF

# 批量发送
wechat_proxy.sh batch-send ./holiday.csv
```

### 场景2：定时提醒

配合 cron 使用：

```bash
# 每周五下午提醒开会
0 14 * * 5 ~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh send "工作群" " reminder: 下午3点周会"
```

### 场景3：备份重要聊天

```bash
# 导出和某人的全部聊天记录
wechat_proxy.sh export "重要客户" 100

# 查看导出文件
ls /tmp/wechat_proxy/export/重要客户/
```

### 场景4：自动回复常见问题

1. 开启监听模式
2. AI 检测到关键词（如"在吗"）
3. 生成回复建议："在的，有什么可以帮您？"
4. 用户确认后自动发送

---

## 常见问题

### Q1: 为什么发送失败？

**可能原因**：
- 微信未运行
- 权限未开启
- 联系人名称不匹配
- 微信窗口被最小化

**解决**：
```bash
# 检查权限
peekaboo permissions

# 测试连接
wechat_proxy.sh test
```

### Q2: 批量发送会触发微信风控吗？

**不会**。脚本自动间隔 2 秒，模拟人工操作。但建议：
- 单次批量不要超过 50 人
- 内容不要重复率太高
- 避免短时间内多次批量发送

### Q3: 可以读取图片和语音吗？

**不能**。当前版本只能：
- ✅ 读取文字消息（通过截图 + AI 识别）
- ❌ 无法解析图片内容
- ❌ 无法播放/转录语音

### Q4: 支持微信多账号吗？

**不完全支持**。如果需要切换账号：
1. 退出当前微信
2. 登录另一个账号
3. 重新运行脚本

---

## 故障排除

### 权限问题

```bash
# 检查状态
peekaboo permissions

# 预期输出：
# Screen Recording: Granted ✅
# Accessibility: Granted ✅
```

**修复**：
1. 系统设置 → 隐私与安全 → 屏幕录制 → 添加 peekaboo
2. 系统设置 → 隐私与安全 → 辅助功能 → 添加终端

### 找不到联系人

- 确保名称完全匹配（包括 emoji）
- 尝试使用备注名而非昵称
- 检查是否有同名联系人

### 消息发送失败

- 检查微信窗口是否在最前
- 增加 `sleep` 延迟时间
- 查看日志：`tail -f /tmp/wechat_proxy/wechat_proxy.log`

### 截图失败

```bash
# 手动测试
peekaboo image --mode screen --path /tmp/test.png

# 如果失败，检查权限
peekaboo permissions
```

---

## 进阶配置

### 自定义延迟

编辑 `scripts/config.sh`：

```bash
# 发送间隔（秒）
CHECK_INTERVAL=3

# 操作延迟（秒）
WECHAT_TIMEOUT=15
```

### 修改坐标

如果点击位置不准确（不同分辨率 Mac）：

```bash
# 编辑 config.sh
CHAT_LIST_X=150           # 聊天列表 X 坐标
INPUT_BOX_Y_OFFSET=60     # 输入框偏移
```

---

## 获取帮助

- 📖 [完整文档](https://github.com/chairmanmiao/wechat-macos-proxy/blob/main/README.md)
- 🐛 [提交 Issue](https://github.com/chairmanmiao/wechat-macos-proxy/issues)
- 💬 [Discussions](https://github.com/chairmanmiao/wechat-macos-proxy/discussions)

---

**最后更新**：2026-03-15
