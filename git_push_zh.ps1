#Requires -Version 5.1
$ErrorActionPreference = 'Continue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
try { chcp 65001 | Out-Null } catch {}
$Host.UI.RawUI.WindowTitle = 'Vault 多远程 Git 工具'
Set-Location -LiteralPath $PSScriptRoot

# ========== 预设远程（缺少 remote 时使用） ==========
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
    Write-Host ('=' * 80) -ForegroundColor Cyan
    Write-Host "  $Text" -ForegroundColor Cyan
    Write-Host ('=' * 80) -ForegroundColor Cyan
}

function Get-Timestamp { Get-Date -Format 'yyyy-MM-dd HH:mm:ss' }

function Confirm-Yes {
    $v = Read-Host '请输入 YES 确认继续'
    if ($v -ceq 'YES') { return $true }
    Write-Host '已取消。' -ForegroundColor DarkYellow
    return $false
}

function pause { Read-Host '按 Enter 继续' | Out-Null }

# GitHub 常需代理；Gitee/GitCode 走本地代理易 TLS 失败，强制直连
function Get-GitProxyArgs([string]$Name) {
    if ($Name -match '^(Gitee|GitCode)$') {
        return @('-c', 'http.proxy=', '-c', 'https.proxy=')
    }
    return @()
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

    foreach ($line in (& git remote -v 2>$null)) {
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
    Write-Host '  [1] GitHub  [2] Gitee  [3] GitCode'
    Write-Host '  [12]/[13]/[23]/[123] 组合'
    Write-Host '  [A] 全部已配置（默认）  [0] 取消'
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

function Get-AllPlatforms {
    return [ordered]@{
        GitHub  = ($script:HasGitHub -or $script:UrlGitHub)
        Gitee   = ($script:HasGitee -or $script:UrlGitee)
        GitCode = ($script:HasGitCode -or $script:UrlGitCode)
    }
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
        $proxyArgs = Get-GitProxyArgs $name
        Write-Host ''
        Write-Host "--- 推送 $name [$remote] ---" -ForegroundColor Cyan
        if (-not (Ensure-Remote $name $remote $url)) { $fail++; continue }
        if ($proxyArgs.Count -gt 0) { Write-Host '(直连，绕过代理)' -ForegroundColor DarkGray }
        Write-Host "执行: git push -u $remote $($script:Branch)"
        & git @proxyArgs push -u $remote $script:Branch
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
        $proxyArgs = Get-GitProxyArgs $name
        Write-Host ''
        Write-Host "--- 拉取 $name [$remote] ---" -ForegroundColor Cyan
        if (-not (Ensure-Remote $name $remote $url)) { $fail++; continue }
        if ($proxyArgs.Count -gt 0) { Write-Host '(直连，绕过代理)' -ForegroundColor DarkGray }
        Write-Host "执行: git pull --ff-only $remote $($script:Branch)"
        & git @proxyArgs pull --ff-only $remote $script:Branch
        if ($LASTEXITCODE -ne 0) {
            Write-Host '快进失败，尝试合并拉取...'
            & git @proxyArgs pull $remote $script:Branch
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
    Write-Host '=== 暂存全部 ==='
    & git add -A
    if ($LASTEXITCODE -ne 0) { Write-Host '暂存失败。' -ForegroundColor Red; return $false }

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

function Show-MainMenu {
    Clear-Host
    Update-Remotes
    Write-Host ''
    Write-Host ' ================================================================================'
    Write-Host '                          Vault 多远程 Git 工具'
    Write-Host ' ================================================================================'
    Write-Host "  仓库   : $($script:Repo)"
    Write-Host "  分支   : $($script:Branch)"
    Write-Host ' --------------------------------------------------------------------------------'
    Show-Remotes
    Write-Host ' --------------------------------------------------------------------------------'
    Show-StatusBrief
    if ($script:LastResult) { Write-Host "  上次   : $($script:LastResult)" }
    Write-Host ' --------------------------------------------------------------------------------'
    Write-Host '  [1] 提交并推送'
    Write-Host '  [2] 仅推送'
    Write-Host '  [3] 从远程拉取'
    Write-Host '  [4] 同步 = 先拉再推'
    Write-Host '  [5] 仅提交'
    Write-Host '  [Q] 一键保存  暂存+时间戳提交+推送全部'
    Write-Host '  [6] 配置远程'
    Write-Host '  [7] 状态 / 日志'
    Write-Host '  [A] 浏览器打开远程'
    Write-Host '  [0] 退出'
    Write-Host ' ================================================================================'
}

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
        Push-Selected (Get-AllPlatforms)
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
    Push-Selected (Get-AllPlatforms)
    $script:LastResult = "一键保存完成; $($script:LastResult)"
    pause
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

function Flow-Config {
    while ($true) {
        Clear-Host
        Update-Remotes
        Write-Title '配置远程'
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

function Flow-Status {
    while ($true) {
        Clear-Host
        Write-Title '状态 / 日志'
        Write-Host '  [1] git status'
        Write-Host '  [2] 最近提交'
        Write-Host '  [3] 远程列表'
        Write-Host '  [4] Fetch 全部远程'
        Write-Host '  [5] 对比各远程'
        Write-Host '  [0] 返回'
        $c = Read-Host '请选择'
        switch ($c) {
            '1' { & git status; pause }
            '2' { & git --no-pager log -15 --oneline --decorate; pause }
            '3' { & git remote -v; pause }
            '4' {
                foreach ($pair in @(
                    @('GitHub', $script:RemoteGitHub),
                    @('Gitee', $script:RemoteGitee),
                    @('GitCode', $script:RemoteGitCode)
                )) {
                    $name, $remote = $pair
                    & git remote get-url $remote 2>$null | Out-Null
                    if ($LASTEXITCODE -ne 0) { continue }
                    $proxyArgs = Get-GitProxyArgs $name
                    Write-Host "fetch $remote ..."
                    & git @proxyArgs fetch $remote
                }
                pause
            }
            '5' {
                foreach ($pair in @(
                    @('GitHub', $script:RemoteGitHub),
                    @('Gitee', $script:RemoteGitee),
                    @('GitCode', $script:RemoteGitCode)
                )) {
                    $name, $remote = $pair
                    & git remote get-url $remote 2>$null | Out-Null
                    if ($LASTEXITCODE -ne 0) { continue }
                    Write-Host ''
                    Write-Host "-- $name ($remote/$($script:Branch)) --" -ForegroundColor Cyan
                    & git rev-list --left-right --count "$remote/$($script:Branch)...HEAD" 2>$null
                    if ($LASTEXITCODE -ne 0) { Write-Host '无法对比（需先 fetch）' -ForegroundColor DarkYellow }
                }
                pause
            }
            '0' { return }
        }
    }
}

function Get-BrowserUrl([string]$Url) {
    if ([string]::IsNullOrWhiteSpace($Url)) { return $null }
    if ($Url -match '^git@([^:]+):(.+?)(?:\.git)?$') {
        return "https://$($Matches[1])/$($Matches[2])"
    }
    return ($Url -replace '\.git$', '')
}

function Flow-Open {
    Write-Title '浏览器打开远程'
    Write-Host '  [1] GitHub  [2] Gitee  [3] GitCode  [A] 全部  [0] 返回'
    $op = Read-Host '请选择'
    $map = @{
        '1' = $script:UrlGitHub
        '2' = $script:UrlGitee
        '3' = $script:UrlGitCode
    }
    if ($op -eq '0') { return }
    $urls = @()
    if ($op -match '^[Aa]$') {
        $urls = @($script:UrlGitHub, $script:UrlGitee, $script:UrlGitCode)
    } elseif ($map.ContainsKey($op)) {
        $urls = @($map[$op])
    }
    foreach ($u in $urls) {
        $bu = Get-BrowserUrl $u
        if ($bu) { Start-Process $bu }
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
        '^7$' { Flow-Status }
        '^[Qq]$' { Flow-Quick }
        '^[Aa]$' { Flow-Open }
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
