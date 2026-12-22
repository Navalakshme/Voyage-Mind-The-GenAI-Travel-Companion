@echo off
echo ========================================================
echo          VoyageMind - Deploy to Vercel
echo ========================================================
echo.
echo [1/2] Building Flutter Web bundle...
call flutter build web --release
if %errorlevel% neq 0 (
    echo [ERROR] Flutter web build failed.
    pause
    exit /b %errorlevel%
)

echo.
echo [2/2] Deploying build/web to Vercel...
call npx -y vercel deploy --prod build/web

echo.
echo Deployment finished!
pause
