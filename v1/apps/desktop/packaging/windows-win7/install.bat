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
echo === 10RemoteHub Win7 32 位安装助手 ===
echo.

echo [1/3] 添加 Windows 防火墙入站规则（手机扫码遥控用，未开启时不监听端口）...
netsh advfirewall firewall delete rule name="10RemoteHub" >nul 2>&1
netsh advfirewall firewall add rule name="10RemoteHub" dir=in action=allow program="%~dp010RemoteHub.exe" protocol=TCP profile=any enable=yes >nul
if errorlevel 1 (
  echo      防火墙规则未加上，首次开启微信扫码遥控时请在系统弹窗中点“允许”。
) else (
  echo      防火墙规则已添加。
)

echo [2/3] 接管 2.4G 接收器驱动（0416:0602，使用微软自带 winusb.inf）...
"%~dp010RemoteHubDriverService.exe" --install-takeover --vid 0416 --pid 0602 --best-effort
if errorlevel 1 (
  echo      接收器组件未完成，请插上接收器后重试，或打开程序在“通用设置”中重试。
) else (
  echo      接收器组件已就绪。
)

echo [3/3] 安装虚拟麦克风 VB-CABLE（用于遥控器麦克风语音输入）...
"%~dp010RemoteHubDriverService.exe" --install-vbcable --best-effort
if errorlevel 1 (
  echo      虚拟麦克风未完成，可稍后在程序“通用设置”中重试，或运行 vbcable 文件夹内的安装程序手动安装。
) else (
  echo      虚拟麦克风已就绪（或已安装过）。
)

echo.
echo 安装助手执行完毕。
echo 接下来请双击 10RemoteHub.exe 启动程序；更详细的说明见 README-win7.txt。
echo.
pause
