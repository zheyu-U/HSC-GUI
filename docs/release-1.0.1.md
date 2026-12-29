# hsc 课程助手 v1.0.1

本版内置 hust-smartcourse-cli v1.6.0（`bb43ec6`）。[上游源码](https://github.com/xcdoge/hust-smartcourse-cli/tree/bb43ec6cf7f09ba6f8b21323d7ac988a7557306a)

## 更新内容

- 同一课程的不同教学班分别列出，课程快照和测验缓存按教学班核对。重新抓取课程结构时会一并更新附件。
- 视频尚未转码完成时，先处理其他视频，再等待重试。等待期间可以停止播放。
- 文档和交卷结果统计支持读取轮转日志。文档列表更新延迟时，仍会显示上游确认的完成数量。
- 账号密码登录遇到企业微信二次验证码时，界面会提示使用扫码登录。
- 增加 Intel 和 Apple 芯片通用的 macOS 版。

## 下载与升级

- Windows 10 / 11（x64）下载 `hsc-gui_1.0.1_windows_amd64.exe`，需要 WebView2。升级时先退出程序，在原文件夹替换 exe，保留旁边的 `state/`。
- macOS 12 及以上下载 `hsc-gui_1.0.1_darwin_universal.zip`，解压后将 `hsc-gui.app` 拖进「应用程序」。本版使用 ad-hoc 签名，首次打开可能需要在「系统设置 → 隐私与安全性」确认。[Apple 打开应用说明](https://support.apple.com/zh-cn/102445)
- Windows 排查问题可用 `hsc-gui-debug_1.0.1_windows_amd64.exe`。所有附件均可用 `SHA256SUMS.txt` 校验。

自动答题在整轮结束时保存答案。答题途中退出程序会丢失当轮尚未保存的答案。

## 验证

Windows Release 和 Debug 包均通过启动检查、Go 回归及与 CLI v1.6.0 的凭据互通测试。
macOS 包通过双架构和签名校验，以及 Apple 芯片 runner 的启动检查。
GUI 主要交互用模拟数据复查，真实账号的课程任务和交卷尚未复测。

[完整变更](https://github.com/zheyu-U/HSC-GUI/compare/v1.0.0-beta...v1.0.1)
