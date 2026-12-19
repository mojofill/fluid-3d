
@echo off
setlocal

echo.
echo ========================================
echo Configuring CMake...
echo ========================================

cmake -S . -B build ^
    -G "MinGW Makefiles" ^
    -DCMAKE_CXX_COMPILER=C:/msys64/ucrt64/bin/g++.exe ^
    -DCMAKE_MAKE_PROGRAM=C:/msys64/ucrt64/bin/mingw32-make.exe ^
    -DCMAKE_BUILD_TYPE=Release ^
    -Dglfw3_DIR=C:/glfw-mingw/lib/cmake/glfw3

if errorlevel 1 goto :error
echo BUILD SUCCESS
goto :end

:error
echo.
echo BUILD FAILED!
exit /b 1

:end
endlocal
