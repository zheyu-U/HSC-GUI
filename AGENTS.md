# AGENTS.md

给 AI 编码代理看的工程说明。改代码前先读这一份。

## 这是什么

[hust-smartcourse-cli](https://github.com/xcdoge/hust-smartcourse-cli) 的 GUI 外壳。
技术栈 **Wails v2**（Go 后端 + Vue 3 前端），产物为 Windows 单文件 exe 和 macOS 通用 `.app`。

本仓库只做编排和展示，**不 fork 业务逻辑**。协议细节（CAS 登录、播放签名、
交卷端点、限速判断）全部留在上游代码里。

## 页面结构

单窗口多页面，默认首页；顶栏只放品牌和登录状态，入口在 `frontend/src/App.vue`：

- 首页：**每次启动从文案数组随机取一句当大标题**（文案最长 14 字；**始终单行不换行**，
  窄屏用 `clamp(22px, 6vw, 32px)` 缩字号放下，宁可字小也不折行、不截断），下面是居中的
  “开始刷课吧”主按钮（蓝色渐变背景，宽 280px，无副标题、箭头居中，悬停扫光；周围三个
  错落摆放的轻量任务标签，可轻压按钮边缘）；点顶栏品牌弹出介绍。debug 构建多一个
  “调试信息”入口和一块调试信息（版本、state 目录、最近调用）
- 登录：扫码 / 账号密码；成功后显示“登录成功”和回首页
- 课程：整页列出全部课程（不分页），点任意一行加载并进入课程页；进入时没有数据会自动刷新，右上角按钮为“刷新”。列表下面可以粘贴课程链接直接进入
  同一课程的多个教学班分别列出，以班级尾号区分，选课和课程快照按 `courseId` 与 `clazzId` 匹配。
- 课程页（原课程主页 + 视频任务 + 文档任务 + 作业与测验合并成一页，三个块共用课程页标题）：
  课程名大标题居中（40px）+ 副标题（任课教师 · 章节数 · 总时长）+ 标题下的“重新抓取课程结构”文字按钮；
  下面三张入口卡（视频任务 / 文档任务 / 作业与测验，带完成进度）**当标签页用**：点哪张，
  下方面板就换成那块，不跳页；选中的块用蓝色描边 + 浅蓝底标出来。没有独立的课程结构列表，
  章节只出现在视频块里
- 课程页面板：顶部是块标题（视频任务 / 文档任务 / 作业与测验）+ 该块自己的工具条
  （视频：数量 / 倍速与间隔摘要 / 播放设置按钮 / 播放未完成；文档：扫描 / 完成未完成文档；
  作业与测验：扫描附件或抓取题目或刷新 / 自动答题 / 交卷 / 测验设置），面板里面放总览、
  筛选和清单。三个块共用一套版式，不要各写一套
- 视频块：**完成总览卡**（大号完成百分比 + 13/26 个视频已完成、进度条、未完成与限 1 倍速数量；
  播放中在卡里显示当前视频进度），下面是“章节任务”清单：章节卡显示名称 + 迷你进度条 +
  已完成数（没有视频的章节显示“无视频”），默认只展开第一个还有未完成任务的章节；
  章节内每行是视频标题、时长、限速标记、状态标签和单独的播放按钮。列表上方有
  `全部 / 未完成 / 已完成` 筛选（数字是视频数）。块标题右侧的**主按钮在播放中变成「停止播放」**，
  卡片里不要再重复放停止按钮；播放完成会发系统通知（不可用时静默）
- 播放设置：工具条上的「播放设置」按钮（浅蓝描边、带齿轮，比纯图标显眼）进独立页（父级课程页）。
  倍速 1–25（0.5 步进）、上报间隔 1–30 秒
  （默认 10）；**限速课默认也按这里的倍速播，不再提供覆盖开关**。版式是一段一个设置：
  左标签 + 右大号数值、整行 slider、常用值快捷按钮、一行 12px 说明，留白优先，不要堆小字。
  限速课那条风险说明用黄色字（`#a35c00`，`.setting-note.is-warn`），比普通说明醒目。
  改动立即生效、下次播放使用，设置存本机 localStorage，不写进 `state/`。
  播放中不让进（点亮按钮用消息条提示先停播）
- 文档块：同样的完成总览卡（未扫描时是说明卡）；下面是“文档清单”与
  `全部 / 未完成 / 已完成` 筛选，每行是文档标题、章节和状态标签；完成文档后自动刷新一次。
  「完成未完成文档」的结果按**上游确认的数量**给（`CompleteDocs` 读本次新增的 `state/logs/gcli.log` 及其轮转文件里
  `完成 X，跳过 Y，失败 Z`），不要拿完成前后的未完成数量当依据：平台卡片上的 `isPassed`
  有时不回写，列表会一直显示未完成，按数量会误报“没有文档完成”。done>0 但列表没变时，
  提示“列表状态还没更新（平台有时延迟），稍后点重新扫描确认”。
- 作业与测验块：列表、只读题目、自动答题、交卷、批阅结果、题库；工具条在块标题右侧，
  主按钮按状态变：没扫描过是「扫描附件」、扫描过但没抓题是「抓取题目」、抓过是「刷新」；
  「测验设置」进独立页。**进块自动取数**：先读本地扫描/抓题缓存，没有扫描结果就自动扫描附件，
  扫描过但一份题都没抓过就自动从云端抓一次（同一课程页各只自动一次，失败后交给工具条按钮重试）；
  列表下方那行只放「批阅结果」和题库数量，不要再加「刷新列表」这种本地重读按钮
- 课程页滚动动画：标题和三张入口卡用反向 `transform` 抵消页面滚动，在视口里定住；
  面板升上来盖住它们时，按滚动进度淡出（标题稍快、卡片稍慢）。用
  `requestAnimationFrame` 驱动 `opacity` / `transform`，只走合成层；
  `prefers-reduced-motion` 时不做淡出。切换页面或切换块统一回到顶部
- 测验设置：`state/config.toml` 的 LLM 接口、模型、Key、题型、间隔和自动交卷开关；
  与 CLI 共用同一份配置。**设置页默认接 DeepSeek**（`https://api.deepseek.com/v1` +
  `deepseek-flash`，更强的可填 `deepseek-v4-pro`）。上游 1.6.0 已默认接 DeepSeek。
  GUI 在未启用、没填 Key 时兼容旧版 OpenAI 默认配置与新版 DeepSeek 默认地址，见 `guiLLMDefaults`。
  API Key 下面给一条给小白看的入口「到 DeepSeek 控制台申请」，
  用 `BrowserOpenURL` 打开 `https://platform.deepseek.com/api_keys`，不要做站内跳转
- 关于弹窗：点顶栏品牌“hsc 课程助手”弹出，显示版本、登录态与数据说明；不再是独立页面
- 帮助弹层：账号菜单「帮助」打开（父级任意页面），讲入门流程、视频播放与播放设置、
  文档任务、作业与测验和常见问题。页面里的长说明尽量收进这里，正文只留一句短提示，
  不要再往面板里堆段落
- 调试：只有 debug 构建显示，放环境信息、调用日志和原始会话 JSON；顶栏「打开日志」用
  `OpenDebugLog` 在资源管理器或 Finder 里定位当天日志。**debug 构建把每条调用/事件/错误同时追加到
  `state/logs/gui-debug-YYYYMMDD.log`**（一天一个文件，超过 2MB 轮转成 `.1.log`，启动时先记
  版本、exe、工作目录、state 目录、Go 版本、登录态与账号尾号），方便事后对着账号排查；
  debug 还会通过 `hsc.SetPlayTrace` 把每次上报的明细写进同一份日志（`[播放]` 标签：
  上报开始、每次 report 的 played/duration/passed、95%→98% 阶梯、换 token 补报、最终放弃），
  专门用来排查“多次上报仍未通过”；release 不设置回调，不产生这些日志。
  上游 `state/logs/gcli.log` 用于文档与交卷统计，两种构建都沿用它。密码、cookie、API Key 和验证码识别结果不写入 GUI 调试日志

子页面（登录 / 课程 / 课程页 / 测验设置 / 调试）的**大标题放在容器外**：页面级标题（32px）
在白色面板上方、贴着页面背景，面板只放表单、列表、状态等内容；带有操作的子页面，按钮放在
标题同一行右侧，窄窗口自动换行。**课程页是例外**：标题像首页一样居中（40px），操作按钮
放在块标题右侧（面板里），标题下只留“重新抓取课程结构”这个课程级动作。不要把标题塞回面板里。

顶栏“返回”按页面层级回退：课程页 → 课程列表 → 首页；测验设置 → 课程页；登录 / 调试 → 首页。
不要把所有返回都写死回首页。

列表不分页：课程、课程页里的章节、文档、作业与测验、题目、批阅结果**都一次全部列出**
（不再有 `pager` 控件和页码状态）；视频块和文档块只保留 `全部 / 未完成 / 已完成` 筛选，
筛选后同样全部列出。章节多时靠筛选和折叠收敛长度，不要恢复分页。

云端取数统一加载提示：所有从云端获取信息的操作（刷新课程列表、打开课程、抓取课程结构、
扫描文档、完成文档、刷新作业与测验、读取批阅结果）都走底部常驻的**消息条 message bar**——
转圈 + 一句“正在从云端…”的说明，加载期间相关按钮禁用。消息条节点常驻、只切 `show` 显隐，
是 `position: fixed` 的，不插进页面流，避免加载时结构变化和内容跳动；没有加载时就显示
普通提示（成功 / 错误），原来那个 `.notice` 提示已经合并进这里。**成功提示 1.5 秒后开始
淡出（1 秒透明度过渡，文案在淡出期间保留），错误提示保留到下一次操作**。播放、自动答题、
交卷有自己的进度条/二次确认，不套消息条。新加云端操作时照这个来，不要只把按钮文案改成“加载中”。
另外**每个云端动作开头先判自己的 busy（`docBusy` / `courseBusy` / `quizBusy` …）并直接 return**，
按钮的 disabled 只是兜底，避免连点重复提交。

顶栏登录状态：未登录只放蓝色“登录”按钮；已登录**只显示“尾号 123”**（本地没有姓名，
只能取账号后 3 位），点开是账号菜单（账号 / 登录状态 / 记住账号 / 课程 / 检查登录态 / 帮助 /
忘记保存的账号 / 退出登录 / 退出并清除凭据）。状态点、顶栏退出链接都不要，退出只在菜单里。
账号优先取已保存凭据；**扫码登录不保存凭据，从登录 cookie 的 `uname` 里取**；两者都没有时
顶栏显示“已登录”，不显示“尾号 —”。

播放中顶栏在账号左边显示“正在播放 x%”的胶囊按钮，点它回到课程页的视频块。
接口返回未登录 / 登录态 / 会话失效时，前端统一提示“登录态已失效”并回登录页。
解析类错误（列表没解析到课程、页面结构变化等）先调一次 `CheckSession` 确认：
确实是会话失效才调 `ClearLocalSession` 清本地 cookie 并回登录页，网络错误不清状态。
启动时如果已有课程配置也会后台校验一次，被平台踢掉时直接回登录页并保留课程/测验缓存。

Wails v2 没有稳定的多窗口能力，不要用多个窗口拆分；每个页面保持单列、窄布局、
只做一件事。

## 播放与文档任务

- 播放编排在 `internal/hsc/gui.go` 的 `StartPlay` / `playVideoGUI`：按 tick 推进并回报
  进度，可中途停止。**签名、上报参数、限速判断仍走上游** `report` / `videoMeta` /
  `refreshedVideo` / `courseRT` / `speedLimited` / `playTimeSeconds`，不要把这些协议
  逻辑复制进 GUI；上游改播放规则时对照 `go/video.go`
- 进度走 `play:progress` 事件，状态与字段见 `docs/api.md`
- 转码中等尚未就绪的视频先放到队尾，处理完可播放的视频后按 60、120、240 秒等待重试。
  `waiting` 事件在视频总览卡显示等待提示，停止按钮可立即取消等待。
- 播放通过一个任务点就把 `isPassed` 写回 `state/course/course.json`，CLI 读同一份缓存；
  倍速范围 1–25、上报间隔 1–30 秒（默认 10，见 `StartPlay` 的 `tickSec`），两者都只由界面传入，
  后端做一次范围收敛（speed 1–25、tick 1–30）。**界面固定传 `allowLimited=true`**：
  限速课也按设置的倍速播（用户已确认这是产品行为，不再提供开关）；后端 `allowLimited=false`
  时仍保留“强制 1 倍”的语义供 CLI/测试使用。播放设置页用一行说明讲清平台可能不判定通过、
  需要补看或降速重试，不要弹二次确认
- 课程结构抓取和附件扫描都复用上游 `refreshCourse`，一次更新 `state/course/course.json` 与
  `state/course/scan.json`。文档完成复用 `cmdDoc`，完成后用同一刷新入口获取平台状态
- 播放结果反馈：单个任务点失败时把它记进前端的 `failedVideos`，列表状态显示红色「失败」，
  并用消息条提示未通过；总览卡只保留「未完成 / 限 1 倍速」两个小标签，**不要再加成功/失败计数**。
  一轮结束（`finished`）按 `fail` 数量给
  结果——全部通过给一句鼓励，有失败就说明通过/失败数量并提示重试，系统通知也用同一句。
  失败标记只在前端存，同一轮里重试通过会清掉，切课程 / 重新抓取结构时清空
- 同一时间只允许一个播放任务；播放中选课、刷新课程列表、重新抓取课程结构、扫描 / 完成文档、
  刷新题目、自动答题、交卷和单条视频的播放按钮都不可用：按钮加 `play-blocked` 类（压暗、
  `cursor: not-allowed`、`title` 提示），**保持可点**，点了用底部消息条提示“正在播放中，先停止播放再操作”，
  块标题右侧同时显示“播放中，其他操作先停止播放”。主播放按钮在播放中变成“停止播放”
  （不是禁用），停止入口只留这一个。页面自动加载（打开课程列表、读本地缓存）
  不受影响，不要把这些内部加载也挡掉；数量 / 倍速下拉框保持原生 disabled

## 作业与测验

- 抓题复用上游 `cmdQuizDump`（`go/quiz.go`），已提交或平台错误页由上游跳过，
  列表里显示“未抓取”；题目通过 `GetQuizQuestions(workId)` 按需取，不一次性塞给前端
- 自动答题编排在 `internal/hsc/quiz_auto.go`，复用上游 `loadConfig` / `answerFromBank` /
  `solveOne` / `storeAnswer` / `loadBank` / `saveBank`，不复制 LLM 协议；进度走
  `quiz:progress` 事件，答案写 `state/quiz/answers.json`（与旧答案合并）和 `qbank.json`
- 交卷直接调用上游 `cmdQuizSubmit`（`go/quiz.go`），结果从 `state/logs/gcli.log` 及其轮转文件的
  本次新增内容解析。前端必须二次确认，答题与交卷前检查题目缓存的课程及教学班归属
- 自动答题点下去先看配置：没启用或没存 Key 就**跳测验设置页**并在消息条说明“先启用并填 Key”，
  不弹确认框；配置齐全才弹确认，文案要区分是否开了自动交卷（开了明确写“答完会自动交卷、不能再改”）
- 界面上要讲清楚「自动答题 = 把题目交给 AI 模型（DeepSeek）作答，答案只保存本机」：
  作业块的说明行、测验设置的启用说明、确认框和帮助页都要写，别让小白以为是自己答的，
  也别让它看起来像后台自动交卷
- 设置页读写 `state/config.toml`（与 CLI 同一份）：LLM 地址/Key/模型/温度/max_tokens/
  超时、题型、间隔、重试、自动交卷。`api_key` 读回只给脱敏值，保存时留空表示沿用原值
- 题库缓存 `state/quiz/qbank.json` 用 `loadBank` / `saveBank` 读取和清空；批阅结果用
  `PeekQuizzes` 只读页面标题，打不开的记未知
- 列表、题目、批阅结果都由前端一次性全部渲染，不再分页；长列表靠筛选和折叠控制长度

## 计划与步骤的维护规范（硬要求）

本仓库有两层进度跟踪，都是**项目文件夹里的纯文件**，不依赖任何特定
AI 工具或会话状态。**代理每次动手前先读这两个文件，状态变了就同步更新**。

### 文件位置

| 层 | 位置 | 入库 |
| --- | --- | --- |
| 宏观进度 | `plan.md`（项目根目录，本文件旁边） | 否，`.gitignore` 排除 |
| 节点进度 | `todos/` 目录，一个节点一个 `.md` 文件，文件名即节点 id | 否，`.gitignore` 排除 |

两者都不入库，克隆仓库拿不到——新环境从 `plan.md` 的节点清单表重建
`todos/`（一个节点一个文件，状态全标 pending，已完成的照阶段条标 done）。

### 宏观进度：`plan.md`

- 顶部是阶段条：`[1] 决策 [2] 环境 [3] 骨架 [4] 库化 [5] 登录 [6] 验证`，
  标出当前在哪个阶段
- 下面是：已拍板的决策表、环境现状、上游关键事实、节点清单、风险
- 阶段推进、决策变更、发现新风险时更新它
- 写法自由，但阶段条、决策表、节点清单表三节必须有

### 节点进度：`todos/`

一个节点一个文件，文件名即节点 id（kebab-case）加 `.md`，格式见
`todos/README.md`：标题、状态（pending/in_progress/done/blocked）、
依赖、一句话内容。开始节点标 in_progress，做完标 done，
卡住标 blocked 并写原因。

### 写入顺序

- 新步骤：先在 `todos/` 建文件（写清依赖），再在 `plan.md` 节点清单表登记一行
- 步骤完成：先把 `todos/<id>.md` 标 done；阶段内节点全完成时更新 `plan.md` 阶段条
- 两边不一致时以 `todos/` 为准，并立刻修正 `plan.md`

## 上游集成：vendor 改库

上游 `go/` 是 `package main`，函数未导出，不能直接 import。做法：

- `scripts/sync-upstream.ps1` 通过本机代理从 `codeload.github.com` 下载上游 tarball，默认使用
  `refs/tags/v1.6.0`（`bb43ec6`），可显式传 `-Ref main` 核对开发分支。按**功能白名单**复制到
  `internal/hsc/`，改 `package hsc`。本机使用 tarball 同步，无需 `git clone`
- 白名单共 32 个文件：
  - 登录（13）：`config.go httpc.go jar.go jar_uid.go util.go session.go
    creds.go cred_cmd.go cas.go rsa512.go captcha.go login_cmd.go logout.go`
  - 课程与任务点（8）：`courses.go course.go init_cmd.go args.go parallel.go
    scan_doc.go video.go video_refresh.go`
  - 作业与测验（1）：`quiz.go`
  - 自动答题（5）：`quiz_solve.go quiz_llm.go quiz_bank.go quiz_peek.go config_toml.go`；
    GUI 编排在 `internal/hsc/quiz_auto.go`，重跑脚本不会覆盖它
  - 1.6.0 新增依赖（5）：`flags.go color.go color_other.go color_windows.go study_progress.go`
- 不复制 CLI 入口（`main.go` `help.go` `pause.go`）和仓库里的 `hsc-pr.exe`；
  `args.go` 等辅助文件只在白名单功能需要时加入
- **不改上游文件逻辑**：GUI 适配集中在新文件 `internal/hsc/gui.go`，包括启动时切到
  exe 所在目录、登录分步编排、进度回调、导出包装。上游更新后重跑脚本，适配文件不动
- `data/captcha-model.json` 的 go:embed 相对路径保持不动
  （`internal/hsc/data/captcha-model.json`）
- 新增 GUI 功能时先扩白名单、再重跑脚本，并把新增文件和补丁点写进脚本注释

## 状态兼容（硬要求）

GUI 直接读写与上游 CLI **完全相同**的 `state/` 布局，加密凭据格式不变
（AES-256-GCM + scrypt，密钥绑机器）。CLI 登录过 GUI 即用，反之亦然。
路径一律走上游 `statePath(name)`，不手搓 `state/xxx`。

state 目录位置由 `internal/hsc/gui.go` 的 `resolveStateRoot` 决定：

- Windows 打包后的 exe 切到 exe 所在目录，快捷方式、终端和项目目录启动都读同一份 state。
- macOS 打包后的 `.app` 使用 `~/Library/Application Support/com.wails.hsc-gui/state/`。
  从这个 `state/` 的上一级目录运行 CLI 即可共享数据，替换应用包可以保留数据。
- `wails dev` 通过 Wails 的 `dev` 构建标签留在项目根目录，见 `internal/hsc/state_mode_dev.go`。

## 文案约定（硬要求）

- UI 文案和日志**朴素**：中文、无 emoji、无 `✔ ✘ ▶ ⚠` 符号
- 报错要能直接指导下一步动作，不抛裸路径或堆栈

## Git 规范（硬要求）

- 提交信息中文，`类型: 改了什么`，类型选：`新增` `修复` `重构` `文档` `构建` `同步上游`
- 一个提交只做一件事；提交前必过 `go build ./... && go vet ./... && go test ./...`，
  前端改动加 `cd frontend && npm.cmd run build`
- 永不入库：`state/` `build/bin/` `node_modules/` `frontend/dist/` `*.exe` `*.log`
  `plan.md`、凭据/cookie。`build/` 下的图标、清单、安装脚本要入库（Wails 构建需要），
  只排除产物目录 `build/bin/`。新增产物路径先补 `.gitignore` 再提交
- 不 rewrite 已推送历史；`main` 保持可构建，功能走 `feat/xxx` + squash 合并

## 文档规范（硬要求）

- 代码改行为，文档同步改，同一次提交内完成
- 本文件是工程说明单一事实源：目录、集成方式、构建命令、约定有变动先改这里
- 前后端绑定方法与事件清单维护在 `docs/api.md`，加/改绑定时同步更新
- 仓库根 `README.md` 面向使用者和发布页：功能、下载运行、真实分发测试数据；
  版本号、界面入口或测试结论变了要一起改。截图放 `docs/screenshots/`（960×720，脱敏假数据）
- 引用上游行为给锚点（如「见上游 go/cas.go」），不复制协议细节——复制即过期

## 构建

```bash
wails build                 # 单文件 exe（Wails v2.17.1，release 模式）
wails build -tags debug -o hsc-gui-debug.exe   # debug 模式：额外调试面板与调试日志
wails dev                   # 开发模式（release 界面；加 -tags debug 为 debug 界面）
go build ./... && go vet ./... && go test ./...   # 后端检查
go build -tags debug ./... && go vet -tags debug ./...   # debug 构建检查
cd frontend && npm.cmd install && npm.cmd run build   # 前端构建

# 同步上游（本机执行策略禁止直接跑 .ps1）
powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\sync-upstream.ps1

# 与上游 CLI 的凭据互通测试（可选，需要先编译上游 CLI）
$env:HSC_CLI_BIN = "<path>\hsc.exe"
go test ./internal/hsc -run TestCredentialInteropWithCLI -v
```

macOS 使用 Xcode Command Line Tools 和 `wails build -platform darwin/universal` 生成
`build/bin/hsc-gui.app`。GitHub Actions 的 macOS 构建会校验 Intel 与 Apple 芯片架构，并将应用打包为 ZIP。

模式差异：release 界面只显示关键信息（账号、登录状态、是否记住账号、课程配置），
不显示 state 路径、cookie 数、原始 JSON；debug 额外显示调试面板、绑定调用日志和原始数据。
构建模式由构建标签 `debug` 决定（`app_mode_debug.go` / `app_mode_release.go`），
前端启动时通过 `AppMode` 绑定判断。

注意：`scripts/*.ps1` 必须保存为 **UTF-8 带 BOM**，否则 Windows PowerShell 5.1
会按 ANSI 解析中文注释而报语法错误；本机没有 PowerShell 7（`pwsh`）。

GitHub 走本机代理 `http://127.0.0.1:7897`：仓库里已配
`http.https://github.com/.proxy` 与 `http.https://codeload.github.com/.proxy`，
`git push/pull` 与上游 tarball 下载都走这个口。代理没开时 GitHub 相关操作会直接失败，
先让代理起来再重试，不要改用直连或换其他镜像。

## 边界（沿用上游）

不加：绕过平台风控的新手段、批量账号操作、把答案分享出去的功能。

例外只有一条：GUI 的播放设置允许限速课按用户设的倍速播放（用户已明确要这个行为，
不再有开关），风险只在播放设置页用一行说明提示「平台可能不会判定通过，请手动补看最后部分，
或者换低倍数重试」。不要把它扩展成其他地方静默绕过限速，也不要再弹二次确认。
