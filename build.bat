@echo off
setlocal

echo Building...

cmake --build build --parallel
if errorlevel 1 (
    echo Build failed!
    exit /b 1
)

echo Running...

build\vk_app.exe

endlocal