@echo off
rem ============================================================
rem  Douyin Live Hub - one click launcher
rem
rem  start.bat            ensure MySQL is up, start app, open browser
rem  start.bat --check    environment check only, nothing is started
rem
rem  ASCII-only on purpose: cmd.exe parses .bat files with the
rem  active code page, so non-ASCII bytes can corrupt parsing.
rem ============================================================
setlocal
pushd "%~dp0"

set "CHECK_ONLY=0"
if /I "%~1"=="--check" set "CHECK_ONLY=1"

set "MYSQL_SVC=MySQL80"
set "APP_PORT=7654"

echo.
echo ============================================================
echo   Douyin Live Hub - Launcher
echo ============================================================
echo.

rem ---------- 1/4 MySQL ----------
echo [1/4] Checking MySQL (port 3306) ...
netstat -ano | findstr /C:":3306 " | findstr /I "LISTENING" >nul
if not errorlevel 1 goto :mysql_ready

echo       Port 3306 is not listening, starting service %MYSQL_SVC% ...
net start %MYSQL_SVC% >nul 2>&1
if errorlevel 1 (
    echo.
    echo [ERROR] Could not start %MYSQL_SVC%.
    echo         Possible causes:
    echo           - starting a Windows service needs administrator rights
    echo           - the service name differs, check services.msc
    echo         Close this window, right-click start.bat and choose
    echo         "Run as administrator", then run it again.
    echo.
    goto :fail
)

:wait_mysql
echo       Waiting for port 3306 ...
for /l %%i in (1,1,30) do (
    netstat -ano | findstr /C:":3306 " | findstr /I "LISTENING" >nul
    if not errorlevel 1 goto :mysql_ready
    timeout /t 1 /nobreak >nul
)
echo [ERROR] MySQL did not open port 3306 within 30 seconds.
echo         Check the MySQL error log in the data directory.
goto :fail

:mysql_ready
echo       MySQL is up, port 3306 is listening.

rem ---------- 2/4 virtual environment ----------
if exist ".venv\Scripts\python.exe" goto :venv_ok
echo [2/4] No virtual environment yet, installing dependencies ...
where uv >nul 2>nul
if errorlevel 1 (
    echo [ERROR] uv not found in PATH.
    echo         Install uv from https://docs.astral.sh/uv/ and run again.
    goto :fail
)
uv sync
if errorlevel 1 (
    echo [ERROR] uv sync failed.
    goto :fail
)
goto :port_check

:venv_ok
echo [2/4] Virtual environment ready.

rem ---------- 3/4 port check ----------
:port_check
netstat -ano | findstr /C:":%APP_PORT% " | findstr /I "LISTENING" >nul
if errorlevel 1 goto :port_free

echo [3/4] Port %APP_PORT% is already in use, the app looks running.
if "%CHECK_ONLY%"=="1" (
    echo [4/4] Check complete. URL: http://127.0.0.1:%APP_PORT%/
    goto :done
)
echo       Opening browser ...
start "" "http://127.0.0.1:%APP_PORT%/"
goto :done

:port_free
echo [3/4] Port %APP_PORT% is free.
if "%CHECK_ONLY%"=="1" (
    echo [4/4] Check complete. Run again without --check to start the app.
    goto :done
)

rem ---------- 4/4 start ----------
echo [4/4] Starting app, the browser will open automatically ...
echo       URL  : http://127.0.0.1:%APP_PORT%/
echo       Stop : Ctrl+C in this window
echo.
if exist "scripts\open_when_ready.ps1" (
    start "" /min powershell -NoProfile -ExecutionPolicy Bypass -File "scripts\open_when_ready.ps1" -Port %APP_PORT%
)
".venv\Scripts\python.exe" app.py
goto :done

:fail
echo.
echo Launch aborted. Fix the issue above and run again.
popd
endlocal
pause
exit /b 1

:done
popd
endlocal
exit /b 0
