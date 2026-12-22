@echo off
chcp 65001 >nul
setlocal
cd /d "%~dp0"

net session >nul 2>&1
if not "%errorlevel%"=="0" (
  echo 正在请求管理员权限，请在弹出的窗口中点击“是”...
  powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
  exit /b
)

echo.
echo === 10RemoteHub Win7 32 位卸载助手 ===
echo.
echo [1/2] 把所有已接管的 USB 接收器 / 蓝牙棒恢复为 Windows 自带驱动...
"%~dp010RemoteHubDriverService.exe" --uninstall-restore --all-managed --best-effort
if errorlevel 1 (
  echo      部分设备未能自动恢复，请插上接收器后运行本脚本重试，或在设备管理器中卸载对应设备后重新插拔。
)
echo [2/2] 删除防火墙规则...
netsh advfirewall firewall delete rule name="10RemoteHub" >nul 2>&1
echo.
echo 完成。VB-CABLE 虚拟麦克风不会被自动卸载（如需卸载请到 www.vb-cable.com 下载安装包后点 Remove Driver）。
echo 现在可以安全删除本文件夹。
echo.
pause
