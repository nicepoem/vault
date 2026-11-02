@echo off
chcp 936 >nul
cd /d "%~dp0"
setlocal EnableDelayedExpansion

echo.
echo === 仓库状态 ===
git status -sb
echo.

set "HAS_CHANGE="
for /f "delims=" %%i in ('git status --porcelain 2^>nul') do set "HAS_CHANGE=1"

if defined HAS_CHANGE goto HAS_CHANGES
echo 没有可提交的变更。
echo.
set /p ONLY_PUSH=是否仍要 push [y/N]: 
if /i "!ONLY_PUSH!"=="y" goto PUSH
goto END

:HAS_CHANGES
set /p MSG=提交说明: 
if not "!MSG!"=="" goto DO_ADD
echo 提交说明不能为空。
goto END

:DO_ADD
echo.
echo === 1/3 暂存 ===
git add -A
if errorlevel 1 goto ADD_FAIL
echo 暂存完成。
goto DO_COMMIT
:ADD_FAIL
echo 暂存失败。
goto END

:DO_COMMIT
echo.
echo === 2/3 Commit ===
git commit --trailer "Co-authored-by: Cursor <cursoragent@cursor.com>" -m "!MSG!"
if errorlevel 1 goto COMMIT_FAIL
git --no-pager log -1 --oneline
echo Commit 完成。
goto ASK_PUSH
:COMMIT_FAIL
echo Commit 失败。
goto END

:ASK_PUSH
echo.
set /p DO_PUSH=是否 push 到远程 [Y/n]: 
if /i "!DO_PUSH!"=="n" goto SKIP_PUSH
goto PUSH

:SKIP_PUSH
echo 已跳过 push。
goto DONE

:PUSH
echo.
echo === 3/3 Push ===
git push -u origin HEAD
if errorlevel 1 goto PUSH_FAIL
echo Push 完成。
goto DONE
:PUSH_FAIL
echo Push 失败。
goto END

:DONE
echo.
echo 全部完成。

:END
echo.
pause
endlocal
