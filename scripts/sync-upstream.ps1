# 同步上游源码到 internal/hsc
#
# 背景
# - 本机 github.com:443 直连不可用，不能用 git clone；改从 codeload.github.com 下载 tarball
# - 上游 go/ 全部是 package main，按功能白名单复制后改包名为 hsc
# - 不改上游文件逻辑：GUI 适配集中在 internal/hsc/gui.go，重跑本脚本不会覆盖它
#
# 用法
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File scripts\sync-upstream.ps1
#   -NoFetch                         # 复用当前 Ref 已解压的缓存
#   -Ref main                        # 同步开发分支
#   -Ref refs/tags/v1.6.0             # 同步指定标签（默认）
#
# 白名单（32 个 .go 文件）
# 登录（13 个）：config.go httpc.go jar.go jar_uid.go util.go session.go
#   creds.go cred_cmd.go cas.go rsa512.go captcha.go login_cmd.go logout.go
# 课程与任务点（8 个）：courses.go course.go init_cmd.go args.go parallel.go
#   scan_doc.go video.go video_refresh.go
# 作业与测验自动答题（6 个）：quiz.go quiz_solve.go quiz_llm.go quiz_bank.go
#   quiz_peek.go config_toml.go
#   quiz.go 只用于抓题浏览；其余 5 个服务于自动答题与 state/config.toml，
#   编排在 internal/hsc/quiz_auto.go，重跑本脚本不会覆盖它
# 1.6.0 的共用依赖（5 个）：flags.go、color.go、color_other.go、color_windows.go、
#   study_progress.go（选课与新版任务命令依赖这些文件）
# 数据
#   go/data/captcha-model.json -> internal/hsc/data/captcha-model.json
#
# 注意
# - 新增 GUI 功能时先扩白名单（例如课程/播放/测验），再重跑本脚本
# - 上游 *_cmd.go 里的打印文案由 gui.go 的编排替换成事件，不改上游逻辑

param(
    [string]$Ref = "refs/tags/v1.6.0",
    [string]$Repo = "xcdoge/hust-smartcourse-cli",
    [switch]$NoFetch
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $root "internal\hsc"
$cacheRoot = Join-Path $root ".cache\upstream"
$srcRoot = Join-Path $cacheRoot "src"
$refKey = $Ref -replace '[^A-Za-z0-9._-]', '_'
if ($Ref -ne "main") { $srcRoot = Join-Path $cacheRoot "src-$refKey" }

$whitelist = @(
    "config.go", "httpc.go", "jar.go", "jar_uid.go", "util.go", "session.go",
    "creds.go", "cred_cmd.go", "cas.go", "rsa512.go", "captcha.go",
    "login_cmd.go", "logout.go",
    "courses.go", "course.go", "init_cmd.go", "args.go", "parallel.go",
    "scan_doc.go", "video.go", "video_refresh.go", "quiz.go",
    "quiz_solve.go", "quiz_llm.go", "quiz_bank.go", "quiz_peek.go",
    "config_toml.go",
    "flags.go", "color.go", "color_other.go", "color_windows.go", "study_progress.go"
)
$dataFiles = @("captcha-model.json")

if (-not $NoFetch) {
    New-Item -ItemType Directory -Path $cacheRoot -Force | Out-Null
    $tarball = Join-Path $cacheRoot "hust-smartcourse-cli-$refKey.tar.gz"
    $partial = "$tarball.part"
    $url = "https://codeload.github.com/$Repo/tar.gz/$Ref"
    $download = @("--silent", "--show-error", "--fail", "--proto", "=https",
        "--connect-timeout", "15", "--max-time", "120", "--output", $partial)
    $proxy = git -C $root config --get-urlmatch http.proxy $url
    if ($LASTEXITCODE -eq 0 -and $proxy) { $download += @("--proxy", $proxy, "--noproxy", "-") }
    Write-Host "下载上游 tarball: $url"
    curl.exe @download $url
    if ($LASTEXITCODE -ne 0) {
        if (Test-Path -LiteralPath $partial) { Remove-Item -LiteralPath $partial }
        throw "下载上游失败，请检查 GitHub 代理连接"
    }
    Move-Item -LiteralPath $partial -Destination $tarball -Force
    if (Test-Path -LiteralPath $srcRoot) {
        $cachedSource = Get-Item -LiteralPath $srcRoot
        $resolvedCache = (Resolve-Path -LiteralPath $cacheRoot).Path
        if (-not $cachedSource.PSIsContainer -or $cachedSource.Parent.FullName -ne $resolvedCache -or
            ($cachedSource.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
            throw "上游源码缓存目录异常: $srcRoot"
        }
        Remove-Item -LiteralPath $cachedSource.FullName -Recurse -Force
    }
    New-Item -ItemType Directory -Path $srcRoot -Force | Out-Null
    Write-Host "解压到: $srcRoot"
    tar -xzf $tarball -C $srcRoot
    if ($LASTEXITCODE -ne 0) { throw "tar 解压失败（exit=$LASTEXITCODE）" }
}

if (-not (Test-Path $srcRoot)) { throw "没有缓存源码，先不带 -NoFetch 跑一次: $srcRoot" }
$repoDir = Get-ChildItem -LiteralPath $srcRoot -Directory | Select-Object -First 1
if (-not $repoDir) { throw "缓存目录里没有解压后的仓库: $srcRoot" }
$goDir = Join-Path $repoDir.FullName "go"
if (-not (Test-Path $goDir)) { throw "上游 go/ 目录不存在: $goDir" }

New-Item -ItemType Directory -Path $dest -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $dest "data") -Force | Out-Null

$utf8 = New-Object System.Text.UTF8Encoding($false)
$sources = @{}
foreach ($name in $whitelist) {
    $src = Join-Path $goDir $name
    if (-not (Test-Path $src)) { throw "白名单文件不存在: $name" }
    $text = [System.IO.File]::ReadAllText($src, [System.Text.Encoding]::UTF8)
    if ($text -notmatch "(?m)^package main\s*$") {
        throw "$name 不是 package main，检查上游目录结构"
    }
    $sources[$name] = [regex]::Replace($text, "(?m)^package main\s*$", "package hsc", 1)
}

foreach ($name in $dataFiles) {
    $src = Join-Path $goDir "data\$name"
    if (-not (Test-Path $src)) { throw "数据文件不存在: go/data/$name" }
}
foreach ($name in $whitelist) {
    [System.IO.File]::WriteAllText((Join-Path $dest $name), $sources[$name], $utf8)
}
foreach ($name in $dataFiles) {
    Copy-Item -LiteralPath (Join-Path $goDir "data\$name") -Destination (Join-Path $dest "data\$name") -Force
}

$refFile = Join-Path $cacheRoot "last-sync.txt"
New-Item -ItemType Directory -Path $cacheRoot -Force | Out-Null
"ref=$Ref`nfetchedAt=$(Get-Date -Format o)`nfiles=$($whitelist.Count)" |
    Set-Content -LiteralPath $refFile -Encoding UTF8

Write-Host "已同步 $($whitelist.Count) 个 .go 文件 + $($dataFiles.Count) 个数据文件 -> $dest"
Write-Host "下一步: go build ./internal/hsc"
