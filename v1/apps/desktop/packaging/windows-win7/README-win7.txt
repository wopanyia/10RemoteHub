10RemoteHub 1.0.0 Windows 7 32 位便携版
==========================================

这是基于官方 1.0.0 源码（Rust + Tauri v2）自行编译的 Windows 7 SP1 32 位（x86）版本。
不是官方安装包，官方只提供 Windows 10/11 64 位版本。

【一、运行前提】
1. 系统：Windows 7 SP1 32 位（需要已安装系统更新；32 位 Win10 也能运行）。
2. WebView2 运行时 109（必须）：
   微软给 Win7 的 WebView2 最后版本是 109.0.1518.x（之后的新版在 Win7 装不上）。
   如果电脑没装过，请先安装 WebView2 109 x86 运行时，否则双击 10RemoteHub.exe 没有界面。
   - 下载：Microsoft Update Catalog 搜索 “WebView2 Runtime 109 x86”（约 132 MB 的独立安装包），
     或使用网盘中保存的 MicrosoftEdgeWebView2RuntimeInstallerX86.exe（109.0.1518.78）。
   - 装好后无需重启。
3. 若要装虚拟麦克风（遥控器麦克风语音输入）：Win7 需先安装 SHA-2 代码签名补丁
   KB4474419 与 KB4490628，否则 VB-CABLE 驱动会因签名不受信任而安装失败。
4. VC++ 运行库（多数已联网更新过的 Win7 自带）：
   本程序依赖 vcruntime140.dll 和 Universal CRT（api-ms-win-crt-*.dll）。
   若双击 10RemoteHub.exe 弹出“计算机中丢失 vcruntime140.dll / api-ms-win-crt-runtime-l1-1-0.dll”，
   请安装 “Microsoft Visual C++ 2015-2022 Redistributable (x86)”（vc_redist.x86.exe，
   微软官网可下），或安装 Windows 更新 KB2999226（Universal C Runtime）。

【二、安装步骤】
1. 先把整个文件夹放到固定位置，例如 D:\10RemoteHub（不要在压缩包里直接运行）。
2. 右键 install.bat →「以管理员身份运行」，按提示确认。
   它会做三件事：添加防火墙规则（手机扫码遥控用）、接管 2.4G 接收器驱动、安装 VB-CABLE 虚拟麦克风。
   不需要遥控器麦克风的可跳过第 3 步的失败提示，不影响其它功能。
3. 双击 10RemoteHub.exe 启动（关掉窗口后程序留在右下角托盘）。
4. 官方使用说明见文件夹内其它文档/项目 README。

【三、卸载】
1. 退出 10RemoteHub（右下角托盘图标 →「退出」）。
2. 右键 uninstall.bat →「以管理员身份运行」，它会把接管的接收器驱动恢复成系统自带驱动并删除防火墙规则。
3. 删除本文件夹。VB-CABLE 不会被自动卸载（不需要时到 www.vb-cable.com 下载安装包点 Remove Driver）。

【四、本移植版的已知限制（与官方 64 位 10/11 版的差异）】
- 系统自带蓝牙遥控器（第 3 类）的“遥控器麦克风语音”（ATV Voice）与“补键组件”不可用：
  它们依赖 WinRT（Win8 起才有）和 Win10 的蓝牙 ETW 事件，Win7 系统没有这些能力。
  第 3 类遥控器的普通按键仍由系统 HID 直接送进来（系统能识别的键照常可用）。
- 2.4G 接收器遥控器（第 1 类，如 0416:0602）、标准蓝牙遥控器（第 2 类）、
  外接 USB 蓝牙棒直连（第 4 类）、手机扫码遥控、电脑麦克风语音输入均按原逻辑工作。
- 在线更新不可用：官方发布源没有 32 位 Win7 安装包；更新时会提示“未找到适配本机平台的安装包”，属正常现象，
  需要新版本时请重新下载本便携包覆盖（先退出程序，再覆盖文件）。
- 未做代码签名，杀毒软件可能提示；本包不修改系统设置（除 install.bat 明确执行的三项）。

【五、目录说明】
10RemoteHub.exe              主程序
10RemoteHubDriverService.exe 驱动接管 / 恢复 / VB-CABLE 安装助手（install.bat、uninstall.bat 调用）
10remotehub-cli.exe          命令行工具（读写配置，支持 --json、--dry-run）
resources\                   离线九键拼音词典、许可与声明文件
vbcable\                     官方 VB-CABLE 驱动包（VB-Audio 捐赠软件，www.vb-cable.com）
install.bat / uninstall.bat 安装 / 卸载助手
