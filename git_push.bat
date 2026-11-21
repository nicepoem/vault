@echo off
chcp 65001 >nul
cd /d "%~dp0"
setlocal EnableDelayedExpansion
title Vault Git Tool

REM ============================================================
REM  Preset remote URLs (used when remote is missing)
REM  Change these for other projects, or use menu [6]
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
if defined CUR_GITHUB if "!URL_GITHUB!"=="" set "URL_GITHUB=!CUR_GITHUB!"
if defined CUR_GITEE if "!URL_GITEE!"=="" set "URL_GITEE=!CUR_GITEE!"
if defined CUR_GITCODE if "!URL_GITCODE!"=="" set "URL_GITCODE=!CUR_GITCODE!"
if defined CUR_GITHUB set "URL_GITHUB=!CUR_GITHUB!"
if defined CUR_GITEE set "URL_GITEE=!CUR_GITEE!"
if defined CUR_GITCODE set "URL_GITCODE=!CUR_GITCODE!"
exit /b 0

:REFRESH
call :DETECT_REMOTES
call :ENSURE_URLS
for /f "delims=" %%i in ('git rev-parse --abbrev-ref HEAD 2^>nul') do set "BRANCH=%%i"
exit /b 0

REM ======================== MAIN MENU ========================
:MAIN_MENU
cls
call :REFRESH
echo.
echo  ========================================================
echo                 Vault Multi-Remote Git Tool
echo  ========================================================
echo   Repo   : !REPO!
echo   Branch : !BRANCH!
echo  --------------------------------------------------------
call :SHOW_REMOTES
echo  --------------------------------------------------------
call :SHOW_STATUS_BRIEF
if defined LAST_RESULT echo   Last   : !LAST_RESULT!
echo  --------------------------------------------------------
echo   -- Daily --
echo   [1] Commit + Push
echo   [2] Push only
echo   [3] Pull from remotes
echo   [4] Sync  = Pull then Push
echo   [5] Commit only  no push
echo   [Q] Quick save  add + timestamp commit + push all
echo   -- Remotes / Repo --
echo   [6] Configure remotes
echo   [7] Branch tools
echo   [8] Status / Log / Diff
echo   [I] Repo info
echo   [U] Git user config
echo   [P] Protocol switch SSH/HTTPS
echo   -- Tools --
echo   [9] Undo / Reset helpers
echo   [S] Stash tools
echo   [T] Tag tools
echo   [Z] Zip backup  no .git
echo   [A] Open remotes in browser
echo   [H] Credential help
echo   [0] Exit
echo  ========================================================
echo.
set /p MENU=Select: 

if "!MENU!"=="1" goto FLOW_COMMIT_PUSH
if "!MENU!"=="2" goto FLOW_PUSH_ONLY
if "!MENU!"=="3" goto FLOW_PULL
if "!MENU!"=="4" goto FLOW_SYNC
if "!MENU!"=="5" goto FLOW_COMMIT_ONLY
if "!MENU!"=="6" goto FLOW_CONFIG
if "!MENU!"=="7" goto FLOW_BRANCH
if "!MENU!"=="8" goto FLOW_STATUS
if "!MENU!"=="9" goto FLOW_UNDO
if /i "!MENU!"=="q" goto FLOW_QUICK
if /i "!MENU!"=="s" goto FLOW_STASH
if /i "!MENU!"=="t" goto FLOW_TAG
if /i "!MENU!"=="z" goto FLOW_ZIP
if /i "!MENU!"=="a" goto FLOW_OPEN
if /i "!MENU!"=="h" goto FLOW_HELP
if /i "!MENU!"=="i" goto FLOW_INFO
if /i "!MENU!"=="u" goto FLOW_USER
if /i "!MENU!"=="p" goto FLOW_PROTOCOL
if "!MENU!"=="0" goto EXIT_OK
echo Invalid option.
ping -n 2 127.0.0.1 >nul
goto MAIN_MENU

REM ======================== CONFIRM ========================
:CONFIRM_YES
set /p CF_YES=Type YES to continue: 
if /i "!CF_YES!"=="YES" exit /b 0
echo Cancelled.
exit /b 1

REM ======================== DISPLAY ========================
:SHOW_REMOTES
echo   Remotes:
if defined HAS_GITHUB goto SR_GH_OK
if not "!URL_GITHUB!"=="" goto SR_GH_PRESET
echo     [--] GitHub   not configured
goto SR_GITEE
:SR_GH_OK
echo     [OK] GitHub   ^<!REMOTE_GITHUB!^>  !CUR_GITHUB!
goto SR_GITEE
:SR_GH_PRESET
echo     [--] GitHub   not added, URL preset
:SR_GITEE
if defined HAS_GITEE goto SR_GE_OK
if not "!URL_GITEE!"=="" goto SR_GE_PRESET
echo     [--] Gitee    not configured
goto SR_GITCODE
:SR_GE_OK
echo     [OK] Gitee    ^<!REMOTE_GITEE!^>  !CUR_GITEE!
goto SR_GITCODE
:SR_GE_PRESET
echo     [--] Gitee    not added, URL preset
:SR_GITCODE
if defined HAS_GITCODE goto SR_GC_OK
if not "!URL_GITCODE!"=="" goto SR_GC_PRESET
echo     [--] GitCode  not configured
goto SR_ORIGIN
:SR_GC_OK
echo     [OK] GitCode  ^<!REMOTE_GITCODE!^>  !CUR_GITCODE!
goto SR_ORIGIN
:SR_GC_PRESET
echo     [--] GitCode  not added, URL preset
:SR_ORIGIN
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
echo   [1] GitHub
echo   [2] Gitee
echo   [3] GitCode
echo   [12] [13] [23] [123] combinations
echo   [A] All configured   default
echo   [0] Cancel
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
REM also allow preset-only remotes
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

REM ======================== 1 COMMIT + PUSH ========================
:FLOW_COMMIT_PUSH
echo.
echo -------- Commit + Push --------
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

REM ======================== 2 PUSH ONLY ========================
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

REM ======================== 3 PULL ========================
:FLOW_PULL
echo.
echo -------- Pull from remotes --------
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto MAIN_MENU
echo.
call :PULL_SELECTED
echo.
pause
goto MAIN_MENU

REM ======================== 4 SYNC ========================
:FLOW_SYNC
echo.
echo -------- Sync = Pull then Push --------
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

REM ======================== 5 COMMIT ONLY ========================
:FLOW_COMMIT_ONLY
echo.
echo -------- Commit only --------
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
echo Stage mode:
echo   [A] Stage all   default
echo   [S] Select files by number
echo   [0] Cancel
set /p STAGE_MODE=Choice [Enter=A]: 
if "!STAGE_MODE!"=="" set "STAGE_MODE=A"
if "!STAGE_MODE!"=="0" exit /b 1
if /i "!STAGE_MODE!"=="s" goto STAGE_SELECT

echo.
echo === Staging all ===
git add -A
if errorlevel 1 (
    echo Staging failed.
    exit /b 1
)
goto DO_COMMIT_MSG

:STAGE_SELECT
echo.
set "IDX=0"
set "FILE_LIST="
for /f "delims=" %%f in ('git status --porcelain') do (
    set /a IDX+=1
    set "LINE=%%f"
    set "FPATH=!LINE:~3!"
    set "FSTATUS=!LINE:~0,2!"
    set "FILE_!IDX!=!FPATH!"
    echo   [!IDX!] !FSTATUS! !FPATH!
)
if !IDX! EQU 0 (
    echo No files.
    exit /b 1
)
echo.
set /p PICKS=Enter numbers e.g. 1,3,5 or A=all: 
if /i "!PICKS!"=="a" (
    git add -A
    goto DO_COMMIT_MSG
)
for %%n in (!PICKS:,= !) do (
    call set "FP=%%FILE_%%n%%"
    if defined FP (
        echo   + !FP!
        git add -- "!FP!"
    ) else (
        echo   skip invalid: %%n
    )
)

:DO_COMMIT_MSG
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

REM ======================== PUSH / PULL ENGINE ========================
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
echo Running: git pull --ff-only !P_REMOTE! !BRANCH!
git pull --ff-only !P_REMOTE! !BRANCH!
if errorlevel 1 (
    echo Fast-forward failed, try merge pull...
    git pull !P_REMOTE! !BRANCH!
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
echo -------- Configure remotes --------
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
    pause
)
if "!CFG!"=="7" goto CONFIG_APPLY_ALL
if "!CFG!"=="0" goto MAIN_MENU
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
)
pause
exit /b 0

:CONFIG_REMOVE
echo.
echo Remotes:
git remote
echo.
set /p RM_NAME=Remote name to remove: 
if "!RM_NAME!"=="" (
    echo Cancelled.
    pause
    goto FLOW_CONFIG
)
echo Will remove remote: !RM_NAME!
call :CONFIRM_YES
if errorlevel 1 goto FLOW_CONFIG
git remote remove !RM_NAME!
if errorlevel 1 (
    echo Remove failed.
) else (
    echo Removed !RM_NAME!.
)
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
echo.
echo Applying preset URLs...
if not "!URL_GITHUB!"=="" call :CONFIG_APPLY_ONE github "!URL_GITHUB!"
if not "!URL_GITEE!"=="" call :CONFIG_APPLY_ONE gitee "!URL_GITEE!"
if not "!URL_GITCODE!"=="" call :CONFIG_APPLY_ONE gitcode "!URL_GITCODE!"
echo Done.
pause
goto FLOW_CONFIG

:CONFIG_APPLY_ONE
set "A_REMOTE=%~1"
set "A_URL=%~2"
git remote get-url !A_REMOTE! >nul 2>&1
if errorlevel 1 (
    git remote add !A_REMOTE! "!A_URL!"
    echo added !A_REMOTE!
) else (
    git remote set-url !A_REMOTE! "!A_URL!"
    echo updated !A_REMOTE!
)
exit /b 0

REM ======================== 7 BRANCH ========================
:FLOW_BRANCH
cls
echo.
echo -------- Branch tools --------
echo Current: !BRANCH!
echo.
git branch -vv
echo.
echo   [1] Switch branch
echo   [2] Create and switch
echo   [3] Rename current branch
echo   [4] Delete local branch
echo   [5] Refresh
echo   [0] Back
echo.
set /p BR=Choice: 
if "!BR!"=="1" goto BR_SWITCH
if "!BR!"=="2" goto BR_CREATE
if "!BR!"=="3" goto BR_RENAME
if "!BR!"=="4" goto BR_DELETE
if "!BR!"=="5" (
    call :REFRESH
    goto FLOW_BRANCH
)
if "!BR!"=="0" goto MAIN_MENU
goto FLOW_BRANCH

:BR_SWITCH
set /p BN=Branch name: 
if "!BN!"=="" goto FLOW_BRANCH
git switch "!BN!"
if errorlevel 1 git checkout "!BN!"
call :REFRESH
pause
goto FLOW_BRANCH

:BR_CREATE
set /p BN=New branch name: 
if "!BN!"=="" goto FLOW_BRANCH
git switch -c "!BN!"
if errorlevel 1 git checkout -b "!BN!"
call :REFRESH
pause
goto FLOW_BRANCH

:BR_RENAME
set /p BN=New name for current branch: 
if "!BN!"=="" goto FLOW_BRANCH
git branch -m "!BN!"
call :REFRESH
pause
goto FLOW_BRANCH

:BR_DELETE
set /p BN=Local branch to delete: 
if "!BN!"=="" goto FLOW_BRANCH
git branch -d "!BN!"
if errorlevel 1 (
    set /p CF=Force delete? [y/N]: 
    if /i "!CF!"=="y" git branch -D "!BN!"
)
pause
goto FLOW_BRANCH

REM ======================== 8 STATUS ========================
:FLOW_STATUS
cls
echo.
echo -------- Status / Log / Diff --------
echo   [1] git status
echo   [2] Recent log
echo   [3] Remotes
echo   [4] Diff unstaged
echo   [5] Diff staged
echo   [6] Fetch all remotes
echo   [7] Compare with each remote
echo   [0] Back
echo.
set /p ST=Choice: 
if "!ST!"=="1" (
    echo.
    git status
    pause
)
if "!ST!"=="2" (
    echo.
    git --no-pager log -15 --oneline --decorate
    pause
)
if "!ST!"=="3" (
    echo.
    git remote -v
    pause
)
if "!ST!"=="4" (
    echo.
    git --no-pager diff
    pause
)
if "!ST!"=="5" (
    echo.
    git --no-pager diff --cached
    pause
)
if "!ST!"=="6" (
    echo.
    if defined HAS_GITHUB git fetch !REMOTE_GITHUB!
    if defined HAS_GITEE git fetch !REMOTE_GITEE!
    if defined HAS_GITCODE git fetch !REMOTE_GITCODE!
    echo Fetch done.
    pause
)
if "!ST!"=="7" goto STATUS_COMPARE
if "!ST!"=="0" goto MAIN_MENU
goto FLOW_STATUS

:STATUS_COMPARE
echo.
if defined HAS_GITHUB (
    git fetch !REMOTE_GITHUB! >nul 2>&1
    echo GitHub:
    git status -sb -u no !REMOTE_GITHUB!/!BRANCH! 2>nul
    git rev-list --left-right --count !BRANCH!...!REMOTE_GITHUB!/!BRANCH! 2>nul
)
if defined HAS_GITEE (
    git fetch !REMOTE_GITEE! >nul 2>&1
    echo Gitee:
    git rev-list --left-right --count !BRANCH!...!REMOTE_GITEE!/!BRANCH! 2>nul
)
if defined HAS_GITCODE (
    git fetch !REMOTE_GITCODE! >nul 2>&1
    echo GitCode:
    git rev-list --left-right --count !BRANCH!...!REMOTE_GITCODE!/!BRANCH! 2>nul
)
echo.
echo Format: ahead behind
pause
goto FLOW_STATUS

REM ======================== 9 UNDO ========================
:FLOW_UNDO
cls
echo.
echo -------- Undo / Reset helpers --------
echo   [1] Soft undo last commit   keep changes staged
echo   [2] Mixed undo last commit  keep changes unstaged
echo   [3] Unstage all
echo   [4] Discard all local changes  DANGER
echo   [0] Back
echo.
set /p UD=Choice: 
if "!UD!"=="1" (
    echo This rewrites local HEAD history.
    git reset --soft HEAD~1
    echo Soft reset done.
    pause
)
if "!UD!"=="2" (
    echo This rewrites local HEAD history.
    git reset HEAD~1
    echo Mixed reset done.
    pause
)
if "!UD!"=="3" (
    git reset
    echo Unstaged.
    pause
)
if "!UD!"=="4" (
    echo Discard ALL local changes and untracked files.
    call :CONFIRM_YES
    if not errorlevel 1 (
        git reset --hard HEAD
        git clean -fd
        echo Discarded.
        set "LAST_RESULT=discarded local changes"
    )
    pause
)
if "!UD!"=="0" goto MAIN_MENU
goto FLOW_UNDO

REM ======================== Q QUICK SAVE ========================
:FLOW_QUICK
echo.
echo -------- Quick save --------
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

REM ======================== S STASH ========================
:FLOW_STASH
cls
echo.
echo -------- Stash tools --------
echo.
git stash list
echo.
echo   [1] Stash push   save WIP include untracked
echo   [2] Stash pop    restore latest
echo   [3] Stash apply  restore keep stash
echo   [4] Stash drop   delete latest
echo   [5] Stash clear  delete all
echo   [6] Stash show
echo   [0] Back
echo.
set /p SH=Choice: 
if "!SH!"=="1" (
    call :GET_TIMESTAMP
    set /p SM=Stash message [Enter=timestamp]: 
    if "!SM!"=="" set "SM=!MSG_DEFAULT!"
    git stash push -u -m "!SM!"
    pause
)
if "!SH!"=="2" (
    git stash pop
    pause
)
if "!SH!"=="3" (
    git stash apply
    pause
)
if "!SH!"=="4" (
    git stash drop
    pause
)
if "!SH!"=="5" (
    echo Clear ALL stashes.
    call :CONFIRM_YES
    if not errorlevel 1 git stash clear
    pause
)
if "!SH!"=="6" (
    git stash show -p
    pause
)
if "!SH!"=="0" goto MAIN_MENU
goto FLOW_STASH

REM ======================== T TAG ========================
:FLOW_TAG
cls
echo.
echo -------- Tag tools --------
echo.
echo Recent tags:
git --no-pager tag --sort=-creatordate 2>nul
echo.
echo   [1] Create annotated tag
echo   [2] Create lightweight tag
echo   [3] Push tag to platforms
echo   [4] Push ALL tags to platforms
echo   [5] Delete local tag
echo   [6] Delete remote tag
echo   [7] List tags
echo   [0] Back
echo.
set /p TG=Choice: 
if "!TG!"=="1" goto TAG_CREATE_ANN
if "!TG!"=="2" goto TAG_CREATE_LIGHT
if "!TG!"=="3" goto TAG_PUSH_ONE
if "!TG!"=="4" goto TAG_PUSH_ALL
if "!TG!"=="5" goto TAG_DEL_LOCAL
if "!TG!"=="6" goto TAG_DEL_REMOTE
if "!TG!"=="7" (
    git --no-pager tag -n -l --sort=-creatordate
    pause
)
if "!TG!"=="0" goto MAIN_MENU
goto FLOW_TAG

:TAG_CREATE_ANN
set /p TNAME=Tag name e.g. v1.0.0: 
if "!TNAME!"=="" goto FLOW_TAG
call :GET_TIMESTAMP
set /p TMSG=Tag message [Enter=timestamp]: 
if "!TMSG!"=="" set "TMSG=!MSG_DEFAULT!"
git tag -a "!TNAME!" -m "!TMSG!"
if errorlevel 1 (
    echo Tag failed.
) else (
    echo Created annotated tag !TNAME!
)
pause
goto FLOW_TAG

:TAG_CREATE_LIGHT
set /p TNAME=Tag name: 
if "!TNAME!"=="" goto FLOW_TAG
git tag "!TNAME!"
if errorlevel 1 (
    echo Tag failed.
) else (
    echo Created tag !TNAME!
)
pause
goto FLOW_TAG

:TAG_PUSH_ONE
set /p TNAME=Tag name to push: 
if "!TNAME!"=="" goto FLOW_TAG
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto FLOW_TAG
if defined SEL_GITHUB call :TAG_PUSH_REMOTE GitHub !REMOTE_GITHUB! "!TNAME!"
if defined SEL_GITEE call :TAG_PUSH_REMOTE Gitee !REMOTE_GITEE! "!TNAME!"
if defined SEL_GITCODE call :TAG_PUSH_REMOTE GitCode !REMOTE_GITCODE! "!TNAME!"
pause
goto FLOW_TAG

:TAG_PUSH_ALL
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto FLOW_TAG
if defined SEL_GITHUB (
    echo --- Push all tags to GitHub ---
    git push !REMOTE_GITHUB! --tags
)
if defined SEL_GITEE (
    echo --- Push all tags to Gitee ---
    git push !REMOTE_GITEE! --tags
)
if defined SEL_GITCODE (
    echo --- Push all tags to GitCode ---
    git push !REMOTE_GITCODE! --tags
)
pause
goto FLOW_TAG

:TAG_DEL_LOCAL
set /p TNAME=Local tag to delete: 
if "!TNAME!"=="" goto FLOW_TAG
git tag -d "!TNAME!"
pause
goto FLOW_TAG

:TAG_DEL_REMOTE
set /p TNAME=Remote tag to delete: 
if "!TNAME!"=="" goto FLOW_TAG
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto FLOW_TAG
echo Will delete remote tag: !TNAME!
call :CONFIRM_YES
if errorlevel 1 goto FLOW_TAG
if defined SEL_GITHUB git push !REMOTE_GITHUB! :refs/tags/!TNAME!
if defined SEL_GITEE git push !REMOTE_GITEE! :refs/tags/!TNAME!
if defined SEL_GITCODE git push !REMOTE_GITCODE! :refs/tags/!TNAME!
pause
goto FLOW_TAG

:TAG_PUSH_REMOTE
set "P_NAME=%~1"
set "P_REMOTE=%~2"
set "P_TAG=%~3"
echo --- Push tag !P_TAG! to !P_NAME! ---
git push !P_REMOTE! "!P_TAG!"
exit /b 0

REM ======================== Z ZIP BACKUP ========================
:FLOW_ZIP
echo.
echo -------- Zip backup no .git --------
for /f "usebackq delims=" %%t in (`powershell -NoProfile -Command "Get-Date -Format 'yyyyMMdd-HHmmss'"`) do set "ZIP_TS=%%t"
for %%i in ("!REPO!") do set "REPO_NAME=%%~nxi"
set "BACKUP_DIR=!REPO!\..\vault-backups"
set "ZIP_PATH=!BACKUP_DIR!\!REPO_NAME!-!ZIP_TS!.zip"
echo Source : !REPO!
echo Output : !ZIP_PATH!
echo.
set /p ZF=Create zip now? [Y/n]: 
if /i "!ZF!"=="n" goto MAIN_MENU
if not exist "!BACKUP_DIR!" mkdir "!BACKUP_DIR!"
echo Creating archive...
powershell -NoProfile -Command ^
  "$src='!REPO!'; $dst='!ZIP_PATH!'; if(Test-Path $dst){Remove-Item $dst -Force}; Add-Type -AssemblyName System.IO.Compression.FileSystem; $zip=[System.IO.Compression.ZipFile]::Open($dst,'Create'); $files=Get-ChildItem -LiteralPath $src -Recurse -File -Force | Where-Object { $_.FullName -notmatch '[\\/]\.git([\\/]|$)' }; foreach($f in $files){ $rel=$f.FullName.Substring($src.Length).TrimStart('\'); [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$f.FullName,$rel,'Optimal') | Out-Null }; $zip.Dispose(); Write-Host ('OK ' + $dst + ' (' + $files.Count + ' files)')"
if errorlevel 1 (
    echo Zip failed.
) else (
    echo.
    echo Backup done.
    set /p ZO=Open backup folder? [Y/n]: 
    if /i not "!ZO!"=="n" explorer "!BACKUP_DIR!"
)
echo.
pause
goto MAIN_MENU

REM ======================== I REPO INFO ========================
:FLOW_INFO
cls
echo.
echo -------- Repo info --------
echo Repo   : !REPO!
echo Branch : !BRANCH!
echo.
echo Latest commit:
git --no-pager log -1 --oneline --decorate
echo.
echo Worktree:
git status -sb
echo.
echo Computing size and file count...
for /f "usebackq tokens=1-3 delims=|" %%a in (`powershell -NoProfile -Command "$root='!REPO!'; $git=Join-Path $root '.git'; $gitSize=0; if(Test-Path -LiteralPath $git){$gitSize=(Get-ChildItem -LiteralPath $git -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum}; if(-not $gitSize){$gitSize=0}; $files=@(Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '[\\/]\.git([\\/]|$)' }); $cnt=$files.Count; $workSize=($files | Measure-Object -Property Length -Sum).Sum; if(-not $workSize){$workSize=0}; function F([long]$b){ if($b -ge 1GB){'{0:N2} GB' -f ($b/1GB)} elseif($b -ge 1MB){'{0:N2} MB' -f ($b/1MB)} elseif($b -ge 1KB){'{0:N2} KB' -f ($b/1KB)} else{'{0} B' -f $b} }; Write-Output (((F ([long]$gitSize))+'|'+$cnt+'|'+(F ([long]$workSize))))"`) do (
    set "GIT_SIZE=%%a"
    set "FILE_COUNT=%%b"
    set "WORK_SIZE=%%c"
)
echo .git size     : !GIT_SIZE!
echo Worktree files: !FILE_COUNT!
echo Worktree size : !WORK_SIZE!
echo.
echo Remote sync ahead behind after fetch:
if defined HAS_GITHUB (
    echo --- GitHub ---
    git fetch !REMOTE_GITHUB! >nul 2>&1
    for /f "tokens=1,2" %%x in ('git rev-list --left-right --count !BRANCH!...!REMOTE_GITHUB!/!BRANCH! 2^>nul') do (
        echo ahead=%%x  behind=%%y
    )
)
if defined HAS_GITEE (
    echo --- Gitee ---
    git fetch !REMOTE_GITEE! >nul 2>&1
    for /f "tokens=1,2" %%x in ('git rev-list --left-right --count !BRANCH!...!REMOTE_GITEE!/!BRANCH! 2^>nul') do (
        echo ahead=%%x  behind=%%y
    )
)
if defined HAS_GITCODE (
    echo --- GitCode ---
    git fetch !REMOTE_GITCODE! >nul 2>&1
    for /f "tokens=1,2" %%x in ('git rev-list --left-right --count !BRANCH!...!REMOTE_GITCODE!/!BRANCH! 2^>nul') do (
        echo ahead=%%x  behind=%%y
    )
)
echo.
set "LAST_RESULT=repo info viewed"
pause
goto MAIN_MENU

REM ======================== U USER CONFIG ========================
:FLOW_USER
cls
echo.
echo -------- Git user config --------
call :SHOW_USER_CONFIG
echo.
echo   [1] Set LOCAL user.name / user.email
echo   [2] Set GLOBAL user.name / user.email
echo   [3] Show user-related config with origin
echo   [0] Back
echo.
set /p UC=Choice: 
if "!UC!"=="1" call :SET_USER local
if "!UC!"=="2" call :SET_USER global
if "!UC!"=="3" (
    echo.
    git config --list --show-origin 2>nul | findstr /i "user.name user.email"
    echo.
    pause
)
if "!UC!"=="0" goto MAIN_MENU
goto FLOW_USER

:SHOW_USER_CONFIG
set "UN_LOCAL="
set "UE_LOCAL="
set "UN_GLOBAL="
set "UE_GLOBAL="
set "UN_EFF="
set "UN_SRC=none"
set "UE_EFF="
set "UE_SRC=none"
for /f "delims=" %%i in ('git config --local --get user.name 2^>nul') do set "UN_LOCAL=%%i"
for /f "delims=" %%i in ('git config --local --get user.email 2^>nul') do set "UE_LOCAL=%%i"
for /f "delims=" %%i in ('git config --global --get user.name 2^>nul') do set "UN_GLOBAL=%%i"
for /f "delims=" %%i in ('git config --global --get user.email 2^>nul') do set "UE_GLOBAL=%%i"
if defined UN_LOCAL (
    set "UN_EFF=!UN_LOCAL!"
    set "UN_SRC=local"
)
if not defined UN_LOCAL if defined UN_GLOBAL (
    set "UN_EFF=!UN_GLOBAL!"
    set "UN_SRC=global"
)
if defined UE_LOCAL (
    set "UE_EFF=!UE_LOCAL!"
    set "UE_SRC=local"
)
if not defined UE_LOCAL if defined UE_GLOBAL (
    set "UE_EFF=!UE_GLOBAL!"
    set "UE_SRC=global"
)
echo Effective name : !UN_EFF!  [!UN_SRC!]
echo Effective email: !UE_EFF!  [!UE_SRC!]
echo Local  name/email : !UN_LOCAL! / !UE_LOCAL!
echo Global name/email : !UN_GLOBAL! / !UE_GLOBAL!
exit /b 0

:SET_USER
set "SCOPE=%~1"
echo.
echo Set !SCOPE! user config
echo Current effective name : !UN_EFF!
echo Current effective email: !UE_EFF!
set /p NEW_NAME=New user.name [Enter keeps current]: 
set /p NEW_MAIL=New user.email [Enter keeps current]: 
if "!NEW_NAME!"=="" set "NEW_NAME=!UN_EFF!"
if "!NEW_MAIL!"=="" set "NEW_MAIL=!UE_EFF!"
if "!NEW_NAME!"=="" if "!NEW_MAIL!"=="" (
    echo Nothing to set.
    pause
    exit /b 0
)
if not "!NEW_NAME!"=="" if /i "!SCOPE!"=="local" git config --local user.name "!NEW_NAME!"
if not "!NEW_NAME!"=="" if /i not "!SCOPE!"=="local" git config --global user.name "!NEW_NAME!"
if not "!NEW_MAIL!"=="" if /i "!SCOPE!"=="local" git config --local user.email "!NEW_MAIL!"
if not "!NEW_MAIL!"=="" if /i not "!SCOPE!"=="local" git config --global user.email "!NEW_MAIL!"
echo Updated !SCOPE! user config.
set "LAST_RESULT=user config !SCOPE! updated"
pause
exit /b 0

REM ======================== P PROTOCOL ========================
:FLOW_PROTOCOL
cls
call :REFRESH
echo.
echo -------- Protocol switch SSH/HTTPS --------
echo.
if defined HAS_GITHUB echo   GitHub  !CUR_GITHUB!
if defined HAS_GITEE echo   Gitee   !CUR_GITEE!
if defined HAS_GITCODE echo   GitCode !CUR_GITCODE!
if defined HAS_ORIGIN echo   origin  !CUR_ORIGIN!
echo.
echo   [1] HTTPS -^> SSH
echo   [2] SSH -^> HTTPS
echo   [3] Show current URLs
echo   [0] Back
echo.
set /p PR=Choice: 
if "!PR!"=="1" goto PROTO_TO_SSH
if "!PR!"=="2" goto PROTO_TO_HTTPS
if "!PR!"=="3" (
    echo.
    git remote -v
    echo.
    pause
    goto FLOW_PROTOCOL
)
if "!PR!"=="0" goto MAIN_MENU
goto FLOW_PROTOCOL

:PROTO_TO_SSH
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto FLOW_PROTOCOL
set "PROTO_OK=0"
set "PROTO_FAIL=0"
if defined SEL_GITHUB call :CONVERT_REMOTE_PROTO !REMOTE_GITHUB! ssh
if defined SEL_GITEE call :CONVERT_REMOTE_PROTO !REMOTE_GITEE! ssh
if defined SEL_GITCODE call :CONVERT_REMOTE_PROTO !REMOTE_GITCODE! ssh
echo.
echo Convert result: !PROTO_OK! ok, !PROTO_FAIL! failed
set "LAST_RESULT=protocol HTTPS-^>SSH !PROTO_OK! ok, !PROTO_FAIL! failed"
call :REFRESH
pause
goto FLOW_PROTOCOL

:PROTO_TO_HTTPS
call :SELECT_PLATFORMS
if "!SEL_ANY!"=="" goto FLOW_PROTOCOL
set "PROTO_OK=0"
set "PROTO_FAIL=0"
if defined SEL_GITHUB call :CONVERT_REMOTE_PROTO !REMOTE_GITHUB! https
if defined SEL_GITEE call :CONVERT_REMOTE_PROTO !REMOTE_GITEE! https
if defined SEL_GITCODE call :CONVERT_REMOTE_PROTO !REMOTE_GITCODE! https
echo.
echo Convert result: !PROTO_OK! ok, !PROTO_FAIL! failed
set "LAST_RESULT=protocol SSH-^>HTTPS !PROTO_OK! ok, !PROTO_FAIL! failed"
call :REFRESH
pause
goto FLOW_PROTOCOL

:CONVERT_REMOTE_PROTO
set "CR_REMOTE=%~1"
set "CR_TARGET=%~2"
for /f "delims=" %%u in ('git remote get-url !CR_REMOTE! 2^>nul') do set "CR_URL=%%u"
if "!CR_URL!"=="" (
    echo [FAIL] !CR_REMOTE! has no URL.
    set /a PROTO_FAIL+=1
    exit /b 0
)
set "CR_NEW="
for /f "usebackq delims=" %%n in (`powershell -NoProfile -Command "$u='!CR_URL!'; $t='!CR_TARGET!'; $n=$null; if($t -eq 'ssh'){ if($u -match '^https?://([^/]+)/(.+?)(?:\.git)?/?$'){ $n=('git@{0}:{1}.git' -f $Matches[1], $Matches[2].TrimEnd('/')) } elseif($u -match '^git@'){ $n=$u } } else { if($u -match '^git@([^:]+):(.+?)(?:\.git)?$'){ $n=('https://{0}/{1}.git' -f $Matches[1], $Matches[2]) } elseif($u -match '^https?://'){ $n=$u } }; if($n){$n}"`) do set "CR_NEW=%%n"
if "!CR_NEW!"=="" (
    echo [FAIL] !CR_REMOTE! cannot parse: !CR_URL!
    set /a PROTO_FAIL+=1
    exit /b 0
)
if /i "!CR_NEW!"=="!CR_URL!" (
    echo [OK] !CR_REMOTE! already !CR_TARGET!: !CR_URL!
    set /a PROTO_OK+=1
    exit /b 0
)
echo !CR_REMOTE!: !CR_URL!
echo      -^> !CR_NEW!
git remote set-url !CR_REMOTE! "!CR_NEW!"
if errorlevel 1 (
    echo [FAIL] set-url failed for !CR_REMOTE!
    set /a PROTO_FAIL+=1
) else (
    echo [OK] !CR_REMOTE! updated.
    set /a PROTO_OK+=1
)
exit /b 0

REM ======================== A OPEN ========================
:FLOW_OPEN
echo.
echo Open remotes in browser:
echo   [1] GitHub
echo   [2] Gitee
echo   [3] GitCode
echo   [A] All configured
echo   [0] Back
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

REM ======================== H HELP ========================
:FLOW_HELP
cls
echo.
echo -------- Credential help --------
echo.
echo GitHub / Gitee / GitCode HTTPS push needs TOKEN, not login password.
echo.
echo GitHub token:
echo   https://github.com/settings/tokens
echo.
echo Gitee token:
echo   https://gitee.com/profile/personal_access_tokens
echo.
echo GitCode token:
echo   https://gitcode.com  -^> Settings -^> Access Token
echo.
echo Popup fields:
echo   Username = your account name
echo   Password = personal access token
echo.
echo Clear bad saved password:
echo   Control Panel -^> Credential Manager -^> Windows Credentials
echo   Remove entries for github.com / gitee.com / gitcode.com
echo.
echo   [1] Open Credential Manager
echo   [2] List saved git credentials
echo   [0] Back
echo.
set /p HP=Choice: 
if "!HP!"=="1" start control /name Microsoft.CredentialManager
if "!HP!"=="2" (
    echo.
    cmdkey /list | findstr /i "git: github gitee gitcode"
    echo.
    pause
)
if "!HP!"=="0" goto MAIN_MENU
goto FLOW_HELP

:FATAL
echo.
pause
exit /b 1

:EXIT_OK
echo.
echo Bye.
endlocal
exit /b 0
