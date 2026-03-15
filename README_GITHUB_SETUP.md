# GitHub 仓库设置指南

## 方式一：通过浏览器创建（推荐）

1. 访问 https://github.com/new
2. 填写信息：
   - Repository name: `wechat-macos-proxy`
   - Description: `macOS 微信消息自动化工具 - 通过 GUI 自动化实现微信消息收发`
   - Public ✓
   - Add README: ❌ (已经有 README.md)
   - Add .gitignore: ❌ (已经有 .gitignore)
   - Choose a license: ❌ (已经有 LICENSE)
3. 点击 **Create repository**

## 方式二：通过 API 创建

```bash
curl -X POST \
  -H "Authorization: token YOUR_GITHUB_TOKEN" \
  -H "Accept: application/vnd.github.v3+json" \
  https://api.github.com/user/repos \
  -d '{
    "name": "wechat-macos-proxy",
    "description": "macOS 微信消息自动化工具",
    "private": false
  }'
```

## 推送代码

创建仓库后，运行以下命令推送代码：

```bash
cd ~/.openclaw/workspace/wechat-macos-proxy-github
git remote add origin https://github.com/chairmanmiao/wechat-macos-proxy.git
git branch -M main
git push -u origin main
```

## 验证

推送成功后访问：
https://github.com/chairmanmiao/wechat-macos-proxy
