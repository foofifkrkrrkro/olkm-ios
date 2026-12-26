# OLKM iPad 客户端

Moustache 工作室 · OLKM 团队的 OLKM 账号系统原生 iPad/iPhone 客户端。

## 说明

- 客户端直接接入 OLKM 账号系统同一套服务端与数据库，与网页账号完全互通：网页注册的账号可以在客户端登录，客户端注册的账号也能在网页登录。
- 密码只在客户端提交到官方 HTTPS 域名，不经过任何第三方。
- 令牌（access / refresh）存放在系统钥匙串（Keychain）。

## 功能

- 登录（用户名 / 昵称 / 注册邮箱三种凭据）、邮箱二次验证
- 忘记昵称：登录框可切换为用邮箱登录
- 忘记密码：邮箱验证码重置
- 注册：用户名 + 邮箱 + 密码 + 昵称 → 邮箱验证码验证
- 账号资料、修改昵称、修改密码
- 登录设备列表与远程下线
- 应用商城、应用详情、兑换码开通、已拥有应用
- 活动日志

## 构建

工程使用 XcodeGen 描述，`project.yml` 是唯一工程定义，仓库里不提交 `.xcodeproj`。

本地（有 Xcode 时）：

```bash
brew install xcodegen
xcodegen generate
open OLKM.xcodeproj
```

云端（无需 Mac）：
推送到 `main` 后，GitHub Actions 会在 macOS runner 上生成工程并编译出未签名 ipa，产物为 `OLKM-unsigned-ipa`。

## 签名安装

Actions 产出的是未签名 ipa。下载后使用你自己的签名证书（导入 p12 与描述文件）完成签名，再安装到设备。

注意：Ad Hoc / 开发描述文件必须包含目标设备的 UDID，否则安装会失败。

## 接口

服务端接口前缀：`/api`，客户端标识请求头 `x-olkm-client-id` / `x-olkm-client-key` 为公开标识，内置在客户端中。
