@echo off
setlocal
cd /d "%~dp0"
if exist "..\..\.tools\iv\ucrt64\bin\iverilog.exe" set "PATH=%CD%\..\..\.tools\iv\ucrt64\bin;%PATH%"
where iverilog >nul 2>&1
if errorlevel 1 (
  echo Install Icarus Verilog 13 from MSYS2 UCRT64 or use sh check.sh under Linux.
  exit /b 2
)
set "UV_CACHE_DIR=%CD%\build\uv-cache"
call uv run --no-project --python 3.12 verify.py --msys-ivl
exit /b %errorlevel%
