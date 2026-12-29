# hsc 课程助手 v1.0.1

本版内置 hust-smartcourse-cli v1.6.0（`bb43ec6`）。[上游源码](https://github.com/xcdoge/hust-smartcourse-cli/tree/bb43ec6cf7f09ba6f8b21323d7ac988a7557306a)

## 更新内容

- 同一课程的不同教学班分别列出，课程快照和测验缓存按教学班核对。重新抓取课程结构时会一并更新附件。
- 视频尚未转码完成时，先处理其他视频，再等待重试。等待期间可以停止播放。
- 文档和交卷结果统计支持读取轮转日志。文档列表更新延迟时，仍会显示上游确认的完成数量。
- 账号密码登录遇到企业微信二次验证码时，界面会提示使用扫码登录。

## 下载与升级

- Windows 10 / 11（x64）下载 `hsc-gui_1.0.1_windows_amd64.exe`，需要 WebView2，双击即可运行。
- 升级时先退出程序，把新版 exe 放进原来的文件夹，保留 `state/`。
- 排查问题时可使用 `hsc-gui-debug_1.0.1_windows_amd64.exe`。两个文件均可用 `SHA256SUMS.txt` 校验。

自动答题在整轮结束时保存答案。答题途中退出程序会丢失当轮尚未保存的答案。

## 验证

Release 和 Debug 包均通过 Windows 启动检查、Go 回归和与 CLI v1.6.0 的凭据互通测试。
GUI 主要交互用模拟数据复查，真实账号的课程任务和交卷尚未复测。

[完整变更](https://github.com/zheyu-U/HSC-GUI/compare/v1.0.0-beta...v1.0.1)
