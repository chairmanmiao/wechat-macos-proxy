#!/bin/bash
# 回归测试：用假的 peekaboo/osascript 等命令验证 wechat_proxy.sh 的关键行为。
# 不需要微信、peekaboo 或任何系统权限。运行：tests/test_proxy.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$(mktemp -d)"
STUBS="$WORK/stubs"
mkdir -p "$STUBS"
trap 'rm -rf "$WORK"; [ -n "${SLEEP_PID:-}" ] && kill "$SLEEP_PID" 2>/dev/null' EXIT

for c in osascript open sleep pgrep; do printf '#!/bin/bash\nexit 0\n' > "$STUBS/$c"; done
cat > "$STUBS/screencapture" <<'S'
#!/bin/bash
eval "last=\${$#}"; : > "$last"
S
cat > "$STUBS/peekaboo" <<'S'
#!/bin/bash
echo "peekaboo $*" >> "$CALLS"
case "$1" in
    image) while [ $# -gt 0 ]; do [ "$1" = "--path" ] && : > "$2"; shift; done ;;
    see)   echo "${STUB_SEE_ANSWER:-NO}" ;;
esac
exit 0
S
chmod +x "$STUBS"/*

export PATH="$STUBS:$PATH"
export CALLS="$WORK/calls.log"
export WECHAT_PROXY_TMP="$WORK/tmp"
PROXY="$ROOT/scripts/wechat_proxy.sh"

pass=0; fail=0
ok()   { pass=$((pass+1)); echo "  ✓ $1"; }
bad()  { fail=$((fail+1)); echo "  ✗ $1"; }
assert() { if eval "$2"; then ok "$1"; else bad "$1"; fi; }
reset() { : > "$CALLS"; }
typed() { grep -c "peekaboo type $1 " "$CALLS"; }

echo "▶ 联系人未确认时不发送"
reset; STUB_SEE_ANSWER=NO "$PROXY" send "不存在的人" "机密内容" >/dev/null 2>&1; code=$?
assert "send 退出码非 0" "[ $code -ne 0 ]"
assert "消息未被输入" "[ \$(typed 机密内容) -eq 0 ]"

echo "▶ 联系人确认后正常发送"
reset; STUB_SEE_ANSWER=YES "$PROXY" send "张三" "你好" >/dev/null 2>&1; code=$?
assert "send 退出码为 0" "[ $code -eq 0 ]"
assert "消息被输入一次" "[ \$(typed 你好) -eq 1 ]"
assert "默认只按一次回车选中搜索结果（外加发送一次）" "[ \$(grep -c 'press return' \"$CALLS\") -eq 2 ]"

echo "▶ batch-send"
printf '甲,第一条\n乙,最后一条无换行' > "$WORK/a.csv"
reset; out=$(STUB_SEE_ANSWER=YES "$PROXY" batch-send "$WORK/a.csv" 2>&1)
assert "末行无换行也会发送（总计 2 成功 2）" "echo \"$out\" | grep -q '总计: 2 | 成功: 2 | 失败: 0'"
reset; out=$(STUB_SEE_ANSWER=NO "$PROXY" batch-send "$WORK/a.csv" 2>&1)
assert "无法确认联系人时失败计数正确（失败 2）" "echo \"$out\" | grep -q '成功: 0 | 失败: 2'"
assert "无法确认时没有输入任何消息" "[ \$(grep -c 'peekaboo type 第一条\\|peekaboo type 最后一条' \"$CALLS\") -eq 0 ]"
printf '丙,带CRLF\r\n' > "$WORK/b.csv"
reset; STUB_SEE_ANSWER=YES "$PROXY" batch-send "$WORK/b.csv" >/dev/null 2>&1
assert "CRLF 行尾被去除" "! grep -q \$'\\r' \"$CALLS\""

echo "▶ export 参数校验与路径安全"
MARK="$WORK/pwn_marker"
reset; STUB_SEE_ANSWER=YES "$PROXY" export "t" "x[\$(touch $MARK)]" >/dev/null 2>&1; code=$?
assert "非法数量被拒绝" "[ $code -ne 0 ]"
assert "算术注入未执行" "[ ! -e \"$MARK\" ]"
reset; STUB_SEE_ANSWER=YES "$PROXY" export "../../escape" 1 >/dev/null 2>&1
assert "联系人名中的 ../ 不会穿越导出目录" "[ ! -e \"$WORK/escape\" ] && [ ! -e \"$WORK/tmp/../../escape\" ]"

echo "▶ read 联系人名含 /"
reset; out=$(STUB_SEE_ANSWER=YES "$PROXY" read "A/B" 2>&1)
path=$(echo "$out" | sed -n 's/^CHAT_SCREENSHOT://p' | tr -d '\r')
assert "截图落在临时目录根下（无多余子目录）" "[ \"\$(dirname \"$path\")\" = \"$WORK/tmp\" ]"

echo "▶ 临时目录权限"
perm=$(stat -f '%Lp' "$WORK/tmp" 2>/dev/null || stat -c '%a' "$WORK/tmp")
assert "目录权限为 700" "[ \"$perm\" = \"700\" ]"

echo "▶ stop 不误杀无关进程"
/bin/sleep 60 & SLEEP_PID=$!
echo "$SLEEP_PID" > "$WORK/tmp/listener.pid"
"$PROXY" stop >/dev/null 2>&1
assert "无关进程仍在运行" "kill -0 $SLEEP_PID 2>/dev/null"
assert "残留 PID 文件已清理" "[ ! -f \"$WORK/tmp/listener.pid\" ]"

echo
echo "通过 ${pass}，失败 ${fail}"
[ "$fail" -eq 0 ]
