@echo off
REM ---------------------------------------------------------------------------
REM  Astra Lumen II - Local Dev Bootstrap (Windows)
REM ---------------------------------------------------------------------------
REM  One-click install + patch + start. Frontend-only by default.
REM  Pass --full to also start the FastAPI backend.
REM ---------------------------------------------------------------------------
setlocal EnableDelayedExpansion

set "FULL=0"
for %%A in (%*) do (
  if /I "%%~A"=="--full" set "FULL=1"
  if /I "%%~A"=="-f"     set "FULL=1"
  if /I "%%~A"=="--help" goto :HELP
  if /I "%%~A"=="-h"     goto :HELP
)

pushd "%~dp0"
set "ROOT_DIR=%CD%"

echo.
echo == Checking prerequisites ==
where node >nul 2>nul || (
  echo [X] Node.js not found. Install Node 20.x or 22.x from https://nodejs.org
  exit /b 1
)
where yarn >nul 2>nul || (
  echo [!] yarn not found - installing globally with npm
  call npm install -g yarn || exit /b 1
)
for /f "tokens=*" %%V in ('node -v') do echo   node %%V
for /f "tokens=*" %%V in ('yarn -v') do echo   yarn %%V

if "%FULL%"=="1" (
  where python >nul 2>nul || (
    echo [X] python not found ^(needed for --full^).
    exit /b 1
  )
)

echo.
echo == Installing frontend dependencies ==
cd /d "%ROOT_DIR%\frontend" || exit /b 1
call yarn install --ignore-engines || exit /b 1

echo.
echo == Applying R3F dev-mode patch ==
call node scripts\patch-r3f.js || exit /b 1

echo.
echo == Ensuring frontend/.env exists ==
if not exist .env (
  > .env echo REACT_APP_BACKEND_URL=http://localhost:8001
  echo   created frontend\.env
) else (
  echo   frontend\.env already present
)

if "%FULL%"=="1" (
  echo.
  echo == Setting up backend virtualenv ==
  cd /d "%ROOT_DIR%\backend" || exit /b 1
  if not exist venv (
    call python -m venv venv || exit /b 1
  )
  call venv\Scripts\activate.bat || exit /b 1
  call python -m pip install --upgrade pip >nul
  call pip install -r requirements.txt || exit /b 1

  if not exist .env (
    > .env echo MONGO_URL=mongodb://localhost:27017
    >> .env echo DB_NAME=astra_portfolio
    >> .env echo CORS_ORIGINS=*
    echo   created backend\.env
  )

  echo.
  echo == Starting backend ^(uvicorn^) on http://localhost:8001 ==
  start "astra-backend" cmd /k uvicorn server:app --host 0.0.0.0 --port 8001 --reload
  timeout /t 3 /nobreak >nul
)

echo.
echo == Starting frontend ^(craco^) on http://localhost:3000 ==
echo   press Ctrl+C in this window to stop the frontend
echo.
cd /d "%ROOT_DIR%\frontend"
call yarn start
exit /b %ERRORLEVEL%

:HELP
echo Usage: run-local.bat [--full]
echo.
echo   ^(no args^)   Frontend-only - fastest, no Python/MongoDB needed.
echo   --full      Also start FastAPI backend ^(needs Python 3.10+ and MongoDB on :27017^).
echo   --help      Show this help.
exit /b 0
