@echo off
setlocal
cd /d "%~dp0"
if "%~1"=="build" goto check
if "%~1"=="program" goto check
goto usage
:check
if "%~2"=="smoke" goto start
if "%~2"=="result" goto start
if "%~2"=="interactive" goto start
:usage
echo Usage: board.cmd build^|program smoke^|result^|interactive
exit /b 2
:start
where vivado >nul 2>&1
if errorlevel 1 (
  echo Vivado missing. Open Vivado Command Prompt or run settings64.bat.
  exit /b 3
)
if "%~1"=="build" if not "%~2"=="smoke" (
  call uv run --no-project --python 3.12 prepare.py
  if errorlevel 1 exit /b 4
)
if not exist build\%~2 mkdir build\%~2
call vivado -mode batch -log build\%~2\%~1.log -journal build\%~2\%~1.jou -source %~1.tcl -tclargs %~2
exit /b %errorlevel%
