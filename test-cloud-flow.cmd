@echo off
set /p API_URL=API Gateway URL: 
set /p API_KEY=API Key: 
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0test-cloud-flow.ps1" -ApiUrl "%API_URL%" -ApiKey "%API_KEY%"
pause
