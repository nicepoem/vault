@echo off
chcp 936 >nul
cd /d "%~dp0"
setlocal EnableDelayedExpansion
title Vault 知识库推送

REM ============================================================
REM  在下方填写各平台仓库地址（首次使用或改地址时填写）
REM  留空则仅使用本机已配置的 git remote
REM ============================================================
set "URL_GITHUB=https://github.com/nicepoem/vault.git"
set "URL_GITEE="
set "URL_GITCODE="

set "REMOTE_GITHUB=github"
set "REMOTE_GITEE=gitee"
set "REMOTE_GITCODE=gitcode"

call :INIT
goto MAIN_MENU

REM ======================== 初始化 ========================
:INIT
for /f "delims=" %%i in ('git rev-parse --show-toplevel 2^>nul') do set "REPO=%%i"
if not defined REPO (
    echo [错误] 当前目录不是 Git 仓库。
    goto FATAL
)
cd /d "!REPO!"
for /f "delims=" %%i in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set "BRANCH=%%i"
if not defined BRANCH set "BRANCH=main"
call :DETECT_REMOTES
call :ENSURE_URLS
exit /b 0

:DETECT_REMOTES
set "HAS_GITHUB="
set "HAS_GITEE="
set "HAS_GITCODE="
set "SHOW_GITHUB="
set "SHOW_GITEE="
set "SHOW_GITCODE="
set "CUR_GITHUB="
set "CUR_GITEE="
set "CUR_GITCODE="

for /f "tokens=1,2" %%a in ('git remote -v 2^>nul') do (
    if /i "%%a"=="github" if /i "%%b" NEQ "" if not defined HAS_GITHUB (
        set "HAS_GITHUB=1"
        set "CUR_GITHUB=%%b"
    )
    if /i "%%a"=="gitee" if /i "%%b" NEQ "" if not defined HAS_GITEE (
        set "HAS_GITEE=1"
        set "CUR_GITEE=%%b"
    )
    if /i "%%a"=="gitcode" if /i "%%b" NEQ "" if not defined HAS_GITCODE (
        set "HAS_GITCODE=1"
        set "CUR_GITCODE=%%b"
    )
    if /i "%%a"=="origin" if /i "%%b" NEQ "" if not defined HAS_GITHUB (
        echo %%b | findstr /i "github.com" >nul && (
            set "HAS_GITHUB=1"
            set "REMOTE_GITHUB=origin"
            set "CUR_GITHUB=%%b"
        )
        echo %%b | findstr /i "gitee.com" >nul && (
            if not defined HAS_GITEE (
                set "HAS_GITEE=1"
                set "REMOTE_GITEE=origin"
                set "CUR_GITEE=%%b"
            )
        )
        echo %%b | findstr /i "gitcode.com gitcode.net" >nul && (
            if not defined HAS_GITCODE (
                set "HAS_GITCODE=1"
                set "REMOTE_GITCODE=origin"
                set "CUR_GITCODE=%%b"
            )
        )
    )
)
exit /b 0

:ENSURE_URLS
if defined CUR_GITHUB if not defined URL_GITHUB set "URL_GITHUB=!CUR_GITHUB!"
if defined CUR_GITEE if not defined URL_GITEE set "URL_GITEE=!CUR_GITEE!"
if defined CUR_GITCODE if not defined URL_GITCODE set "URL_GITCODE=!CUR_GITCODE!"
exit /b 0

REM ======================== 主菜单 ========================
:MAIN_MENU
cls
echo.
echo  ========================================================
echo                   Vault 知识库推送工具
echo  ========================================================
echo   仓库: !REPO!
echo   分支: !BRANCH!
echo  --------------------------------------------------------
call :SHOW_REMOTES
echo  --------------------------------------------------------
call :SHOW_STATUS
echo  --------------------------------------------------------
echo   [1] 提交并推送
echo   [2] 仅推送当前提交
echo   [3] 配置远程仓库
echo   [4] 查看详细状态
echo   [0] 退出
echo  ========================================================
echo.
set /p MENU=请选择操作 [0-4]: 

if "!MENU!"=="1" goto FLOW_COMMIT_PUSH
if "!MENU!"=="2" goto FLOW_PUSH_ONLY
if "!MENU!"=="3" goto FLOW_CONFIG
if "!MENU!"=="4" goto FLOW_STATUS
if "!MENU!"=="0" goto EXIT_OK
echo 无效选项。
timeout /t 1 >nul
goto MAIN_MENU

REM ======================== 显示信息 ========================
:SHOW_REMOTES
echo   远程仓库:
if defined HAS_GITHUB (
    echo     [OK] GitHub   ^<!REMOTE_GITHUB!^>  !CUR_GITHUB!
) else if defined URL_GITHUB (
    echo     [--] GitHub   未添加 remote，已预填 URL
) else (
    echo     [--] GitHub   未配置
)
if defined HAS_GITEE (
    echo     [OK] Gitee    ^<!REMOTE_GITEE!^>  !CUR_GITEE!
) else if defined URL_GITEE (
    echo     [--] Gitee    未添加 remote，已预填 URL
) else (
    echo     [--] Gitee    未配置
)
if defined HAS_GITCODE (
    echo     [OK] GitCode  ^<!REMOTE_GITCODE!^>  !CUR_GITCODE!
) else if defined URL_GITCODE (
    echo     [--] GitCode  未添加 remote，已预填 URL
) else (
    echo     [--] GitCode  未配置
)
exit /b 0

:SHOW_STATUS
set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"
if defined HAS_CHANGE (
    echo   工作区: 有未提交变更
    git status -sb
) else (
    echo   工作区: 干净
    git status -sb
)
exit /b 0

REM ======================== 提交并推送 ========================
:FLOW_COMMIT_PUSH
echo.
echo -------- 提交并推送 --------
set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"
if not defined HAS_CHANGE (
    echo 没有可提交的变更，可改用 [2] 仅推送。
    echo.
    pause
    goto MAIN_MENU
)

echo.
echo 变更文件:
git status --short
echo.
set /p MSG=提交说明: 
if "!MSG!"=="" (
    echo 提交说明不能为空。
    pause
    goto MAIN_MENU
)

call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU

echo.
echo === 1/3 暂存全部变更 ===
git add -A
if errorlevel 1 (
    echo 暂存失败。
    pause
    goto MAIN_MENU
)
echo 暂存完成。

echo.
echo === 2/3 创建提交 ===
git commit --trailer "Co-authored-by: Cursor <cursoragent@cursor.com>" -m "!MSG!"
if errorlevel 1 (
    echo Commit 失败。
    pause
    goto MAIN_MENU
)
git --no-pager log -1 --oneline
echo Commit 完成。

echo.
echo === 3/3 推送到所选平台 ===
call :PUSH_SELECTED
echo.
pause
goto MAIN_MENU

REM ======================== 仅推送 ========================
:FLOW_PUSH_ONLY
echo.
echo -------- 仅推送当前提交 --------
git --no-pager log -1 --oneline
echo.
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU
echo.
call :PUSH_SELECTED
echo.
pause
goto MAIN_MENU

REM ======================== 选择平台 ========================
:SELECT_PLATFORMS
set "SEL_GITHUB="
set "SEL_GITEE="
set "SEL_GITCODE="
set "SEL_ANY="
echo.
echo 请选择推送平台:
echo   [1] GitHub
echo   [2] Gitee
echo   [3] GitCode
echo   [12] GitHub + Gitee
echo   [13] GitHub + GitCode
echo   [23] Gitee + GitCode
echo   [A] 全部已配置平台
echo   [0] 取消
echo.
set /p PLAT=输入选项: 

if "!PLAT!"=="0" exit /b 0
if /i "!PLAT!"=="a" goto SEL_ALL
if /i "!PLAT!"=="A" goto SEL_ALL

echo !PLAT! | findstr "1" >nul && set "SEL_GITHUB=1"
echo !PLAT! | findstr "2" >nul && set "SEL_GITEE=1"
echo !PLAT! | findstr "3" >nul && set "SEL_GITCODE=1"

if defined SEL_GITHUB set "SEL_ANY=1"
if defined SEL_GITEE set "SEL_ANY=1"
if defined SEL_GITCODE set "SEL_ANY=1"
if not defined SEL_ANY (
    echo 未选择任何平台。
    pause
    exit /b 0
)
call :PRINT_SELECTION
exit /b 0

:SEL_ALL
if defined HAS_GITHUB set "SEL_GITHUB=1"
if defined HAS_GITEE set "SEL_GITEE=1"
if defined HAS_GITCODE set "SEL_GITCODE=1"
if defined SEL_GITHUB set "SEL_ANY=1"
if defined SEL_GITEE set "SEL_ANY=1"
if defined SEL_GITCODE set "SEL_ANY=1"
if not defined SEL_ANY (
    echo 当前没有已配置的远程仓库，请先选 [3] 配置。
    pause
    exit /b 0
)
call :PRINT_SELECTION
exit /b 0

:PRINT_SELECTION
echo.
echo 将推送到:
if defined SEL_GITHUB echo   - GitHub
if defined SEL_GITEE echo   - Gitee
if defined SEL_GITCODE echo   - GitCode
exit /b 0

REM ======================== 执行推送 ========================
:PUSH_SELECTED
set "PUSH_OK=0"
set "PUSH_FAIL=0"

if defined SEL_GITHUB (
    call :PUSH_ONE GitHub !REMOTE_GITHUB! "!URL_GITHUB!"
)
if defined SEL_GITEE (
    call :PUSH_ONE Gitee !REMOTE_GITEE! "!URL_GITEE!"
)
if defined SEL_GITCODE (
    call :PUSH_ONE GitCode !REMOTE_GITCODE! "!URL_GITCODE!"
)

echo.
echo 推送结果: 成功 !PUSH_OK! 个，失败 !PUSH_FAIL! 个
exit /b 0

:PUSH_ONE
set "P_NAME=%~1"
set "P_REMOTE=%~2"
set "P_URL=%~3"
echo.
echo --- 推送 !P_NAME! [!P_REMOTE!] ---

git remote get-url !P_REMOTE! >nul 2>&1
if errorlevel 1 (
    if "!P_URL!"=="" (
        echo [跳过] !P_NAME! 未配置 remote，也没有预填 URL。
        set /a PUSH_FAIL+=1
        exit /b 0
    )
    echo 正在添加 remote: !P_REMOTE! -^> !P_URL!
    git remote add !P_REMOTE! "!P_URL!"
    if errorlevel 1 (
        echo [失败] 添加 remote 失败。
        set /a PUSH_FAIL+=1
        exit /b 0
    )
)

echo 执行: git push -u !P_REMOTE! !BRANCH!
git push -u !P_REMOTE! !BRANCH!
if errorlevel 1 (
    echo [失败] !P_NAME! 推送失败。
    set /a PUSH_FAIL+=1
) else (
    echo [成功] !P_NAME! 推送完成。
    set /a PUSH_OK+=1
)
exit /b 0

REM ======================== 配置远程 ========================
:FLOW_CONFIG
cls
echo.
echo -------- 配置远程仓库 --------
call :DETECT_REMOTES
call :SHOW_REMOTES
echo.
echo   [1] 配置 / 更新 GitHub
echo   [2] 配置 / 更新 Gitee
echo   [3] 配置 / 更新 GitCode
echo   [4] 从当前 origin 同步识别
echo   [0] 返回
echo.
set /p CFG=请选择: 

if "!CFG!"=="1" call :CONFIG_ONE GitHub github URL_GITHUB
if "!CFG!"=="2" call :CONFIG_ONE Gitee gitee URL_GITEE
if "!CFG!"=="3" call :CONFIG_ONE GitCode gitcode URL_GITCODE
if "!CFG!"=="4" (
    call :DETECT_REMOTES
    echo 已重新识别。
    pause
)
if "!CFG!"=="0" goto MAIN_MENU
call :DETECT_REMOTES
goto FLOW_CONFIG

:CONFIG_ONE
set "C_NAME=%~1"
set "C_REMOTE=%~2"
set "C_VAR=%~3"
echo.
echo 配置 !C_NAME!  remote 名: !C_REMOTE!
call set "OLD_URL=%%%C_VAR%%%"
if defined OLD_URL (
    echo 当前预填/已知: !OLD_URL!
) else (
    echo 当前预填/已知: 无
)
set /p NEW_URL=请输入仓库 URL 直接回车保留原值: 
if "!NEW_URL!"=="" set "NEW_URL=!OLD_URL!"
if "!NEW_URL!"=="" (
    echo URL 为空，取消。
    pause
    exit /b 0
)
set "!C_VAR!=!NEW_URL!"

git remote get-url !C_REMOTE! >nul 2>&1
if errorlevel 1 (
    echo 添加 remote !C_REMOTE! ...
    git remote add !C_REMOTE! "!NEW_URL!"
) else (
    echo 更新 remote !C_REMOTE! ...
    git remote set-url !C_REMOTE! "!NEW_URL!"
)
if errorlevel 1 (
    echo 配置失败。
) else (
    echo !C_NAME! 配置成功。
    if /i "!C_REMOTE!"=="github" set "REMOTE_GITHUB=github"
    if /i "!C_REMOTE!"=="gitee" set "REMOTE_GITEE=gitee"
    if /i "!C_REMOTE!"=="gitcode" set "REMOTE_GITCODE=gitcode"
)
pause
exit /b 0

REM ======================== 详细状态 ========================
:FLOW_STATUS
echo.
echo -------- 详细状态 --------
git status
echo.
echo -------- 最近提交 --------
git --no-pager log -5 --oneline
echo.
echo -------- 远程列表 --------
git remote -v
echo.
pause
goto MAIN_MENU

:FATAL
echo.
pause
exit /b 1

:EXIT_OK
echo.
echo 已退出。
endlocal
exit /b 0
