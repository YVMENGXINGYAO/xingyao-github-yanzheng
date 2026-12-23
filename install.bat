@echo off
echo ========================================
echo GitHub 2FA Manager - 安装脚本
echo ========================================
echo.

REM 检查 Flutter 是否安装
where flutter >nul 2>nul
if %ERRORLEVEL% NEQ 0 (
    echo [错误] Flutter 未安装或未添加到 PATH
    echo 请先安装 Flutter SDK: https://docs.flutter.dev/get-started/install/windows
    echo.
    echo 安装后请重启命令行窗口并重新运行此脚本
    pause
    exit /b 1
)

echo [1/3] 检查 Flutter 版本...
flutter --version
if %ERRORLEVEL% NEQ 0 (
    echo [错误] Flutter 版本检查失败
    pause
    exit /b 1
)
echo.

echo [2/3] 安装依赖...
flutter pub get
if %ERRORLEVEL% NEQ 0 (
    echo [错误] 依赖安装失败
    pause
    exit /b 1
)
echo.

echo [3/3] 安装完成！
echo.
echo 可用命令：
echo   flutter run          - 运行到设备
echo   flutter build apk     - 构建 APK
echo   flutter build appbundle - 构建 App Bundle
echo.
echo 查看 SETUP_GUIDE.md 了解详细使用说明
echo.

pause
