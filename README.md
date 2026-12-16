# 扣费前（暂定名）· iOS 原生版

订阅 + 银行卡管理 App。Swift + SwiftUI 原生开发，Windows 上用 VS Code 写代码，
GitHub Actions macOS 云端编译，TestFlight 装到 iPhone 试用。

## 技术栈

- 语言 / UI：Swift + SwiftUI（iOS 17+）
- 数据：SwiftData（本地优先，无服务器）
- 完整卡号：Keychain + 面容 ID，平时只显示尾号，不存支付密码和 CVV
- 提醒：UserNotifications 本地通知（扣费前 / 试用结束 / 信用卡还款日）
- 工程生成：XcodeGen（`project.yml` 生成 `.xcodeproj`，不在 Windows 手改工程文件）
- 编译发布：GitHub Actions（macos 机器）→ TestFlight → App Store

## 在 Windows 上怎么开发

1. 用 VS Code 打开本文件夹，右下角提示安装推荐扩展时点安装（Swift 官方扩展等）。
2. 改 `App/`、`Views/`、`Models/`、`Services/` 里的 Swift 文件。
3. 提交并推送到 GitHub，Actions 会自动在 macOS 机器上编译检查。
4. 编译通过后走 TestFlight 流程，在 iPhone 上安装试用。

注意：Windows 上没有 iOS 模拟器和 SwiftUI 预览，界面效果以
`../subscription-app-design/` 里的参考图为准，真机效果看 TestFlight 版。

## 目录

- `App/` App 入口与根视图（悬浮胶囊导航）
- `Views/` 首页卡片堆叠、扣费日历、银行卡钱包、添加订阅
- `Models/` SwiftData 数据模型（订阅、银行卡）
- `Services/` Keychain 卡号存储等服务
- `project.yml` XcodeGen 工程定义（改 Bundle ID、版本号在这里）
- `.github/workflows/ios.yml` 云端编译流水线

## 发布前要准备

- Apple Developer 账号（99 美元/年，上 TestFlight / App Store 时才需要）
- 定稿 App 名字与图标（当前「扣费前」和蓝色均为暂定）
- App Store 截图、隐私政策页面（卡号只存本地，要在隐私说明里写清）
