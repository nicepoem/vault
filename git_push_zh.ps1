#Requires -Version 5.1
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
try { chcp 65001 | Out-Null } catch {}
$Host.UI.RawUI.WindowTitle = 'Vault 多远程 Git 工具'
Set-Location -LiteralPath $PSScriptRoot

# ========== 预设远程（缺少 remote 时使用；换项目请改这里） ==========
$script:UrlGitHub  = 'https://github.com/nicepoem/vault.git'
$script:UrlGitee   = 'https://gitee.com/nicepoem/vault.git'
$script:UrlGitCode = 'https://gitcode.com/nicepoem/vault.git'

$script:RemoteGitHub  = 'github'
$script:RemoteGitee   = 'gitee'
$script:RemoteGitCode = 'gitcode'
$script:LastResult    = ''
$script:Repo = ''
$script:Branch = 'main'
$script:HasGitHub = $false
$script:HasGitee = $false
$script:HasGitCode = $false
$script:HasOrigin = $false
$script:CurGitHub = ''
$script:CurGitee = ''
$script:CurGitCode = ''
$script:CurOrigin = ''

function Write-Title([string]$Text) {
    Write-Host ''
    Write-Host "======== $Text ========" -ForegroundColor Cyan
}

function Get-Timestamp { Get-Date -Format 'yyyy-MM-dd HH:mm:ss' }

function Confirm-Yes {
    $v = Read-Host '请输入 YES 确认继续'
    if ($v -ceq 'YES') { return $true }
    Write-Host '已取消。' -ForegroundColor DarkYellow
    return $false
}

function Invoke-Git {
    param([Parameter(ValueFromRemainingArguments = $true)][string[]]$GitArgs)
    & git @GitArgs
    return $LASTEXITCODE
}

function Initialize-Repo {
    $root = (& git rev-parse --show-toplevel 2>$null)
    if (-not $root) { throw '当前目录不是 Git 仓库。' }
    $script:Repo = $root.Trim()
    Set-Location -LiteralPath $script:Repo
    $b = (& git rev-parse --abbrev-ref HEAD 2>$null)
    if ($b) { $script:Branch = $b.Trim() }
    Update-Remotes
}

function Update-Remotes {
    $script:HasGitHub = $false; $script:HasGitee = $false; $script:HasGitCode = $false; $script:HasOrigin = $false
    $script:CurGitHub = ''; $script:CurGitee = ''; $script:CurGitCode = ''; $script:CurOrigin = ''
    $script:RemoteGitHub = 'github'; $script:RemoteGitee = 'gitee'; $script:RemoteGitCode = 'gitcode'

    $lines = & git remote -v 2>$null
    foreach ($line in $lines) {
        if ($line -notmatch '^(\S+)\s+(\S+)\s+') { continue }
        $name = $Matches[1]; $url = $Matches[2]
        switch -Regex ($name) {
            '^github$' {
                if (-not $script:HasGitHub) { $script:HasGitHub = $true; $script:CurGitHub = $url; $script:RemoteGitHub = 'github' }
            }
            '^gitee$' {
                if (-not $script:HasGitee) { $script:HasGitee = $true; $script:CurGitee = $url; $script:RemoteGitee = 'gitee' }
            }
            '^gitcode$' {
                if (-not $script:HasGitCode) { $script:HasGitCode = $true; $script:CurGitCode = $url; $script:RemoteGitCode = 'gitcode' }
            }
            '^origin$' {
                if (-not $script:HasOrigin) {
                    $script:HasOrigin = $true
                    $script:CurOrigin = $url
                    if ($url -match 'github\.com' -and -not $script:HasGitHub) {
                        $script:HasGitHub = $true; $script:RemoteGitHub = 'origin'; $script:CurGitHub = $url
                    }
                    if ($url -match 'gitee\.com' -and -not $script:HasGitee) {
                        $script:HasGitee = $true; $script:RemoteGitee = 'origin'; $script:CurGitee = $url
                    }
                    if ($url -match 'gitcode\.(com|net)' -and -not $script:HasGitCode) {
                        $script:HasGitCode = $true; $script:RemoteGitCode = 'origin'; $script:CurGitCode = $url
                    }
                }
            }
        }
    }
    if ($script:CurGitHub)  { $script:UrlGitHub  = $script:CurGitHub }
    if ($script:CurGitee)   { $script:UrlGitee   = $script:CurGitee }
    if ($script:CurGitCode) { $script:UrlGitCode = $script:CurGitCode }
    $b = (& git rev-parse --abbrev-ref HEAD 2>$null)
    if ($b) { $script:Branch = $b.Trim() }
}

function Show-Remotes {
    Write-Host '  远程仓库:'
    if ($script:HasGitHub) { Write-Host "    [OK] GitHub   <$($script:RemoteGitHub)>  $($script:CurGitHub)" -ForegroundColor Green }
    elseif ($script:UrlGitHub) { Write-Host '    [--] GitHub   未添加 remote，已有预设 URL' -ForegroundColor DarkYellow }
    else { Write-Host '    [--] GitHub   未配置' -ForegroundColor DarkGray }

    if ($script:HasGitee) { Write-Host "    [OK] Gitee    <$($script:RemoteGitee)>  $($script:CurGitee)" -ForegroundColor Green }
    elseif ($script:UrlGitee) { Write-Host '    [--] Gitee    未添加 remote，已有预设 URL' -ForegroundColor DarkYellow }
    else { Write-Host '    [--] Gitee    未配置' -ForegroundColor DarkGray }

    if ($script:HasGitCode) { Write-Host "    [OK] GitCode  <$($script:RemoteGitCode)>  $($script:CurGitCode)" -ForegroundColor Green }
    elseif ($script:UrlGitCode) { Write-Host '    [--] GitCode  未添加 remote，已有预设 URL' -ForegroundColor DarkYellow }
    else { Write-Host '    [--] GitCode  未配置' -ForegroundColor DarkGray }

    if ($script:HasOrigin) { Write-Host "    [..] origin   $($script:CurOrigin)" -ForegroundColor DarkGray }
}

function Show-StatusBrief {
    $dirty = (& git status --porcelain 2>$null)
    if ($dirty) { Write-Host '  工作区: 有未提交变更' -ForegroundColor Yellow }
    else { Write-Host '  工作区: 干净' -ForegroundColor Green }
    & git status -sb
}

function Select-Platforms {
    Write-Host ''
    Write-Host '请选择平台:'
    Write-Host '  [1] GitHub'
    Write-Host '  [2] Gitee'
    Write-Host '  [3] GitCode'
    Write-Host '  [12] [13] [23] [123] 组合'
    Write-Host '  [A] 全部已配置  默认'
    Write-Host '  [0] 取消'
    $plat = Read-Host '请选择 [回车=A]'
    if ([string]::IsNullOrWhiteSpace($plat)) { $plat = 'A' }
    if ($plat -eq '0') { return $null }

    $sel = [ordered]@{ GitHub = $false; Gitee = $false; GitCode = $false }
    if ($plat -match '^[Aa]$') {
        if ($script:HasGitHub -or $script:UrlGitHub) { $sel.GitHub = $true }
        if ($script:HasGitee -or $script:UrlGitee) { $sel.Gitee = $true }
        if ($script:HasGitCode -or $script:UrlGitCode) { $sel.GitCode = $true }
    } else {
        if ($plat -match '1') { $sel.GitHub = $true }
        if ($plat -match '2') { $sel.Gitee = $true }
        if ($plat -match '3') { $sel.GitCode = $true }
    }
    if (-not ($sel.GitHub -or $sel.Gitee -or $sel.GitCode)) {
        Write-Host '未选择任何平台。' -ForegroundColor Red
        pause
        return $null
    }
    Write-Host ''
    Write-Host '已选择:' -ForegroundColor Green
    if ($sel.GitHub) { Write-Host '  - GitHub' }
    if ($sel.Gitee) { Write-Host '  - Gitee' }
    if ($sel.GitCode) { Write-Host '  - GitCode' }
    return $sel
}

function Ensure-Remote([string]$Name, [string]$Remote, [string]$Url) {
    & git remote get-url $Remote 2>$null | Out-Null
    if ($LASTEXITCODE -eq 0) { return $true }
    if ([string]::IsNullOrWhiteSpace($Url)) {
        Write-Host "[跳过] $Name 没有 remote，也没有预设 URL。" -ForegroundColor DarkYellow
        return $false
    }
    Write-Host "正在添加 remote: $Remote -> $Url"
    & git remote add $Remote $Url
    if ($LASTEXITCODE -ne 0) {
        Write-Host '[失败] 无法添加 remote。' -ForegroundColor Red
        return $false
    }
    return $true
}

function Push-Selected($sel) {
    $ok = 0; $fail = 0
    $targets = @()
    if ($sel.GitHub) { $targets += ,@('GitHub', $script:RemoteGitHub, $script:UrlGitHub) }
    if ($sel.Gitee) { $targets += ,@('Gitee', $script:RemoteGitee, $script:UrlGitee) }
    if ($sel.GitCode) { $targets += ,@('GitCode', $script:RemoteGitCode, $script:UrlGitCode) }
    foreach ($t in $targets) {
        $name, $remote, $url = $t
        Write-Host ''
        Write-Host "--- 推送 $name [$remote] ---" -ForegroundColor Cyan
        if (-not (Ensure-Remote $name $remote $url)) { $fail++; continue }
        Write-Host "执行: git push -u $remote $($script:Branch)"
        & git push -u $remote $script:Branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host "[失败] $name 推送失败。" -ForegroundColor Red
            $fail++
        } else {
            Write-Host "[成功] $name 推送完成。" -ForegroundColor Green
            $ok++
        }
    }
    Write-Host ''
    Write-Host "推送结果: $ok 成功, $fail 失败"
    $script:LastResult = "push $ok 成功, $fail 失败"
}

function Pull-Selected($sel) {
    $ok = 0; $fail = 0
    $targets = @()
    if ($sel.GitHub) { $targets += ,@('GitHub', $script:RemoteGitHub, $script:UrlGitHub) }
    if ($sel.Gitee) { $targets += ,@('Gitee', $script:RemoteGitee, $script:UrlGitee) }
    if ($sel.GitCode) { $targets += ,@('GitCode', $script:RemoteGitCode, $script:UrlGitCode) }
    foreach ($t in $targets) {
        $name, $remote, $url = $t
        Write-Host ''
        Write-Host "--- 拉取 $name [$remote] ---" -ForegroundColor Cyan
        if (-not (Ensure-Remote $name $remote $url)) { $fail++; continue }
        Write-Host "执行: git pull --ff-only $remote $($script:Branch)"
        & git pull --ff-only $remote $script:Branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host '快进失败，尝试合并拉取...'
            & git pull $remote $script:Branch
            if ($LASTEXITCODE -ne 0) {
                Write-Host "[失败] $name 拉取失败。" -ForegroundColor Red
                $fail++
            } else {
                Write-Host "[成功] $name 合并拉取完成。" -ForegroundColor Green
                $ok++
            }
        } else {
            Write-Host "[成功] $name 拉取完成。" -ForegroundColor Green
            $ok++
        }
    }
    Write-Host ''
    Write-Host "拉取结果: $ok 成功, $fail 失败"
    $script:LastResult = "pull $ok 成功, $fail 失败"
}

function Do-Commit {
    $dirty = @(& git status --porcelain 2>$null)
    if (-not $dirty -or $dirty.Count -eq 0) {
        Write-Host '没有可提交的变更。' -ForegroundColor DarkYellow
        return $false
    }
    Write-Host ''
    Write-Host '变更文件:'
    & git status --short
    Write-Host ''
    Write-Host '暂存方式:'
    Write-Host '  [A] 暂存全部  默认'
    Write-Host '  [S] 按编号选择文件'
    Write-Host '  [0] 取消'
    $mode = Read-Host '请选择 [回车=A]'
    if ([string]::IsNullOrWhiteSpace($mode)) { $mode = 'A' }
    if ($mode -eq '0') { return $false }

    if ($mode -match '^[Ss]$') {
        $i = 0
        $map = @{}
        foreach ($line in (& git status --porcelain)) {
            $i++
            $st = $line.Substring(0, 2)
            $path = $line.Substring(3)
            $map[$i] = $path
            Write-Host ("  [{0}] {1} {2}" -f $i, $st, $path)
        }
        if ($i -eq 0) { Write-Host '没有文件。'; return $false }
        $picks = Read-Host '输入编号如 1,3,5 或 A=全部'
        if ($picks -match '^[Aa]$') {
            & git add -A
        } else {
            foreach ($n in ($picks -split '[,，\s]+')) {
                if ($n -match '^\d+$' -and $map.ContainsKey([int]$n)) {
                    $fp = $map[[int]$n]
                    Write-Host "  + $fp"
                    & git add -- $fp
                } else {
                    Write-Host "  跳过无效编号: $n"
                }
            }
        }
    } else {
        Write-Host ''
        Write-Host '=== 暂存全部 ==='
        & git add -A
        if ($LASTEXITCODE -ne 0) { Write-Host '暂存失败。' -ForegroundColor Red; return $false }
    }

    $def = Get-Timestamp
    Write-Host ''
    Write-Host "默认说明: $def"
    $msg = Read-Host '提交说明 [回车=时间戳]'
    if ([string]::IsNullOrWhiteSpace($msg)) { $msg = $def }
    Write-Host ''
    Write-Host '=== 提交 ==='
    & git commit -m $msg
    if ($LASTEXITCODE -ne 0) { Write-Host '提交失败。' -ForegroundColor Red; return $false }
    & git --no-pager log -1 --oneline
    Write-Host '提交完成。' -ForegroundColor Green
    return $true
}

function pause { Read-Host '按 Enter 继续' | Out-Null }

function Show-MainMenu {
    Clear-Host
    Update-Remotes
    Write-Host ''
    Write-Host ' ========================================================'
    Write-Host '                Vault 多远程 Git 工具'
    Write-Host ' ========================================================'
    Write-Host "  仓库   : $($script:Repo)"
    Write-Host "  分支   : $($script:Branch)"
    Write-Host ' --------------------------------------------------------'
    Show-Remotes
    Write-Host ' --------------------------------------------------------'
    Show-StatusBrief
    if ($script:LastResult) { Write-Host "  上次   : $($script:LastResult)" }
    Write-Host ' --------------------------------------------------------'
    Write-Host '  -- 日常 --'
    Write-Host '  [1] 提交并推送'
    Write-Host '  [2] 仅推送'
    Write-Host '  [3] 从远程拉取'
    Write-Host '  [4] 同步 = 先拉再推'
    Write-Host '  [5] 仅提交 不推送'
    Write-Host '  [Q] 一键保存  暂存+时间戳提交+推送全部'
    Write-Host '  -- 远程 / 仓库 --'
    Write-Host '  [6] 配置远程仓库'
    Write-Host '  [7] 分支工具'
    Write-Host '  [8] 状态 / 日志 / 差异'
    Write-Host '  [I] 仓库体检'
    Write-Host '  [U] Git 用户信息'
    Write-Host '  [P] 协议切换 SSH/HTTPS'
    Write-Host '  -- 工具 --'
    Write-Host '  [9] 撤销 / 重置'
    Write-Host '  [S] 暂存栈 Stash'
    Write-Host '  [T] 标签工具'
    Write-Host '  [Z] Zip 备份  不含.git'
    Write-Host '  [A] 浏览器打开远程'
    Write-Host '  [H] 凭据帮助'
    Write-Host '  [0] 退出'
    Write-Host ' ========================================================'
}

# ---- flows ----
function Flow-CommitPush {
    Write-Title '提交并推送'
    if (-not (Do-Commit)) { pause; return }
    $sel = Select-Platforms
    if (-not $sel) { return }
    Write-Host ''; Write-Host '=== 推送 ==='
    Push-Selected $sel
    pause
}

function Flow-PushOnly {
    Write-Title '仅推送'
    & git --no-pager log -1 --oneline
    $sel = Select-Platforms
    if (-not $sel) { return }
    Push-Selected $sel
    pause
}

function Flow-Pull {
    Write-Title '从远程拉取'
    $sel = Select-Platforms
    if (-not $sel) { return }
    Pull-Selected $sel
    pause
}

function Flow-Sync {
    Write-Title '同步 = 先拉再推'
    $sel = Select-Platforms
    if (-not $sel) { return }
    Write-Host ''; Write-Host '=== 拉取 ==='
    Pull-Selected $sel
    $pull = $script:LastResult
    Write-Host ''; Write-Host '=== 推送 ==='
    Push-Selected $sel
    $script:LastResult = "sync; $pull; $($script:LastResult)"
    pause
}

function Flow-CommitOnly {
    Write-Title '仅提交'
    [void](Do-Commit)
    pause
}

function Flow-Quick {
    Write-Title '一键保存'
    Write-Host '暂存全部 + 时间戳提交 + 推送全部远程'
    $dirty = @(& git status --porcelain 2>$null)
    if (-not $dirty -or $dirty.Count -eq 0) {
        $qp = Read-Host '没有变更。是否仅推送全部远程? [Y/n]'
        if ($qp -match '^[Nn]') { return }
        $sel = [ordered]@{
            GitHub = ($script:HasGitHub -or $script:UrlGitHub)
            Gitee = ($script:HasGitee -or $script:UrlGitee)
            GitCode = ($script:HasGitCode -or $script:UrlGitCode)
        }
        Push-Selected $sel
        pause
        return
    }
    Write-Host '变更文件:'; & git status --short
    $def = Get-Timestamp
    Write-Host "说明: $def"
    $msg = Read-Host '修改说明 [回车保留]'
    if ([string]::IsNullOrWhiteSpace($msg)) { $msg = $def }
    Write-Host ''; Write-Host '=== 1/3 暂存全部 ==='
    & git add -A
    if ($LASTEXITCODE -ne 0) { Write-Host '暂存失败。' -ForegroundColor Red; pause; return }
    Write-Host ''; Write-Host '=== 2/3 提交 ==='
    & git commit -m $msg
    if ($LASTEXITCODE -ne 0) { Write-Host '提交失败。' -ForegroundColor Red; pause; return }
    & git --no-pager log -1 --oneline
    Write-Host ''; Write-Host '=== 3/3 推送全部 ==='
    $sel = [ordered]@{
        GitHub = ($script:HasGitHub -or $script:UrlGitHub)
        Gitee = ($script:HasGitee -or $script:UrlGitee)
        GitCode = ($script:HasGitCode -or $script:UrlGitCode)
    }
    Push-Selected $sel
    $script:LastResult = "一键保存完成; $($script:LastResult)"
    pause
}

function Flow-Config {
    while ($true) {
        Clear-Host
        Update-Remotes
        Write-Title '配置远程仓库'
        Show-Remotes
        Write-Host ''
        Write-Host '  [1] 添加/更新 GitHub'
        Write-Host '  [2] 添加/更新 Gitee'
        Write-Host '  [3] 添加/更新 GitCode'
        Write-Host '  [4] 删除某个 remote'
        Write-Host '  [5] 删除多余的 origin'
        Write-Host '  [6] 查看 git remote -v'
        Write-Host '  [7] 应用全部预设 URL'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' { Config-One 'GitHub' 'github' ([ref]$script:UrlGitHub) }
            '2' { Config-One 'Gitee' 'gitee' ([ref]$script:UrlGitee) }
            '3' { Config-One 'GitCode' 'gitcode' ([ref]$script:UrlGitCode) }
            '4' {
                Write-Host ''; & git remote
                $rn = Read-Host '要删除的 remote 名'
                if ($rn) {
                    Write-Host "将删除 remote: $rn"
                    if (Confirm-Yes) {
                        & git remote remove $rn
                        if ($LASTEXITCODE -eq 0) { Write-Host "已删除 $rn。" } else { Write-Host '删除失败。' -ForegroundColor Red }
                    }
                }
                pause
            }
            '5' {
                if (-not $script:HasOrigin) { Write-Host '没有 origin 远程。'; pause; continue }
                Write-Host "origin -> $($script:CurOrigin)"
                if (Confirm-Yes) {
                    & git remote remove origin
                    Write-Host '已删除 origin。'
                }
                pause
            }
            '6' { Write-Host ''; & git remote -v; pause }
            '7' {
                Write-Host '正在应用预设 URL...'
                foreach ($pair in @(
                    @('github', $script:UrlGitHub),
                    @('gitee', $script:UrlGitee),
                    @('gitcode', $script:UrlGitCode)
                )) {
                    if (-not $pair[1]) { continue }
                    & git remote get-url $pair[0] 2>$null | Out-Null
                    if ($LASTEXITCODE -ne 0) {
                        & git remote add $pair[0] $pair[1]
                        Write-Host "已添加 $($pair[0])"
                    } else {
                        & git remote set-url $pair[0] $pair[1]
                        Write-Host "已更新 $($pair[0])"
                    }
                }
                Write-Host '完成。'
                pause
            }
            '0' { return }
        }
    }
}

function Config-One([string]$Name, [string]$Remote, [ref]$UrlVar) {
    Write-Host ''
    Write-Host "配置 $Name  remote名: $Remote"
    Write-Host "当前: $($UrlVar.Value)"
    $new = Read-Host '新 URL [回车保留当前]'
    if ([string]::IsNullOrWhiteSpace($new)) { $new = $UrlVar.Value }
    if ([string]::IsNullOrWhiteSpace($new)) { Write-Host 'URL 为空,已取消。'; pause; return }
    $UrlVar.Value = $new
    & git remote get-url $Remote 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        Write-Host "正在添加 remote $Remote ..."
        & git remote add $Remote $new
    } else {
        Write-Host "正在更新 remote $Remote ..."
        & git remote set-url $Remote $new
    }
    if ($LASTEXITCODE -ne 0) { Write-Host '配置失败。' -ForegroundColor Red }
    else { Write-Host "$Name 配置完成。" -ForegroundColor Green }
    pause
}

function Flow-Branch {
    while ($true) {
        Clear-Host
        Update-Remotes
        Write-Title '分支工具'
        Write-Host "当前: $($script:Branch)"
        Write-Host ''
        & git branch -vv
        Write-Host ''
        Write-Host '  [1] 切换分支'
        Write-Host '  [2] 创建并切换'
        Write-Host '  [3] 重命名当前分支'
        Write-Host '  [4] 删除本地分支'
        Write-Host '  [5] 刷新'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' {
                $bn = Read-Host '分支名'
                if ($bn) { & git switch $bn; if ($LASTEXITCODE -ne 0) { & git checkout $bn }; Update-Remotes }
                pause
            }
            '2' {
                $bn = Read-Host '新分支名'
                if ($bn) { & git switch -c $bn; if ($LASTEXITCODE -ne 0) { & git checkout -b $bn }; Update-Remotes }
                pause
            }
            '3' {
                $bn = Read-Host '当前分支的新名称'
                if ($bn) { & git branch -m $bn; Update-Remotes }
                pause
            }
            '4' {
                $bn = Read-Host '要删除的本地分支'
                if ($bn) {
                    & git branch -d $bn
                    if ($LASTEXITCODE -ne 0) {
                        $f = Read-Host '强制删除? [y/N]'
                        if ($f -match '^[Yy]') { & git branch -D $bn }
                    }
                }
                pause
            }
            '5' { Update-Remotes }
            '0' { return }
        }
    }
}

function Flow-Status {
    while ($true) {
        Clear-Host
        Write-Title '状态 / 日志 / 差异'
        Write-Host '  [1] git status'
        Write-Host '  [2] 最近提交'
        Write-Host '  [3] 远程列表'
        Write-Host '  [4] 未暂存差异'
        Write-Host '  [5] 已暂存差异'
        Write-Host '  [6] Fetch 全部远程'
        Write-Host '  [7] 对比各远程'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' { & git status; pause }
            '2' { & git --no-pager log -15 --oneline --decorate; pause }
            '3' { & git remote -v; pause }
            '4' { & git --no-pager diff; pause }
            '5' { & git --no-pager diff --cached; pause }
            '6' {
                if ($script:HasGitHub) { & git fetch $script:RemoteGitHub }
                if ($script:HasGitee) { & git fetch $script:RemoteGitee }
                if ($script:HasGitCode) { & git fetch $script:RemoteGitCode }
                Write-Host 'Fetch 完成。'; pause
            }
            '7' {
                if ($script:HasGitHub) {
                    & git fetch $script:RemoteGitHub 2>$null | Out-Null
                    Write-Host 'GitHub:'; & git rev-list --left-right --count "$($script:Branch)...$($script:RemoteGitHub)/$($script:Branch)" 2>$null
                }
                if ($script:HasGitee) {
                    & git fetch $script:RemoteGitee 2>$null | Out-Null
                    Write-Host 'Gitee:'; & git rev-list --left-right --count "$($script:Branch)...$($script:RemoteGitee)/$($script:Branch)" 2>$null
                }
                if ($script:HasGitCode) {
                    & git fetch $script:RemoteGitCode 2>$null | Out-Null
                    Write-Host 'GitCode:'; & git rev-list --left-right --count "$($script:Branch)...$($script:RemoteGitCode)/$($script:Branch)" 2>$null
                }
                Write-Host '格式: 超前 落后'; pause
            }
            '0' { return }
        }
    }
}

function Flow-Undo {
    while ($true) {
        Clear-Host
        Write-Title '撤销 / 重置'
        Write-Host '  [1] Soft 撤销上次提交  改动仍在暂存区'
        Write-Host '  [2] Mixed 撤销上次提交  改动回到工作区'
        Write-Host '  [3] 取消全部暂存'
        Write-Host '  [4] 丢弃全部本地改动  危险'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' { Write-Host '这将改写本地 HEAD 历史。'; & git reset --soft HEAD~1; Write-Host 'Soft 重置完成。'; pause }
            '2' { Write-Host '这将改写本地 HEAD 历史。'; & git reset HEAD~1; Write-Host 'Mixed 重置完成。'; pause }
            '3' { & git reset; Write-Host '已取消暂存。'; pause }
            '4' {
                Write-Host '将丢弃全部本地改动和未跟踪文件。'
                if (Confirm-Yes) {
                    & git reset --hard HEAD
                    & git clean -fd
                    Write-Host '已丢弃。'
                    $script:LastResult = '已丢弃本地改动'
                }
                pause
            }
            '0' { return }
        }
    }
}

function Flow-Stash {
    while ($true) {
        Clear-Host
        Write-Title '暂存栈工具'
        & git stash list
        Write-Host ''
        Write-Host '  [1] Stash 保存  含未跟踪文件'
        Write-Host '  [2] Stash pop  恢复并删除'
        Write-Host '  [3] Stash apply  恢复但保留'
        Write-Host '  [4] Stash drop  删除最新一条'
        Write-Host '  [5] Stash clear  清空全部'
        Write-Host '  [6] 查看 Stash'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' {
                $def = Get-Timestamp
                $sm = Read-Host 'Stash 说明 [回车=时间戳]'
                if ([string]::IsNullOrWhiteSpace($sm)) { $sm = $def }
                & git stash push -u -m $sm
                pause
            }
            '2' { & git stash pop; pause }
            '3' { & git stash apply; pause }
            '4' { & git stash drop; pause }
            '5' {
                Write-Host '清空全部 Stash。'
                if (Confirm-Yes) { & git stash clear }
                pause
            }
            '6' { & git stash show -p; pause }
            '0' { return }
        }
    }
}

function Flow-Tag {
    while ($true) {
        Clear-Host
        Write-Title '标签工具'
        Write-Host '最近标签:'
        & git --no-pager tag --sort=-creatordate 2>$null
        Write-Host ''
        Write-Host '  [1] 创建附注标签'
        Write-Host '  [2] 创建轻量标签'
        Write-Host '  [3] 推送标签到平台'
        Write-Host '  [4] 推送全部标签'
        Write-Host '  [5] 删除本地标签'
        Write-Host '  [6] 删除远程标签'
        Write-Host '  [7] 列出标签'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' {
                $tn = Read-Host '标签名 例如 v1.0.0'
                if (-not $tn) { continue }
                $def = Get-Timestamp
                $tm = Read-Host '标签说明 [回车=时间戳]'
                if ([string]::IsNullOrWhiteSpace($tm)) { $tm = $def }
                & git tag -a $tn -m $tm
                if ($LASTEXITCODE -eq 0) { Write-Host "已创建附注标签 $tn" } else { Write-Host '创建标签失败。' -ForegroundColor Red }
                pause
            }
            '2' {
                $tn = Read-Host '标签名'
                if ($tn) {
                    & git tag $tn
                    if ($LASTEXITCODE -eq 0) { Write-Host "已创建标签 $tn" } else { Write-Host '创建标签失败。' -ForegroundColor Red }
                }
                pause
            }
            '3' {
                $tn = Read-Host '要推送的标签名'
                if (-not $tn) { continue }
                $sel = Select-Platforms
                if (-not $sel) { continue }
                if ($sel.GitHub) { Write-Host "--- 推送标签 $tn 到 GitHub ---"; & git push $script:RemoteGitHub $tn }
                if ($sel.Gitee) { Write-Host "--- 推送标签 $tn 到 Gitee ---"; & git push $script:RemoteGitee $tn }
                if ($sel.GitCode) { Write-Host "--- 推送标签 $tn 到 GitCode ---"; & git push $script:RemoteGitCode $tn }
                pause
            }
            '4' {
                $sel = Select-Platforms
                if (-not $sel) { continue }
                if ($sel.GitHub) { Write-Host '--- 推送全部标签到 GitHub ---'; & git push $script:RemoteGitHub --tags }
                if ($sel.Gitee) { Write-Host '--- 推送全部标签到 Gitee ---'; & git push $script:RemoteGitee --tags }
                if ($sel.GitCode) { Write-Host '--- 推送全部标签到 GitCode ---'; & git push $script:RemoteGitCode --tags }
                pause
            }
            '5' {
                $tn = Read-Host '要删除的本地标签'
                if ($tn) { & git tag -d $tn }
                pause
            }
            '6' {
                $tn = Read-Host '要删除的远程标签'
                if (-not $tn) { continue }
                $sel = Select-Platforms
                if (-not $sel) { continue }
                Write-Host "将删除远程标签: $tn"
                if (-not (Confirm-Yes)) { continue }
                if ($sel.GitHub) { & git push $script:RemoteGitHub ":refs/tags/$tn" }
                if ($sel.Gitee) { & git push $script:RemoteGitee ":refs/tags/$tn" }
                if ($sel.GitCode) { & git push $script:RemoteGitCode ":refs/tags/$tn" }
                pause
            }
            '7' { & git --no-pager tag -n -l --sort=-creatordate; pause }
            '0' { return }
        }
    }
}

function Flow-Zip {
    Write-Title 'Zip 备份 不含.git'
    $ts = Get-Date -Format 'yyyyMMdd-HHmmss'
    $name = Split-Path $script:Repo -Leaf
    $backupDir = Join-Path (Split-Path $script:Repo -Parent) 'vault-backups'
    $zipPath = Join-Path $backupDir "$name-$ts.zip"
    Write-Host "源目录: $($script:Repo)"
    Write-Host "输出  : $zipPath"
    $zf = Read-Host '现在创建 zip? [Y/n]'
    if ($zf -match '^[Nn]') { return }
    if (-not (Test-Path $backupDir)) { New-Item -ItemType Directory -Path $backupDir | Out-Null }
    Write-Host '正在打包...'
    try {
        if (Test-Path $zipPath) { Remove-Item $zipPath -Force }
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::Open($zipPath, 'Create')
        $files = Get-ChildItem -LiteralPath $script:Repo -Recurse -File -Force |
            Where-Object { $_.FullName -notmatch '[\\/]\.git([\\/]|$)' }
        foreach ($f in $files) {
            $rel = $f.FullName.Substring($script:Repo.Length).TrimStart('\')
            [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $rel, 'Optimal')
        }
        $zip.Dispose()
        Write-Host "完成: $zipPath ($($files.Count) 个文件)" -ForegroundColor Green
        $zo = Read-Host '打开备份目录? [Y/n]'
        if ($zo -notmatch '^[Nn]') { explorer $backupDir }
    } catch {
        Write-Host "打包失败: $_" -ForegroundColor Red
    }
    pause
}

function Flow-Info {
    Clear-Host
    Write-Title '仓库体检'
    Write-Host "仓库   : $($script:Repo)"
    Write-Host "分支   : $($script:Branch)"
    Write-Host ''
    Write-Host '最近提交:'
    & git --no-pager log -1 --oneline --decorate
    Write-Host ''
    Write-Host '工作区:'
    & git status -sb
    Write-Host ''
    Write-Host '正在统计体积和文件数...'
    $gitDir = Join-Path $script:Repo '.git'
    $gitSize = 0L
    if (Test-Path -LiteralPath $gitDir) {
        $gitSize = [long]((Get-ChildItem -LiteralPath $gitDir -Recurse -Force -ErrorAction SilentlyContinue |
            Measure-Object Length -Sum).Sum)
    }
    $files = @(Get-ChildItem -LiteralPath $script:Repo -Recurse -File -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.FullName -notmatch '[\\/]\.git([\\/]|$)' })
    $workSize = [long](($files | Measure-Object Length -Sum).Sum)
    function Format-Size([long]$b) {
        if ($b -ge 1GB) { '{0:N2} GB' -f ($b / 1GB) }
        elseif ($b -ge 1MB) { '{0:N2} MB' -f ($b / 1MB) }
        elseif ($b -ge 1KB) { '{0:N2} KB' -f ($b / 1KB) }
        else { "$b B" }
    }
    Write-Host (".git 体积   : {0}" -f (Format-Size $gitSize))
    Write-Host ("工作区文件数: {0}" -f $files.Count)
    Write-Host ("工作区体积 : {0}" -f (Format-Size $workSize))
    Write-Host ''
    Write-Host 'Fetch 后各远程 ahead/behind:'
    foreach ($pair in @(
        @('GitHub', $script:HasGitHub, $script:RemoteGitHub),
        @('Gitee', $script:HasGitee, $script:RemoteGitee),
        @('GitCode', $script:HasGitCode, $script:RemoteGitCode)
    )) {
        if (-not $pair[1]) { continue }
        Write-Host "--- $($pair[0]) ---"
        & git fetch $pair[2] 2>$null | Out-Null
        & git rev-list --left-right --count "$($script:Branch)...$($pair[2])/$($script:Branch)" 2>$null
    }
    $script:LastResult = '已查看仓库体检'
    pause
}

function Flow-User {
    while ($true) {
        Clear-Host
        Write-Title 'Git 用户信息'
        $unLocal = (& git config --local --get user.name 2>$null)
        $ueLocal = (& git config --local --get user.email 2>$null)
        $unGlobal = (& git config --global --get user.name 2>$null)
        $ueGlobal = (& git config --global --get user.email 2>$null)
        $unEff = if ($unLocal) { $unLocal } elseif ($unGlobal) { $unGlobal } else { '' }
        $ueEff = if ($ueLocal) { $ueLocal } elseif ($ueGlobal) { $ueGlobal } else { '' }
        $unSrc = if ($unLocal) { 'local' } elseif ($unGlobal) { 'global' } else { 'none' }
        $ueSrc = if ($ueLocal) { 'local' } elseif ($ueGlobal) { 'global' } else { 'none' }
        Write-Host "生效姓名 : $unEff  [$unSrc]"
        Write-Host "生效邮箱 : $ueEff  [$ueSrc]"
        Write-Host "本地 姓名/邮箱 : $unLocal / $ueLocal"
        Write-Host "全局 姓名/邮箱 : $unGlobal / $ueGlobal"
        Write-Host ''
        Write-Host '  [1] 设置本仓库 LOCAL 用户信息'
        Write-Host '  [2] 设置全局 GLOBAL 用户信息'
        Write-Host '  [3] 显示带路径的 user 配置'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' { Set-UserCfg 'local' $unEff $ueEff }
            '2' { Set-UserCfg 'global' $unEff $ueEff }
            '3' {
                & git config --list --show-origin 2>$null | Select-String 'user.name|user.email'
                pause
            }
            '0' { return }
        }
    }
}

function Set-UserCfg([string]$scope, [string]$curName, [string]$curMail) {
    Write-Host ''
    Write-Host "设置 $scope 用户信息"
    $nn = Read-Host '新 user.name [回车保留]'
    $nm = Read-Host '新 user.email [回车保留]'
    if ([string]::IsNullOrWhiteSpace($nn)) { $nn = $curName }
    if ([string]::IsNullOrWhiteSpace($nm)) { $nm = $curMail }
    if ([string]::IsNullOrWhiteSpace($nn) -and [string]::IsNullOrWhiteSpace($nm)) {
        Write-Host '没有可设置的内容。'; pause; return
    }
    if ($nn) {
        if ($scope -eq 'local') { & git config --local user.name $nn } else { & git config --global user.name $nn }
    }
    if ($nm) {
        if ($scope -eq 'local') { & git config --local user.email $nm } else { & git config --global user.email $nm }
    }
    Write-Host "已更新 $scope 用户信息。" -ForegroundColor Green
    $script:LastResult = "user config $scope 已更新"
    pause
}

function Convert-RemoteProto([string]$remote, [string]$target) {
    $url = (& git remote get-url $remote 2>$null)
    if (-not $url) {
        Write-Host "[失败] $remote 没有 URL。" -ForegroundColor Red
        return $false
    }
    $new = $null
    if ($target -eq 'ssh') {
        if ($url -match '^https?://([^/]+)/(.+?)(?:\.git)?/?$') {
            $new = "git@$($Matches[1]):$($Matches[2].TrimEnd('/')).git"
        } elseif ($url -match '^git@') { $new = $url }
    } else {
        if ($url -match '^git@([^:]+):(.+?)(?:\.git)?$') {
            $new = "https://$($Matches[1])/$($Matches[2]).git"
        } elseif ($url -match '^https?://') { $new = $url }
    }
    if (-not $new) {
        Write-Host "[失败] $remote 无法解析: $url" -ForegroundColor Red
        return $false
    }
    if ($new -eq $url) {
        Write-Host "[OK] $remote 已是 $target : $url" -ForegroundColor Green
        return $true
    }
    Write-Host "$remote : $url"
    Write-Host "     -> $new"
    & git remote set-url $remote $new
    if ($LASTEXITCODE -ne 0) {
        Write-Host "[失败] set-url 失败: $remote" -ForegroundColor Red
        return $false
    }
    Write-Host "[OK] $remote 已更新。" -ForegroundColor Green
    return $true
}

function Flow-Protocol {
    while ($true) {
        Clear-Host
        Update-Remotes
        Write-Title '协议切换 SSH/HTTPS'
        if ($script:HasGitHub) { Write-Host "  GitHub  $($script:CurGitHub)" }
        if ($script:HasGitee) { Write-Host "  Gitee   $($script:CurGitee)" }
        if ($script:HasGitCode) { Write-Host "  GitCode $($script:CurGitCode)" }
        if ($script:HasOrigin) { Write-Host "  origin  $($script:CurOrigin)" }
        Write-Host ''
        Write-Host '  [1] HTTPS -> SSH'
        Write-Host '  [2] SSH -> HTTPS'
        Write-Host '  [3] 显示当前 URL'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' {
                $sel = Select-Platforms
                if (-not $sel) { continue }
                $ok = 0; $fail = 0
                if ($sel.GitHub) { if (Convert-RemoteProto $script:RemoteGitHub 'ssh') { $ok++ } else { $fail++ } }
                if ($sel.Gitee) { if (Convert-RemoteProto $script:RemoteGitee 'ssh') { $ok++ } else { $fail++ } }
                if ($sel.GitCode) { if (Convert-RemoteProto $script:RemoteGitCode 'ssh') { $ok++ } else { $fail++ } }
                Write-Host "转换结果: $ok 成功, $fail 失败"
                $script:LastResult = "protocol HTTPS->SSH $ok 成功, $fail 失败"
                Update-Remotes
                pause
            }
            '2' {
                $sel = Select-Platforms
                if (-not $sel) { continue }
                $ok = 0; $fail = 0
                if ($sel.GitHub) { if (Convert-RemoteProto $script:RemoteGitHub 'https') { $ok++ } else { $fail++ } }
                if ($sel.Gitee) { if (Convert-RemoteProto $script:RemoteGitee 'https') { $ok++ } else { $fail++ } }
                if ($sel.GitCode) { if (Convert-RemoteProto $script:RemoteGitCode 'https') { $ok++ } else { $fail++ } }
                Write-Host "转换结果: $ok 成功, $fail 失败"
                $script:LastResult = "protocol SSH->HTTPS $ok 成功, $fail 失败"
                Update-Remotes
                pause
            }
            '3' { & git remote -v; pause }
            '0' { return }
        }
    }
}

function Flow-Open {
    Write-Host ''
    Write-Host '浏览器打开远程:'
    Write-Host '  [1] GitHub'
    Write-Host '  [2] Gitee'
    Write-Host '  [3] GitCode'
    Write-Host '  [A] 全部已配置'
    Write-Host '  [0] 返回'
    $c = Read-Host '请选择'
    switch -Regex ($c) {
        '^0$' { return }
        '^[Aa]$' {
            if ($script:UrlGitHub) { Start-Process $script:UrlGitHub }
            if ($script:UrlGitee) { Start-Process $script:UrlGitee }
            if ($script:UrlGitCode) { Start-Process $script:UrlGitCode }
        }
        '^1$' { if ($script:UrlGitHub) { Start-Process $script:UrlGitHub } }
        '^2$' { if ($script:UrlGitee) { Start-Process $script:UrlGitee } }
        '^3$' { if ($script:UrlGitCode) { Start-Process $script:UrlGitCode } }
    }
}

function Flow-Help {
    while ($true) {
        Clear-Host
        Write-Title '凭据帮助'
        Write-Host 'GitHub / Gitee / GitCode 的 HTTPS 推送必须用令牌,不能用登录密码。'
        Write-Host ''
        Write-Host 'GitHub 令牌:'
        Write-Host '  https://github.com/settings/tokens'
        Write-Host 'Gitee 令牌:'
        Write-Host '  https://gitee.com/profile/personal_access_tokens'
        Write-Host 'GitCode 令牌:'
        Write-Host '  https://gitcode.com -> 设置 -> 访问令牌'
        Write-Host ''
        Write-Host '弹窗填写:'
        Write-Host '  Username = 平台用户名'
        Write-Host '  Password = 个人访问令牌'
        Write-Host ''
        Write-Host '清除错误凭据:'
        Write-Host '  控制面板 -> 凭据管理器 -> Windows 凭据'
        Write-Host '  删除 github.com / gitee.com / gitcode.com 相关项'
        Write-Host ''
        Write-Host '  [1] 打开凭据管理器'
        Write-Host '  [2] 列出已保存的 Git 凭据'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' { Start-Process control -ArgumentList '/name','Microsoft.CredentialManager' }
            '2' {
                cmdkey /list | Select-String -Pattern 'git:|github|gitee|gitcode' -CaseSensitive:$false
                pause
            }
            '0' { return }
        }
    }
}

# ---- main ----
try {
    Initialize-Repo
} catch {
    Write-Host "[错误] $_" -ForegroundColor Red
    pause
    exit 1
}

while ($true) {
    Show-MainMenu
    $menu = Read-Host '请选择'
    switch -Regex ($menu) {
        '^1$' { Flow-CommitPush }
        '^2$' { Flow-PushOnly }
        '^3$' { Flow-Pull }
        '^4$' { Flow-Sync }
        '^5$' { Flow-CommitOnly }
        '^6$' { Flow-Config }
        '^7$' { Flow-Branch }
        '^8$' { Flow-Status }
        '^9$' { Flow-Undo }
        '^[Qq]$' { Flow-Quick }
        '^[Ss]$' { Flow-Stash }
        '^[Tt]$' { Flow-Tag }
        '^[Zz]$' { Flow-Zip }
        '^[Aa]$' { Flow-Open }
        '^[Hh]$' { Flow-Help }
        '^[Ii]$' { Flow-Info }
        '^[Uu]$' { Flow-User }
        '^[Pp]$' { Flow-Protocol }
        '^0$' {
            Write-Host ''
            Write-Host '已退出。'
            exit 0
        }
        default {
            Write-Host '无效选项。' -ForegroundColor Red
            Start-Sleep -Seconds 1
        }
    }
}
