# hsc 课程助手（GUI）

hsc 课程助手是 [hust-smartcourse-cli](https://github.com/xcdoge/hust-smartcourse-cli)
的图形界面，提供视频任务、文档任务、作业测验和自动答题。

- Windows 10 / 11（x64）使用单文件 exe，依赖 WebView2
- macOS 12 及以上使用通用 `.app`，支持 Intel 和 Apple 芯片
- 当前版本 **1.0.1**。[发布说明](docs/release-1.0.1.md)
- 和 hust-smartcourse-cli 共用同一份 `state/`：命令行登录过，GUI 直接能用，反过来也一样

## 界面

| 首页 | 视频任务 |
| --- | --- |
| ![首页](docs/screenshots/home.png) | ![视频任务](docs/screenshots/course-video.png) |

| 作业与测验 | 播放设置 |
| --- | --- |
| ![作业与测验](docs/screenshots/course-quiz.png) | ![播放设置](docs/screenshots/play-settings.png) |

| 测验设置 |
| --- |
| ![测验设置](docs/screenshots/quiz-settings.png) |

## 能做什么

- **登录**：扫码或账号密码；登录态失效自动回登录页
- **课程**：一次列出全部课程和教学班，进入课程时一并加载课程结构与附件
- **视频任务**：按章节折叠，一键播未完成或单条播；倍速 1–25、上报间隔 1–30 秒可调；
  转码中的视频在其他视频处理后重试，失败的任务点会标红。一轮结束给通过 / 失败统计并发系统通知
- **文档任务**：扫描全部文档，一键完成未完成文档，结果按服务器确认的数量报告
- **作业与测验**：自动扫描附件、抓取题目、自动答题、二次确认后交卷、查看批阅结果和题库
- **自动答题**：把题目交给 AI 模型（默认 DeepSeek `deepseek-flash`）作答，答案只保存在本机；
  会自动交卷的选项默认关闭
- **双构建**：release 版只显示必要信息；debug 版多一个调试面板，并把调用明细写进
  `state/logs/gui-debug-YYYYMMDD.log`

## 下载与运行

在发布页下载对应平台的文件。[Releases](https://github.com/zheyu-U/HSC-GUI/releases)

- Windows 下载 `hsc-gui_*_windows_amd64.exe`，放进一个单独的文件夹再运行。
  升级时先退出程序，在原文件夹替换 exe，保留旁边的 `state/`。
- macOS 下载 `hsc-gui_*_darwin_universal.zip`，解压后把 `hsc-gui.app` 拖进「应用程序」。
  本版使用 ad-hoc 签名，首次打开可能需要在「系统设置 → 隐私与安全性」确认。
  升级时替换 `.app` 即可。[Apple 打开应用说明](https://support.apple.com/zh-cn/102445)

启动后点「开始刷课吧」，扫码登录并选课。

要用自动答题，先在「测验设置」里勾上「启用自动答题」并填 DeepSeek API Key。
接口地址和模型已经预填好，使用默认模型可保持 `deepseek-flash`。
答案在整轮答题结束时保存，提前退出程序会丢失当轮尚未保存的答案。[申请 API Key](https://platform.deepseek.com/api_keys)

## 真实分发测试（1.0.0-beta）

发布前按「刚拿到软件的人」走了一遍完整流程：新文件夹、空 `state/`、真实账号、真实课程。

- 环境：Windows 11 + WebView2，release 版 exe 直接双击
- 自动答题：DeepSeek `deepseek-flash`，温度 0.2，题型为单选 / 多选 / 判断 / 填空

| 环节 | 结果 |
| --- | --- |
| 首次启动 | 空目录自动生成 `state/`，首页和登录页正常 |
| 扫码登录 | 成功，写入 `state/auth/cookies.json` |
| 课程列表 | 12 门课程一次全部列出，无分页 |
| 打开课程 | 抓取结构：53 章 / 49 个视频 / 49 篇文档 / 50 份作业测验 |
| 视频播放 | 播放、停止、进度条、上报都正常，跑到第 3 个视频时手动停止（通过 3/49）。中间有一次 25 倍速上报被平台连续判不过，界面标红「失败」并提示重试，停止后按钮恢复可用 |
| 文档任务 | 扫描 49 篇，点「完成未完成文档」后 49/49（100%）完成，结果取自服务器日志（完成 49，跳过 0，失败 0） |
| 作业与测验 | 进块自动扫描并抓题：50 份 / 230 题 |
| 自动答题 | 228/230 题作答成功（Unit 3 单元检测题里有 2 题模型没给出答案，交卷时按未作答提交），题库累计 228 条 |
| 交卷 | 50 份全部提交成功，失败 0（服务器日志：提交完成：成功 50，跳过 0，失败 0） |
| 批阅结果 | 50 份全部显示「已批阅」 |

这一轮顺带验证过的修复：

- 文档完成结果改读本次服务器日志的 `完成 X，跳过 Y，失败 Z`，平台不回写 `isPassed` 时不会误报失败
- 自动答题默认走 DeepSeek 接口与 `deepseek-flash`（旧的 `deepseek-chat` 已下线）；
  没启用或没填 Key 时直接跳「测验设置」并说明原因，不弹确认框
- 交卷必须二次确认，结果按服务器返回的份数统计
- 播放设置里的倍速和上报间隔立即生效；单条视频没过会标红「失败」，一轮结束按失败数给结论
- debug 版把每次上报的明细写进 `state/logs/gui-debug-YYYYMMDD.log`，排查「多次上报仍未通过」时能直接对照

没覆盖到的：

- 视频只跑到 3/49 就手动停了，整门课刷完的判定回归没做
- 平台对文档、测验的状态回写有延迟，重新扫描后以平台显示为准
- 批阅分数要自己去平台看，GUI 只列「已批阅 / 未批阅」

## 从源码构建

需要 Go 1.26 或以上、Node.js 和 Wails CLI v2.17.1。macOS 需安装 Xcode Command Line Tools。[Wails 安装说明](https://v2.wails.io/docs/gettingstarted/installation/)

```bash
# release 单文件 exe -> build/bin/hsc-gui.exe
wails build

# debug 版：多调试面板，并写 state/logs/gui-debug-YYYYMMDD.log
wails build -tags debug -o hsc-gui-debug.exe

# macOS 通用包，在 macOS 上运行
wails build -platform darwin/universal

# 后端与前端检查
go build ./... && go vet ./... && go test ./...
go build -tags debug ./... && go vet -tags debug ./...
cd frontend && npm.cmd install && npm.cmd run build

# 同步上游 vendor 代码（本机禁止直接跑 .ps1，要绕过执行策略）
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\sync-upstream.ps1
```

## 和上游的关系

当前内置上游 CLI `v1.6.0`（`bb43ec6`）。同步脚本默认取这个发布标签。[上游发布源码](https://github.com/xcdoge/hust-smartcourse-cli/tree/bb43ec6cf7f09ba6f8b21323d7ac988a7557306a)

本仓库只做编排和展示，不 fork 业务逻辑：协议细节（CAS 登录、播放签名、交卷端点、限速判断）
全部留在上游代码里，以功能白名单的方式 vendor 到 `internal/hsc/`，GUI 适配集中在
`internal/hsc/gui.go` 等文件。更新上游时用 `-Ref` 指定新标签，在适配层接入上游的接口变化。
`state/` 布局、加密凭据格式与 hust-smartcourse 命令行完全一致。

工程约定、页面结构、构建与提交规范都写在 [AGENTS.md](AGENTS.md)，
前后端绑定清单在 [docs/api.md](docs/api.md)。

## 边界与声明

- 不加：绕过平台风控的新手段、批量账号操作、分享答案的功能
- 唯一的例外是播放设置允许限速课按自设倍速播：平台可能不判定通过，需要手动补看最后一段或降速重试；
  这条风险只在播放设置页提示，不做二次确认
- 仅供个人学习使用。账号安全和使用后果由使用者自己承担，
  不要把账号或 API Key 交给别人，也不要在公共电脑上勾「记住账号」

## 数据放在哪

`state/` 在 Windows 的 exe 旁边，macOS 位于 `~/Library/Application Support/com.wails.hsc-gui/state/`。
从 `state/` 的上一级目录运行 CLI 即可共享数据。
`auth/` 存登录 cookie 和加密凭据，`course/` 存课程与扫描缓存，`quiz/` 存题目、答案和题库，
`config.toml` 存测验设置。文档与交卷的结果统计来自上游的
`state/logs/gcli.log`。debug 版额外记录接口调用与播放明细，密码、cookie、API Key 和验证码识别结果不写入调试日志。
