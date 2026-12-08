# WeChat macOS Proxy

[![Version](https://img.shields.io/badge/version-1.1.2-blue.svg)](https://clawhub.ai/skills/wechat-macos-proxy)
[![ClawHub](https://img.shields.io/badge/ClawHub-Install-orange.svg)](https://clawhub.ai/skills/wechat-macos-proxy)
[![macOS](https://img.shields.io/badge/platform-macOS-black.svg)](https://www.apple.com/macos)
[![License](https://img.shields.io/badge/license-MIT-green.svg)](LICENSE)

让 AI 帮你操作微信。通过 macOS GUI 自动化技术，实现无需 API 的微信消息收发。

[English](#english) | [中文](#中文)

---

## 中文

### 📦 安装

#### 方式一：通过 ClawHub 安装（推荐）

```bash
clawhub install wechat-macos-proxy
```

📎 **ClawHub 页面**: https://clawhub.ai/skills/wechat-macos-proxy

#### 方式二：通过 GitHub 安装

```bash
# 克隆仓库
git clone https://github.com/chairmanmiao/wechat-macos-proxy.git

# 移动到 OpenClaw skills 目录
mv wechat-macos-proxy ~/.openclaw/skills/
```

### 🔧 前置要求

```bash
# 安装 peekaboo
brew install steipete/tap/peekaboo

# 安装 jq
brew install jq

# 授予权限
open "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"
open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"
```

### 🚀 快速开始

```bash
# 测试连接
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh test

# 发送消息
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh send "文件传输助手" "Hello!"

# 批量发送（CSV 格式: 联系人,消息）
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh batch-send contacts.csv

# 导出聊天记录
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh export "张三" 50
```

### 📖 使用文档

详见 [SKILL.md](./SKILL.md)

---

## English

### ✨ Features

- **Send Messages** - Send messages to specified contacts
- **Read Messages** - Screenshot and analyze chat content
- **Batch Send** - Send messages from CSV file
- **Export Chat History** - Export chats as Markdown + screenshots
- **Check New Messages** - Detect unread message badges
- **Listen Mode** - Continuously monitor new messages (experimental)

### 📦 Installation

```bash
clawhub install wechat-macos-proxy
```

### 🔧 Requirements

- macOS 10.15+
- [peekaboo](https://peekaboo.boo) - `brew install steipete/tap/peekaboo`
- [jq](https://stedolan.github.io/jq/) - `brew install jq`
- WeChat for Mac

### 🚀 Quick Start

```bash
# Test connection
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh test

# Send message
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh send "Contact" "Hello!"

# Batch send from CSV
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh batch-send contacts.csv

# Export chat history
~/.openclaw/skills/wechat-macos-proxy/scripts/wechat_proxy.sh export "Contact" 50
```

---

## 🤝 贡献

欢迎提交 Issue 和 PR！

### 提交 Issue

- 🐛 Bug 报告
- 💡 功能建议
- 📖 文档改进

### 开发流程

1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 创建 Pull Request

---

## 📄 许可证

[MIT](LICENSE) © chairmanmiao

---

## ⚠️ 免责声明

此工具仅供学习和自动化个人微信使用，请遵守微信用户协议，不要用于 spam、骚扰或违反平台规则的操作。

---

## 🔗 相关链接

- [ClawHub 页面](https://clawhub.ai/skills/wechat-macos-proxy)
- [peekaboo 文档](https://peekaboo.boo)
- [问题反馈](../../issues)

---

## 安全与行为说明（v1.1.2 起）

- **发送前校验联系人**：`send` / `batch-send` / `read` / `export` 打开聊天后，会用 `peekaboo see --analyze` 确认窗口里确实是目标联系人；无法确认则**不发送**。需要跳过时设置 `WECHAT_SKIP_VERIFY=1`（风险自负）。
- 搜索选中后默认只按一次回车。如果你的环境需要旧的"两次回车"，设置 `WECHAT_DOUBLE_ENTER=1`（注意：输入框里有未发送草稿时会被发出）。
- 临时文件（截图、导出）存放在 `$TMPDIR/wechat_proxy-<uid>`，权限 700；可用 `WECHAT_PROXY_TMP` 指定其他目录。
- `export` 的消息数量必须是 1–1000 的整数。

## 测试

```bash
tests/test_proxy.sh   # 用假的 peekaboo 验证关键行为，无需微信
```
