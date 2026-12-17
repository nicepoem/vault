@echo off
chcp 65001 >nul
cd /d "%~dp0"
setlocal EnableDelayedExpansion
title Vault Git Tool

REM ============================================================
REM  Preset remote URLs (used when remote is missing)
REM ============================================================
set "URL_GITHUB=https://github.com/nicepoem/vault.git"
set "URL_GITEE=https://gitee.com/nicepoem/vault.git"
set "URL_GITCODE=https://gitcode.com/nicepoem/vault.git"

set "REMOTE_GITHUB=github"
set "REMOTE_GITEE=gitee"
set "REMOTE_GITCODE=gitcode"
set "LAST_RESULT="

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
set "HAS_ORIGIN="
set "CUR_GITHUB="
set "CUR_GITEE="
set "CUR_GITCODE="
set "CUR_ORIGIN="
set "REMOTE_GITHUB=github"
set "REMOTE_GITEE=gitee"
set "REMOTE_GITCODE=gitcode"

for /f "tokens=1,2" %%a in ('git remote -v 2^>nul') do (
    if /i "%%a"=="github" if /i "%%b" NEQ "" if not defined HAS_GITHUB (
        set "HAS_GITHUB=1"
        set "CUR_GITHUB=%%b"
        set "REMOTE_GITHUB=github"
    )
    if /i "%%a"=="gitee" if /i "%%b" NEQ "" if not defined HAS_GITEE (
        set "HAS_GITEE=1"
        set "CUR_GITEE=%%b"
        set "REMOTE_GITEE=gitee"
    )
    if /i "%%a"=="gitcode" if /i "%%b" NEQ "" if not defined HAS_GITCODE (
        set "HAS_GITCODE=1"
        set "CUR_GITCODE=%%b"
        set "REMOTE_GITCODE=gitcode"
    )
    if /i "%%a"=="origin" if /i "%%b" NEQ "" if not defined HAS_ORIGIN (
        set "HAS_ORIGIN=1"
        set "CUR_ORIGIN=%%b"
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
if defined CUR_GITHUB set "URL_GITHUB=!CUR_GITHUB!"
if defined CUR_GITEE set "URL_GITEE=!CUR_GITEE!"
if defined CUR_GITCODE set "URL_GITCODE=!CUR_GITCODE!"
exit /b 0

:REFRESH
call :DETECT_REMOTES
call :ENSURE_URLS
for /f "delims=" %%i in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set "BRANCH=%%i"
exit /b 0

REM GitHub may need proxy; Gitee/GitCode often fail via local proxy - force direct
:SET_PROXY_ARGS
set "GIT_DIRECT="
if /i "%~1"=="Gitee" set "GIT_DIRECT=1"
if /i "%~1"=="GitCode" set "GIT_DIRECT=1"
exit /b 0

REM ======================== MAIN MENU ========================
:MAIN_MENU
cls
call :REFRESH
echo.
echo  ================================================================================
echo                          Vault Multi-Remote Git Tool
echo  ================================================================================
echo   Repo   : !REPO!
echo   Branch : !BRANCH!
echo  --------------------------------------------------------------------------------
call :SHOW_REMOTES
echo  --------------------------------------------------------------------------------
call :SHOW_STATUS_BRIEF
if defined LAST_RESULT echo   Last   : !LAST_RESULT!
echo  --------------------------------------------------------------------------------
echo   [1] Commit + Push
echo   [2] Push only
echo   [3] Pull from remotes
echo   [4] Sync  = Pull then Push
echo   [5] Commit only
echo   [Q] Quick save  add + timestamp commit + push all
echo   [6] Configure remotes
echo   [7] Status / Log
echo   [A] Open remotes in browser
echo   [0] Exit
echo  ================================================================================
echo.
set /p MENU=Select: 

if "!MENU!"=="1" goto FLOW_COMMIT_PUSH
if "!MENU!"=="2" goto FLOW_PUSH_ONLY
if "!MENU!"=="3" goto FLOW_PULL
if "!MENU!"=="4" goto FLOW_SYNC
if "!MENU!"=="5" goto FLOW_COMMIT_ONLY
if "!MENU!"=="6" goto FLOW_CONFIG
if "!MENU!"=="7" goto FLOW_STATUS
if /i "!MENU!"=="q" goto FLOW_QUICK
if /i "!MENU!"=="a" goto FLOW_OPEN
if "!MENU!"=="0" goto EXIT_OK
echo Invalid option.
ping -n 2 127.0.0.1 >nul
goto MAIN_MENU

:CONFIRM_YES
set /p CF_YES=Type YES to continue: 
if /i "!CF_YES!"=="YES" exit /b 0
echo Cancelled.
exit /b 1

:SHOW_REMOTES
echo   Remotes:
if defined HAS_GITHUB (
    echo     [OK] GitHub   ^<!REMOTE_GITHUB!^>  !CUR_GITHUB!
) else if not "!URL_GITHUB!"=="" (
    echo     [--] GitHub   not added, URL preset
) else (
    echo     [--] GitHub   not configured
)
if defined HAS_GITEE (
    echo     [OK] Gitee    ^<!REMOTE_GITEE!^>  !CUR_GITEE!
) else if not "!URL_GITEE!"=="" (
    echo     [--] Gitee    not added, URL preset
) else (
    echo     [--] Gitee    not configured
)
if defined HAS_GITCODE (
    echo     [OK] GitCode  ^<!REMOTE_GITCODE!^>  !CUR_GITCODE!
) else if not "!URL_GITCODE!"=="" (
    echo     [--] GitCode  not added, URL preset
) else (
    echo     [--] GitCode  not configured
)
if defined HAS_ORIGIN echo     [..] origin   !CUR_ORIGIN!
exit /b 0

:SHOW_STATUS_BRIEF
set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"
if defined HAS_CHANGE echo   Worktree: DIRTY
if not defined HAS_CHANGE echo   Worktree: clean
git status -sb
exit /b 0

:GET_TIMESTAMP
for /f "usebackq delims=" %%t in (`powershell -NoProfile -Command "Get-Date -Format 'yyyy-MM-dd HH:mm:ss'"`) do set "MSG_DEFAULT=%%t"
exit /b 0

REM ======================== PLATFORM SELECT ========================
:SELECT_PLATFORMS
set "SEL_GITHUB="
set "SEL_GITEE="
set "SEL_GITCODE="
set "SEL_ANY="
echo.
echo Select platforms:
echo   [1] GitHub  [2] Gitee  [3] GitCode
echo   [12]/[13]/[23]/[123] combinations
echo   [A] All configured ^(default^)  [0] Cancel
echo.
set /p PLAT=Choice [Enter=A]: 
if "!PLAT!"=="" set "PLAT=A"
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
if not defined SEL_GITHUB if not "!URL_GITHUB!"=="" set "SEL_GITHUB=1"
if not defined SEL_GITEE if not "!URL_GITEE!"=="" set "SEL_GITEE=1"
if not defined SEL_GITCODE if not "!URL_GITCODE!"=="" set "SEL_GITCODE=1"
if defined SEL_GITHUB set "SEL_ANY=1"
if defined SEL_GITEE set "SEL_ANY=1"
if defined SEL_GITCODE set "SEL_ANY=1"
if not defined SEL_ANY (
    echo No remotes configured. Use [6] first.
    pause
    exit /b 0
)
call :PRINT_SELECTION
exit /b 0

:PRINT_SELECTION
echo.
echo Selected:
if defined SEL_GITHUB echo   - GitHub
if defined SEL_GITEE echo   - Gitee
if defined SEL_GITCODE echo   - GitCode
exit /b 0

REM ======================== FLOWS ========================
:FLOW_COMMIT_PUSH
echo.
echo --------------------------------------------------------------------------------
echo   Commit + Push
echo --------------------------------------------------------------------------------
call :DO_COMMIT
if errorlevel 1 goto MAIN_MENU
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU
echo.
echo === Push ===
call :PUSH_SELECTED
echo.
pause
goto MAIN_MENU

:FLOW_PUSH_ONLY
echo.
echo --------------------------------------------------------------------------------
echo   Push only
echo --------------------------------------------------------------------------------
git --no-pager log -1 --oneline
echo.
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU
echo.
call :PUSH_SELECTED
echo.
pause
goto MAIN_MENU

:FLOW_PULL
echo.
echo --------------------------------------------------------------------------------
echo   Pull from remotes
echo --------------------------------------------------------------------------------
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU
echo.
call :PULL_SELECTED
echo.
pause
goto MAIN_MENU

:FLOW_SYNC
echo.
echo --------------------------------------------------------------------------------
echo   Sync = Pull then Push
echo --------------------------------------------------------------------------------
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU
echo.
echo === Pull ===
call :PULL_SELECTED
set "SYNC_PULL=!LAST_RESULT!"
echo.
echo === Push ===
call :PUSH_SELECTED
set "LAST_RESULT=sync; !SYNC_PULL!; !LAST_RESULT!"
echo.
pause
goto MAIN_MENU

:FLOW_COMMIT_ONLY
echo.
echo --------------------------------------------------------------------------------
echo   Commit only
echo --------------------------------------------------------------------------------
call :DO_COMMIT
echo.
pause
goto MAIN_MENU

:DO_COMMIT
set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"
if not defined HAS_CHANGE (
    echo No changes to commit.
    exit /b 1
)
echo.
echo Changed files:
git status --short
echo.
echo === Staging all ===
git add -A
if errorlevel 1 (
    echo Staging failed.
    exit /b 1
)
call :GET_TIMESTAMP
echo.
echo Default message: !MSG_DEFAULT!
set /p MSG=Commit message [Enter=timestamp]: 
if "!MSG!"=="" set "MSG=!MSG_DEFAULT!"
echo.
echo === Commit ===
git commit -m "!MSG!"
if errorlevel 1 (
    echo Commit failed.
    exit /b 1
)
git --no-pager log -1 --oneline
echo Commit done.
exit /b 0

:PUSH_SELECTED
set "PUSH_OK=0"
set "PUSH_FAIL=0"
if defined SEL_GITHUB call :PUSH_ONE GitHub !REMOTE_GITHUB! "!URL_GITHUB!"
if defined SEL_GITEE call :PUSH_ONE Gitee !REMOTE_GITEE! "!URL_GITEE!"
if defined SEL_GITCODE call :PUSH_ONE GitCode !REMOTE_GITCODE! "!URL_GITCODE!"
echo.
echo Push result: !PUSH_OK! ok, !PUSH_FAIL! failed
set "LAST_RESULT=push !PUSH_OK! ok, !PUSH_FAIL! failed"
exit /b 0

:PULL_SELECTED
set "PULL_OK=0"
set "PULL_FAIL=0"
if defined SEL_GITHUB call :PULL_ONE GitHub !REMOTE_GITHUB! "!URL_GITHUB!"
if defined SEL_GITEE call :PULL_ONE Gitee !REMOTE_GITEE! "!URL_GITEE!"
if defined SEL_GITCODE call :PULL_ONE GitCode !REMOTE_GITCODE! "!URL_GITCODE!"
echo.
echo Pull result: !PULL_OK! ok, !PULL_FAIL! failed
set "LAST_RESULT=pull !PULL_OK! ok, !PULL_FAIL! failed"
exit /b 0

:ENSURE_REMOTE
set "P_NAME=%~1"
set "P_REMOTE=%~2"
set "P_URL=%~3"
git remote get-url !P_REMOTE! >nul 2>&1
if not errorlevel 1 exit /b 0
if "!P_URL!"=="" (
    echo [SKIP] !P_NAME! has no remote and no preset URL.
    exit /b 1
)
echo Adding remote: !P_REMOTE! -^> !P_URL!
git remote add !P_REMOTE! "!P_URL!"
if errorlevel 1 (
    echo [FAIL] Could not add remote.
    exit /b 1
)
exit /b 0

:PUSH_ONE
set "P_NAME=%~1"
set "P_REMOTE=%~2"
set "P_URL=%~3"
echo.
echo --- Push !P_NAME! [!P_REMOTE!] ---
call :ENSURE_REMOTE "!P_NAME!" "!P_REMOTE!" "!P_URL!"
if errorlevel 1 (
    set /a PUSH_FAIL+=1
    exit /b 0
)
call :SET_PROXY_ARGS "!P_NAME!"
echo Running: git push -u !P_REMOTE! !BRANCH!
if defined GIT_DIRECT (
    echo ^(direct, bypass proxy^)
    git -c http.proxy= -c https.proxy= push -u !P_REMOTE! !BRANCH!
) else (
    git push -u !P_REMOTE! !BRANCH!
)
if errorlevel 1 (
    echo [FAIL] !P_NAME! push failed.
    set /a PUSH_FAIL+=1
) else (
    echo [OK] !P_NAME! push done.
    set /a PUSH_OK+=1
)
exit /b 0

:PULL_ONE
set "P_NAME=%~1"
set "P_REMOTE=%~2"
set "P_URL=%~3"
echo.
echo --- Pull !P_NAME! [!P_REMOTE!] ---
call :ENSURE_REMOTE "!P_NAME!" "!P_REMOTE!" "!P_URL!"
if errorlevel 1 (
    set /a PULL_FAIL+=1
    exit /b 0
)
call :SET_PROXY_ARGS "!P_NAME!"
echo Running: git pull --ff-only !P_REMOTE! !BRANCH!
if defined GIT_DIRECT (
    echo ^(direct, bypass proxy^)
    git -c http.proxy= -c https.proxy= pull --ff-only !P_REMOTE! !BRANCH!
) else (
    git pull --ff-only !P_REMOTE! !BRANCH!
)
if errorlevel 1 (
    echo Fast-forward failed, try merge pull...
    if defined GIT_DIRECT (
        git -c http.proxy= -c https.proxy= pull !P_REMOTE! !BRANCH!
    ) else (
        git pull !P_REMOTE! !BRANCH!
    )
    if errorlevel 1 (
        echo [FAIL] !P_NAME! pull failed.
        set /a PULL_FAIL+=1
    ) else (
        echo [OK] !P_NAME! merge pull done.
        set /a PULL_OK+=1
    )
) else (
    echo [OK] !P_NAME! pull done.
    set /a PULL_OK+=1
)
exit /b 0

REM ======================== 6 CONFIG ========================
:FLOW_CONFIG
cls
call :REFRESH
echo.
echo --------------------------------------------------------------------------------
echo   Configure remotes
echo --------------------------------------------------------------------------------
call :SHOW_REMOTES
echo.
echo   [1] Add/Update GitHub
echo   [2] Add/Update Gitee
echo   [3] Add/Update GitCode
echo   [4] Remove a remote
echo   [5] Remove duplicate origin
echo   [6] Show git remote -v
echo   [7] Apply all preset URLs
echo   [0] Back
echo.
set /p CFG=Choice: 

if "!CFG!"=="1" call :CONFIG_ONE GitHub github URL_GITHUB
if "!CFG!"=="2" call :CONFIG_ONE Gitee gitee URL_GITEE
if "!CFG!"=="3" call :CONFIG_ONE GitCode gitcode URL_GITCODE
if "!CFG!"=="4" goto CONFIG_REMOVE
if "!CFG!"=="5" goto CONFIG_DROP_ORIGIN
if "!CFG!"=="6" (
    echo.
    git remote -v
    echo.
    pause
)
if "!CFG!"=="7" goto CONFIG_APPLY_ALL
if "!CFG!"=="0" goto MAIN_MENU
goto FLOW_CONFIG

:CONFIG_ONE
set "C_NAME=%~1"
set "C_REMOTE=%~2"
set "C_VAR=%~3"
call set "C_CUR=%%%C_VAR%%%"
echo.
echo Configure !C_NAME!  remote: !C_REMOTE!
echo Current: !C_CUR!
set /p NEW_URL=New URL [Enter keeps current]: 
if "!NEW_URL!"=="" set "NEW_URL=!C_CUR!"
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
if errorlevel 1 (echo Failed.) else (echo !C_NAME! done.)
pause
exit /b 0

:CONFIG_REMOVE
echo.
git remote
echo.
set /p RM_NAME=Remote name to remove: 
if "!RM_NAME!"=="" goto FLOW_CONFIG
echo Will remove remote: !RM_NAME!
call :CONFIRM_YES
if errorlevel 1 goto FLOW_CONFIG
git remote remove !RM_NAME!
if errorlevel 1 (echo Remove failed.) else (echo Removed !RM_NAME!.)
pause
goto FLOW_CONFIG

:CONFIG_DROP_ORIGIN
if not defined HAS_ORIGIN (
    echo No origin remote.
    pause
    goto FLOW_CONFIG
)
echo origin -^> !CUR_ORIGIN!
call :CONFIRM_YES
if errorlevel 1 goto FLOW_CONFIG
git remote remove origin
echo origin removed.
pause
goto FLOW_CONFIG

:CONFIG_APPLY_ALL
echo Applying preset URLs...
call :CONFIG_APPLY_ONE github "!URL_GITHUB!"
call :CONFIG_APPLY_ONE gitee "!URL_GITEE!"
call :CONFIG_APPLY_ONE gitcode "!URL_GITCODE!"
echo Done.
pause
goto FLOW_CONFIG

:CONFIG_APPLY_ONE
set "A_REMOTE=%~1"
set "A_URL=%~2"
if "!A_URL!"=="" exit /b 0
git remote get-url !A_REMOTE! >nul 2>&1
if errorlevel 1 (
    git remote add !A_REMOTE! "!A_URL!"
    echo Added !A_REMOTE!
) else (
    git remote set-url !A_REMOTE! "!A_URL!"
    echo Updated !A_REMOTE!
)
exit /b 0

REM ======================== 7 STATUS ========================
:FLOW_STATUS
cls
echo.
echo --------------------------------------------------------------------------------
echo   Status / Log
echo --------------------------------------------------------------------------------
echo   [1] git status
echo   [2] Recent commits
echo   [3] Remote list
echo   [4] Fetch all remotes
echo   [5] Compare remotes
echo   [0] Back
echo.
set /p ST=Choice: 
if "!ST!"=="1" (
    git status
    echo.
    pause
)
if "!ST!"=="2" (
    git --no-pager log -15 --oneline --decorate
    echo.
    pause
)
if "!ST!"=="3" (
    git remote -v
    echo.
    pause
)
if "!ST!"=="4" goto STATUS_FETCH
if "!ST!"=="5" goto STATUS_COMPARE
if "!ST!"=="0" goto MAIN_MENU
goto FLOW_STATUS

:STATUS_FETCH
if defined HAS_GITHUB (
    echo fetch !REMOTE_GITHUB! ...
    git fetch !REMOTE_GITHUB!
)
if defined HAS_GITEE (
    echo fetch !REMOTE_GITEE! ...
    git -c http.proxy= -c https.proxy= fetch !REMOTE_GITEE!
)
if defined HAS_GITCODE (
    echo fetch !REMOTE_GITCODE! ...
    git -c http.proxy= -c https.proxy= fetch !REMOTE_GITCODE!
)
echo.
pause
goto FLOW_STATUS

:STATUS_COMPARE
if defined HAS_GITHUB (
    echo.
    echo -- GitHub ^(!REMOTE_GITHUB!/!BRANCH!^) --
    git rev-list --left-right --count !REMOTE_GITHUB!/!BRANCH!...HEAD 2>nul || echo Cannot compare ^(fetch first^)
)
if defined HAS_GITEE (
    echo.
    echo -- Gitee ^(!REMOTE_GITEE!/!BRANCH!^) --
    git rev-list --left-right --count !REMOTE_GITEE!/!BRANCH!...HEAD 2>nul || echo Cannot compare ^(fetch first^)
)
if defined HAS_GITCODE (
    echo.
    echo -- GitCode ^(!REMOTE_GITCODE!/!BRANCH!^) --
    git rev-list --left-right --count !REMOTE_GITCODE!/!BRANCH!...HEAD 2>nul || echo Cannot compare ^(fetch first^)
)
echo.
pause
goto FLOW_STATUS

REM ======================== Q QUICK SAVE ========================
:FLOW_QUICK
echo.
echo --------------------------------------------------------------------------------
echo   Quick save
echo --------------------------------------------------------------------------------
echo add all + timestamp commit + push all remotes
echo.
set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"
if not defined HAS_CHANGE (
    echo No changes. Push all remotes only?
    set /p QP=Push all? [Y/n]: 
    if /i "!QP!"=="n" goto MAIN_MENU
    set "SEL_GITHUB=" & set "SEL_GITEE=" & set "SEL_GITCODE=" & set "SEL_ANY="
    call :SEL_ALL
    if "!SEL_ANY!"=="" goto MAIN_MENU
    call :PUSH_SELECTED
    echo.
    pause
    goto MAIN_MENU
)
echo Changed files:
git status --short
echo.
call :GET_TIMESTAMP
echo Message: !MSG_DEFAULT!
set /p MSG=Edit message [Enter=keep]: 
if "!MSG!"=="" set "MSG=!MSG_DEFAULT!"
echo.
echo === 1/3 Staging all ===
git add -A
if errorlevel 1 (
    echo Staging failed.
    pause
    goto MAIN_MENU
)
echo.
echo === 2/3 Commit ===
git commit -m "!MSG!"
if errorlevel 1 (
    echo Commit failed.
    pause
    goto MAIN_MENU
)
git --no-pager log -1 --oneline
echo.
echo === 3/3 Push all ===
set "SEL_GITHUB=" & set "SEL_GITEE=" & set "SEL_GITCODE=" & set "SEL_ANY="
call :SEL_ALL
if "!SEL_ANY!"=="" (
    echo No remotes to push.
    pause
    goto MAIN_MENU
)
call :PUSH_SELECTED
set "LAST_RESULT=quick-save done; !LAST_RESULT!"
echo.
pause
goto MAIN_MENU

REM ======================== A OPEN ========================
:FLOW_OPEN
echo.
echo Open remotes in browser:
echo   [1] GitHub  [2] Gitee  [3] GitCode  [A] All  [0] Back
set /p OP=Choice: 
if "!OP!"=="0" goto MAIN_MENU
if /i "!OP!"=="a" (
    if not "!URL_GITHUB!"=="" start "" "!URL_GITHUB!"
    if not "!URL_GITEE!"=="" start "" "!URL_GITEE!"
    if not "!URL_GITCODE!"=="" start "" "!URL_GITCODE!"
    goto MAIN_MENU
)
if "!OP!"=="1" if not "!URL_GITHUB!"=="" start "" "!URL_GITHUB!"
if "!OP!"=="2" if not "!URL_GITEE!"=="" start "" "!URL_GITEE!"
if "!OP!"=="3" if not "!URL_GITCODE!"=="" start "" "!URL_GITCODE!"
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
