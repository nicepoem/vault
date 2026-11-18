@echo off
chcp 65001 >nul
cd /d "%~dp0"
setlocal EnableDelayedExpansion
title Vault Git Push

REM ============================================================
REM  Fill remote URLs below (used when remote is missing)
REM ============================================================
set "URL_GITHUB=https://github.com/nicepoem/vault.git"
set "URL_GITEE=https://gitee.com/nicepoem/vault.git"
set "URL_GITCODE=https://gitcode.com/nicepoem/vault.git"

set "REMOTE_GITHUB=github"
set "REMOTE_GITEE=gitee"
set "REMOTE_GITCODE=gitcode"

call :INIT
goto MAIN_MENU

REM ======================== INIT ========================
:INIT
for /f "delims=" %%i in ('git rev-parse --show-toplevel 2^>nul') do set "REPO=%%i"
if not defined REPO (
    echo [ERROR] Not a git repository.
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
    if /i "%%a"=="origin" if /i "%%b" NEQ "" (
        echo %%b | findstr /i "github.com" >nul && (
            if not defined HAS_GITHUB (
                set "HAS_GITHUB=1"
                set "REMOTE_GITHUB=origin"
                set "CUR_GITHUB=%%b"
            )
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

REM ======================== MAIN MENU ========================
:MAIN_MENU
cls
echo.
echo  ========================================================
echo                    Vault Git Push Tool
echo  ========================================================
echo   Repo   : !REPO!
echo   Branch : !BRANCH!
echo  --------------------------------------------------------
call :SHOW_REMOTES
echo  --------------------------------------------------------
call :SHOW_STATUS
echo  --------------------------------------------------------
echo   [1] Commit and push
echo   [2] Push only
echo   [3] Configure remotes
echo   [4] Show detailed status
echo   [0] Exit
echo  ========================================================
echo.
set /p MENU=Select [0-4]: 

if "!MENU!"=="1" goto FLOW_COMMIT_PUSH
if "!MENU!"=="2" goto FLOW_PUSH_ONLY
if "!MENU!"=="3" goto FLOW_CONFIG
if "!MENU!"=="4" goto FLOW_STATUS
if "!MENU!"=="0" goto EXIT_OK
echo Invalid option.
timeout /t 1 >nul
goto MAIN_MENU

REM ======================== DISPLAY ========================
:SHOW_REMOTES
echo   Remotes:
if defined HAS_GITHUB (
    echo     [OK] GitHub   ^<!REMOTE_GITHUB!^>  !CUR_GITHUB!
) else if defined URL_GITHUB (
    echo     [--] GitHub   not added, URL preset
) else (
    echo     [--] GitHub   not configured
)
if defined HAS_GITEE (
    echo     [OK] Gitee    ^<!REMOTE_GITEE!^>  !CUR_GITEE!
) else if defined URL_GITEE (
    echo     [--] Gitee    not added, URL preset
) else (
    echo     [--] Gitee    not configured
)
if defined HAS_GITCODE (
    echo     [OK] GitCode  ^<!REMOTE_GITCODE!^>  !CUR_GITCODE!
) else if defined URL_GITCODE (
    echo     [--] GitCode  not added, URL preset
) else (
    echo     [--] GitCode  not configured
)
exit /b 0

:SHOW_STATUS
set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"
if defined HAS_CHANGE (
    echo   Worktree: has uncommitted changes
    git status -sb
) else (
    echo   Worktree: clean
    git status -sb
)
exit /b 0

REM ======================== COMMIT + PUSH ========================
:FLOW_COMMIT_PUSH
echo.
echo -------- Commit and push --------
set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"
if not defined HAS_CHANGE (
    echo No changes to commit. Use [2] Push only.
    echo.
    pause
    goto MAIN_MENU
)

echo.
echo Changed files:
git status --short
echo.
for /f "usebackq delims=" %%t in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd HH:mm:ss'"`) do set "MSG_DEFAULT=%%t"
echo Default message: !MSG_DEFAULT!
set /p MSG=Commit message [Enter = timestamp]: 
if "!MSG!"=="" set "MSG=!MSG_DEFAULT!"

call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU

echo.
echo === 1/3 Staging ===
git add -A
if errorlevel 1 (
    echo Staging failed.
    pause
    goto MAIN_MENU
)
echo Staging done.

echo.
echo === 2/3 Commit ===
git commit -m "!MSG!"
if errorlevel 1 (
    echo Commit failed.
    pause
    goto MAIN_MENU
)
git --no-pager log -1 --oneline
echo Commit done.

echo.
echo === 3/3 Push selected platforms ===
call :PUSH_SELECTED
echo.
pause
goto MAIN_MENU

REM ======================== PUSH ONLY ========================
:FLOW_PUSH_ONLY
echo.
echo -------- Push only --------
git --no-pager log -1 --oneline
echo.
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU
echo.
call :PUSH_SELECTED
echo.
pause
goto MAIN_MENU

REM ======================== SELECT PLATFORMS ========================
:SELECT_PLATFORMS
set "SEL_GITHUB="
set "SEL_GITEE="
set "SEL_GITCODE="
set "SEL_ANY="
echo.
echo Select platforms:
echo   [1] GitHub
echo   [2] Gitee
echo   [3] GitCode
echo   [12] GitHub + Gitee
echo   [13] GitHub + GitCode
echo   [23] Gitee + GitCode
echo   [A] All configured
echo   [0] Cancel
echo.
set /p PLAT=Choice: 

if "!PLAT!"=="0" exit /b 0
if /i "!PLAT!"=="a" goto SEL_ALL

echo !PLAT! | findstr "1" >nul && set "SEL_GITHUB=1"
echo !PLAT! | findstr "2" >nul && set "SEL_GITEE=1"
echo !PLAT! | findstr "3" >nul && set "SEL_GITCODE=1"

if defined SEL_GITHUB set "SEL_ANY=1"
if defined SEL_GITEE set "SEL_ANY=1"
if defined SEL_GITCODE set "SEL_ANY=1"
if not defined SEL_ANY (
    echo No platform selected.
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
    echo No remotes configured. Use [3] first.
    pause
    exit /b 0
)
call :PRINT_SELECTION
exit /b 0

:PRINT_SELECTION
echo.
echo Will push to:
if defined SEL_GITHUB echo   - GitHub
if defined SEL_GITEE echo   - Gitee
if defined SEL_GITCODE echo   - GitCode
exit /b 0

REM ======================== PUSH ========================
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
echo Result: !PUSH_OK! ok, !PUSH_FAIL! failed
exit /b 0

:PUSH_ONE
set "P_NAME=%~1"
set "P_REMOTE=%~2"
set "P_URL=%~3"
echo.
echo --- Push !P_NAME! [!P_REMOTE!] ---

git remote get-url !P_REMOTE! >nul 2>&1
if errorlevel 1 (
    if "!P_URL!"=="" (
        echo [SKIP] !P_NAME! has no remote and no preset URL.
        set /a PUSH_FAIL+=1
        exit /b 0
    )
    echo Adding remote: !P_REMOTE! -^> !P_URL!
    git remote add !P_REMOTE! "!P_URL!"
    if errorlevel 1 (
        echo [FAIL] Could not add remote.
        set /a PUSH_FAIL+=1
        exit /b 0
    )
)

echo Running: git push -u !P_REMOTE! !BRANCH!
git push -u !P_REMOTE! !BRANCH!
if errorlevel 1 (
    echo [FAIL] !P_NAME! push failed.
    set /a PUSH_FAIL+=1
) else (
    echo [OK] !P_NAME! push done.
    set /a PUSH_OK+=1
)
exit /b 0

REM ======================== CONFIG ========================
:FLOW_CONFIG
cls
echo.
echo -------- Configure remotes --------
call :DETECT_REMOTES
call :SHOW_REMOTES
echo.
echo   [1] Configure GitHub
echo   [2] Configure Gitee
echo   [3] Configure GitCode
echo   [4] Re-detect remotes
echo   [0] Back
echo.
set /p CFG=Choice: 

if "!CFG!"=="1" call :CONFIG_ONE GitHub github URL_GITHUB
if "!CFG!"=="2" call :CONFIG_ONE Gitee gitee URL_GITEE
if "!CFG!"=="3" call :CONFIG_ONE GitCode gitcode URL_GITCODE
if "!CFG!"=="4" (
    call :DETECT_REMOTES
    echo Re-detected.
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
echo Configure !C_NAME!  remote name: !C_REMOTE!
call set "OLD_URL=%%%C_VAR%%%"
if defined OLD_URL (
    echo Current: !OLD_URL!
) else (
    echo Current: none
)
set /p NEW_URL=New URL [Enter keeps current]: 
if "!NEW_URL!"=="" set "NEW_URL=!OLD_URL!"
if "!NEW_URL!"=="" (
    echo Empty URL, cancelled.
    pause
    exit /b 0
)
set "!C_VAR!=!NEW_URL!"

git remote get-url !C_REMOTE! >nul 2>&1
if errorlevel 1 (
    echo Adding remote !C_REMOTE! ...
    git remote add !C_REMOTE! "!NEW_URL!"
) else (
    echo Updating remote !C_REMOTE! ...
    git remote set-url !C_REMOTE! "!NEW_URL!"
)
if errorlevel 1 (
    echo Config failed.
) else (
    echo !C_NAME! configured.
    if /i "!C_REMOTE!"=="github" set "REMOTE_GITHUB=github"
    if /i "!C_REMOTE!"=="gitee" set "REMOTE_GITEE=gitee"
    if /i "!C_REMOTE!"=="gitcode" set "REMOTE_GITCODE=gitcode"
)
pause
exit /b 0

REM ======================== STATUS ========================
:FLOW_STATUS
echo.
echo -------- Status --------
git status
echo.
echo -------- Recent commits --------
git --no-pager log -5 --oneline
echo.
echo -------- Remotes --------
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
echo Bye.
endlocal
exit /b 0
