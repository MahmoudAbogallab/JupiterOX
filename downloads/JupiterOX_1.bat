<# : JupiterOX
@echo off
setlocal enabledelayedexpansion
title JupiterOX - IT Deployment Toolkit
chcp 65001 >nul 2>&1

net session >nul 2>&1
if %errorLevel% NEQ 0 (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

if /i "%~1"=="--agent" (
    powershell -NoProfile -ExecutionPolicy Bypass -Command "$env:RUNNING_DIR='%~dp0'; $env:JX_AGENT='1'; $env:JX_SHARE='%~2'; $env:JX_SELF='%~f0'; iex ((Get-Content -LiteralPath '%~f0' -Encoding UTF8) -join [Environment]::NewLine)"
    exit /b !errorlevel!
)

color 0B
set PSV=0
for /f "delims=" %%v in ('powershell -NoProfile -Command "$PSVersionTable.PSVersion.Major" 2^>nul') do set PSV=%%v
if %PSV% LSS 3 (
    color 0C
    echo.
    echo     [!] PowerShell 3.0 or newer is required. Detected: %PSV%
    echo     [!] Windows 7: install .NET Framework 4.5.2 or newer, then WMF 5.1 ^(KB3191566^).
    echo.
    pause
    exit /b 1
)
set "CURRENT_DIR=%~dp0"
cls
echo.
echo     =================================================================
echo       JupiterOX  -  Deploy ^| Backup ^| Diagnose ^| Network ^| License
echo     =================================================================
echo       [+] HOST          : %computername%
echo       [+] DEVELOPED BY  : mahmoud abougallab
echo     =================================================================
echo.

powershell -NoProfile -STA -ExecutionPolicy Bypass -Command "$env:RUNNING_DIR='%CURRENT_DIR%'; $env:JX_SELF='%~f0'; iex ((Get-Content -LiteralPath '%~f0' -Encoding UTF8) -join [Environment]::NewLine)"

echo.
echo     [OK] JupiterOX SESSION COMPLETE.
pause
exit /b
#>

# =========================================================
# JupiterOX - POWERSHELL ENGINE
# =========================================================
$ErrorActionPreference = "SilentlyContinue"
$ProgressPreference   = "SilentlyContinue"

$computerName = $env:COMPUTERNAME
$basePath     = $env:RUNNING_DIR
if (!$basePath) { $basePath = ".\" }
$outDir = [IO.Path]::GetFullPath((Join-Path $basePath "JupiterOX - $computerName"))
if (!(Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
$osBuild = [int](Get-CimInstance Win32_OperatingSystem).BuildNumber
$legacyJs = 'false'; if ($osBuild -lt 16299) { $legacyJs = 'true' }   # winget needs Windows 10 1709+
function Open-Browser([string]$url) {
    if ($osBuild -lt 10240) {   # old Windows: default browser may be IE, which cannot render the UI
        $c = @("$env:ProgramFiles\Google\Chrome\Application\chrome.exe","${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe",
               "$env:ProgramFiles\Mozilla Firefox\firefox.exe","${env:ProgramFiles(x86)}\Mozilla Firefox\firefox.exe",
               "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe","${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe")
        foreach ($b in $c) { if (Test-Path -LiteralPath $b) { Start-Process $b -ArgumentList $url; return } }
        Write-Host "  [!] Install Chrome 109 / Firefox ESR, then open: $url" -ForegroundColor Yellow
    }
    Start-Process $url
}
$token = [guid]::NewGuid().ToString('N')   # session token (blocks cross-site requests to the local API)

# =========================================================
# APP CATALOG  (Id = winget id | Dom = domain used for icon)
# =========================================================
function A($Id,$N,$Ar,$C,$D,$Dom,$B='') { @{ Id=$Id; N=$N; Ar=$Ar; C=$C; D=$D; Dom=$Dom; B=$B } }

$catalog = @(
 # ---- Browsers
 A 'Google.Chrome' 'Google Chrome' 'جوجل كروم' Browsers 'Fast, secure web browser by Google.' google.com Essential
 A 'Mozilla.Firefox' 'Mozilla Firefox' 'فايرفوكس' Browsers 'Privacy-focused open-source browser.' mozilla.org Essential
 A 'Microsoft.Edge' 'Microsoft Edge' 'مايكروسوفت إيدج' Browsers 'Chromium browser built into Windows.' microsoft.com
 A 'Brave.Brave' 'Brave' 'بريف' Browsers 'Privacy-first browser with ad blocker.' brave.com
 A 'Opera.Opera' 'Opera' 'أوبرا' Browsers 'Browser with built-in free VPN.' opera.com
 A 'Vivaldi.Vivaldi' 'Vivaldi' 'فيفالدي' Browsers 'Highly customizable power-user browser.' vivaldi.com
 A 'TorProject.TorBrowser' 'Tor Browser' 'متصفح تور' Browsers 'Anonymous browsing via Tor network.' torproject.org
 # ---- Communication
 A 'Microsoft.Teams' 'Microsoft Teams' 'مايكروسوفت تيمز' Communication 'Chat, meetings and collaboration hub.' teams.microsoft.com Essential
 A 'Zoom.Zoom' 'Zoom' 'زووم' Communication 'Video conferencing and webinars.' zoom.us
 A '9NKSQGP7F2NH' 'WhatsApp' 'واتساب' Communication 'Messaging and voice/video calls.' whatsapp.com
 A 'Discord.Discord' 'Discord' 'ديسكورد' Communication 'Voice, video and text chat.' discord.com
 A 'SlackTechnologies.Slack' 'Slack' 'سلاك' Communication 'Team messaging and file sharing.' slack.com
 A 'Telegram.TelegramDesktop' 'Telegram' 'تليجرام' Communication 'Fast and secure cloud messaging.' telegram.org
 A 'OpenWhisperSystems.Signal' 'Signal' 'سيجنال' Communication 'End-to-end encrypted messenger.' signal.org
 A 'Rakuten.Viber' 'Viber' 'فايبر' Communication 'Free calls and messages.' viber.com
 A 'Cisco.Webex' 'Webex' 'ويبكس' Communication 'Cisco meetings and calling.' webex.com
 A 'Mozilla.Thunderbird' 'Thunderbird' 'ثندربيرد' Communication 'Free open-source email client.' thunderbird.net
 # ---- Remote
 A 'AnyDesk.AnyDesk' 'AnyDesk' 'أني ديسك' Remote 'Fast remote desktop control.' anydesk.com Essential
 A 'TeamViewer.TeamViewer' 'TeamViewer' 'تيم فيور' Remote 'Remote support and online meetings.' teamviewer.com
 A 'TeamViewer.TeamViewer.Host' 'TeamViewer Host' 'تيم فيور هوست' Remote 'Unattended access host.' teamviewer.com
 A 'Parsec.Parsec' 'Parsec' 'بارسيك' Remote 'Low-latency remote desktop.' parsec.app
 A 'Microsoft.RemoteDesktopClient' 'Remote Desktop Client' 'عميل سطح المكتب البعيد' Remote 'Official Microsoft RDP client.' microsoft.com
 A 'RealVNC.VNCViewer' 'VNC Viewer' 'في إن سي' Remote 'RealVNC remote viewer.' realvnc.com
 # ---- Media
 A 'VideoLAN.VLC' 'VLC Media Player' 'في إل سي' Media 'Plays virtually every format.' videolan.org Essential
 A 'clsid2.mpc-hc' 'MPC-HC' 'إم بي سي' Media 'Lightweight classic media player.' mpc-hc.org
 A 'Daum.PotPlayer' 'PotPlayer' 'بوت بلاير' Media 'Feature-rich video player.' potplayer.daum.net
 A 'Spotify.Spotify' 'Spotify' 'سبوتيفاي' Media 'Music and podcast streaming.' spotify.com
 A 'Apple.iTunes' 'iTunes' 'آي تيونز' Media 'Apple music, devices and sync.' apple.com
 A 'XBMCFoundation.Kodi' 'Kodi' 'كودي' Media 'Home theatre media center.' kodi.tv
 A 'OBSProject.OBSStudio' 'OBS Studio' 'أو بي إس' Media 'Screen recording and streaming.' obsproject.com
 A 'Audacity.Audacity' 'Audacity' 'أوداسيتي' Media 'Free audio editor.' audacityteam.org
 A 'HandBrake.HandBrake' 'HandBrake' 'هاند بريك' Media 'Video transcoder.' handbrake.fr
 A 'Gyan.FFmpeg' 'FFmpeg' '' Media 'Command-line media toolkit.' ffmpeg.org
 A 'KDE.Kdenlive' 'Kdenlive' '' Media 'Free video editor.' kdenlive.org
 A 'PeterPawlowski.foobar2000' 'foobar2000' '' Media 'Advanced audio player.' foobar2000.org
 # ---- Productivity
 A 'Microsoft.Office' 'Microsoft Office' 'مايكروسوفت أوفيس' Productivity 'Word, Excel, PowerPoint and more.' microsoft.com
 A 'TheDocumentFoundation.LibreOffice' 'LibreOffice' 'ليبر أوفيس' Productivity 'Free office suite.' libreoffice.org
 A 'ONLYOFFICE.DesktopEditors' 'ONLYOFFICE' 'أونلي أوفيس' Productivity 'Office suite compatible with MS formats.' onlyoffice.com
 A 'Adobe.Acrobat.Reader.64-bit' 'Adobe Acrobat Reader' 'أدوبي أكروبات' Productivity 'Standard PDF reader.' adobe.com Essential
 A 'SumatraPDF.SumatraPDF' 'SumatraPDF' 'سوماترا' Productivity 'Tiny, fast PDF reader.' sumatrapdfreader.org
 A 'Foxit.FoxitReader' 'Foxit PDF Reader' 'فوكسيت' Productivity 'Lightweight PDF reader.' foxit.com
 A 'Avanquestpdfforge.PDFCreator-Free' 'PDFCreator' '' Productivity 'Virtual PDF printer.' pdfforge.org
 A 'geeksoftwareGmbH.PDF24Creator' 'PDF24 Creator' '' Productivity 'Free PDF tools and printer.' pdf24.org
 A 'Notion.Notion' 'Notion' 'نوشن' Productivity 'Notes, docs and projects.' notion.so
 A 'Obsidian.Obsidian' 'Obsidian' 'أوبسيديان' Productivity 'Markdown knowledge base.' obsidian.md
 A 'Joplin.Joplin' 'Joplin' '' Productivity 'Open-source note taking.' joplinapp.org
 A 'Microsoft.OneDrive' 'OneDrive' 'ون درايف' Productivity 'Microsoft cloud storage.' onedrive.com
 A 'Google.GoogleDrive' 'Google Drive' 'جوجل درايف' Productivity 'Google cloud storage sync.' drive.google.com
 A 'Dropbox.Dropbox' 'Dropbox' 'دروب بوكس' Productivity 'Cloud file sync.' dropbox.com
 A 'DigitalScholar.Zotero' 'Zotero' '' Productivity 'Reference manager.' zotero.org
 # ---- Development
 A 'Microsoft.VisualStudioCode' 'Visual Studio Code' 'في إس كود' Development 'Extensible code editor.' code.visualstudio.com Recommended
 A 'Microsoft.VisualStudio.2022.Community' 'Visual Studio 2022' 'فيجوال ستوديو' Development 'Full IDE for .NET and C++.' visualstudio.microsoft.com
 A 'Git.Git' 'Git' 'جيت' Development 'Distributed version control.' git-scm.com Recommended
 A 'GitHub.GitHubDesktop' 'GitHub Desktop' '' Development 'Git GUI for GitHub.' desktop.github.com
 A 'OpenJS.NodeJS' 'Node.js LTS' 'نود جي إس' Development 'JavaScript runtime.' nodejs.org
 A 'Python.Python.3.12' 'Python 3.12' 'بايثون' Development 'Popular programming language.' python.org
 A 'Microsoft.OpenJDK.21' 'OpenJDK 21' '' Development 'Java development kit.' microsoft.com
 A 'Microsoft.WindowsTerminal' 'Windows Terminal' 'ويندوز تيرمينال' Development 'Modern terminal.' microsoft.com
 A 'Microsoft.PowerShell' 'PowerShell 7' 'باور شل 7' Development 'Modern PowerShell.' microsoft.com
 A 'Microsoft.WSL' 'WSL' '' Development 'Windows Subsystem for Linux.' microsoft.com
 A 'Microsoft.PowerToys' 'PowerToys' 'باور تويز' Development 'Power-user tools by Microsoft.' microsoft.com
 A 'Docker.DockerDesktop' 'Docker Desktop' 'دوكر' Development 'Containers on Windows.' docker.com
 A 'Postman.Postman' 'Postman' 'بوستمان' Development 'API testing platform.' postman.com
 A 'Notepad++.Notepad++' 'Notepad++' 'نوت باد بلس' Development 'Lightweight code editor.' notepad-plus-plus.org
 A 'SublimeHQ.SublimeText.4' 'Sublime Text' '' Development 'Fast text editor.' sublimetext.com
 A 'JetBrains.Toolbox' 'JetBrains Toolbox' 'جيت برينز' Development 'Manage JetBrains IDEs.' jetbrains.com
 A 'DBeaver.DBeaver.Community' 'DBeaver' '' Development 'Universal database tool.' dbeaver.io
 A 'Microsoft.SQLServer.2022.Express' 'SQL Server 2022 Express' 'إس كيو إل سيرفر' Development 'Free SQL Server edition.' microsoft.com
 A 'WinMerge.WinMerge' 'WinMerge' '' Development 'Diff and merge tool.' winmerge.org
 A 'Oracle.VirtualBox' 'VirtualBox' 'فيرتشوال بوكس' Development 'Virtual machines.' virtualbox.org
 # ---- Utilities
 A '7zip.7zip' '7-Zip' '7-زيب' Utilities 'High-compression archiver.' 7-zip.org Essential
 A 'RARLab.WinRAR' 'WinRAR' 'وين رار' Utilities 'RAR and ZIP archiver.' rarlab.com
 A 'Bandisoft.Bandizip' 'Bandizip' '' Utilities 'Fast archiver.' bandisoft.com
 A 'Giorgiotani.Peazip' 'PeaZip' '' Utilities 'Free archive manager.' peazip.github.io
 A 'voidtools.Everything' 'Everything' 'إيفري ثينج' Utilities 'Instant file search.' voidtools.com Recommended
 A 'Piriform.CCleaner' 'CCleaner' 'سي كلينر' Utilities 'System cleanup.' ccleaner.com
 A 'BleachBit.BleachBit' 'BleachBit' '' Utilities 'Open-source cleaner.' bleachbit.org
 A 'RevoUninstaller.RevoUninstaller' 'Revo Uninstaller' 'ريفو' Utilities 'Thorough uninstaller.' revouninstaller.com
 A 'AntibodySoftware.WizTree' 'WizTree' 'ويز تري' Utilities 'Fast disk space analyzer.' diskanalyzer.com
 A 'WinDirStat.WinDirStat' 'WinDirStat' '' Utilities 'Disk usage statistics.' windirstat.net
 A 'JAMSoftware.TreeSize.Free' 'TreeSize Free' '' Utilities 'Folder size explorer.' jam-software.com
 A 'CodeSector.TeraCopy' 'TeraCopy' '' Utilities 'Faster, safer file copy.' codesector.com
 A 'Rufus.Rufus' 'Rufus' 'روفوس' Utilities 'Bootable USB creator.' rufus.ie
 A 'Balena.Etcher' 'balenaEtcher' '' Utilities 'Flash OS images.' etcher.balena.io
 A 'Ventoy.Ventoy' 'Ventoy' '' Utilities 'Multi-boot USB.' ventoy.net
 A 'AutoHotkey.AutoHotkey' 'AutoHotkey' 'أوتو هوت كي' Utilities 'Windows automation scripting.' autohotkey.com
 A 'ShareX.ShareX' 'ShareX' 'شير إكس' Utilities 'Screen capture and sharing.' getsharex.com
 A 'Greenshot.Greenshot' 'Greenshot' '' Utilities 'Screenshot tool.' getgreenshot.org
 A 'DuongDieuPhap.ImageGlass' 'ImageGlass' '' Utilities 'Lightweight image viewer.' imageglass.org
 A 'IrfanSkiljan.IrfanView' 'IrfanView' '' Utilities 'Fast image viewer.' irfanview.com
 A 'qBittorrent.qBittorrent' 'qBittorrent' '' Utilities 'Open-source torrent client.' qbittorrent.org
 # ---- IT / Network tools
 A 'Microsoft.Sysinternals.Suite' 'Sysinternals Suite' 'سيس إنترنالز' IT 'Process Explorer, Autoruns, PsTools...' microsoft.com Recommended
 A 'WiresharkFoundation.Wireshark' 'Wireshark' 'وايرشارك' IT 'Network protocol analyzer.' wireshark.org
 A 'Insecure.Nmap' 'Nmap' '' IT 'Network scanner.' nmap.org
 A 'Famatech.AdvancedIPScanner' 'Advanced IP Scanner' 'سكانر الشبكة' IT 'Fast LAN scanner.' advanced-ip-scanner.com Recommended
 A 'angryziber.AngryIPScanner' 'Angry IP Scanner' '' IT 'Cross-platform IP scanner.' angryip.org
 A 'PuTTY.PuTTY' 'PuTTY' 'بوتي' IT 'SSH and telnet client.' putty.org
 A 'Mobatek.MobaXterm' 'MobaXterm' '' IT 'Enhanced SSH/RDP terminal.' mobaxterm.mobatek.net
 A 'WinSCP.WinSCP' 'WinSCP' 'وين إس سي بي' IT 'SFTP, SCP and FTP client.' winscp.net
 A 'CPUID.CPU-Z' 'CPU-Z' '' IT 'CPU and RAM details.' cpuid.com
 A 'CPUID.HWMonitor' 'HWMonitor' '' IT 'Hardware temperature monitor.' cpuid.com
 A 'REALiX.HWiNFO' 'HWiNFO' '' IT 'Deep hardware information.' hwinfo.com
 A 'TechPowerUp.GPU-Z' 'GPU-Z' '' IT 'Graphics card info.' techpowerup.com
 A 'CrystalDewWorld.CrystalDiskInfo' 'CrystalDiskInfo' '' IT 'Disk health (SMART).' crystalmark.info Recommended
 A 'CrystalDewWorld.CrystalDiskMark' 'CrystalDiskMark' '' IT 'Disk benchmark.' crystalmark.info
 A 'UderzoSoftware.SpaceSniffer' 'SpaceSniffer' '' IT 'Visual disk usage.' uderzo.it
 A 'Intel.IntelDriverAndSupportAssistant' 'Intel Driver & Support Assistant' 'مساعد إنتل' IT 'Detects Intel driver updates.' intel.com
 # ---- Security
 A 'Malwarebytes.Malwarebytes' 'Malwarebytes' 'مالوير بايتس' Security 'Anti-malware protection.' malwarebytes.com
 A 'KeePassXCTeam.KeePassXC' 'KeePassXC' 'كيباس' Security 'Open-source password manager.' keepassxc.org
 A 'Bitwarden.Bitwarden' 'Bitwarden' 'بت واردن' Security 'Cross-platform password manager.' bitwarden.com
 A 'IDRIX.VeraCrypt' 'VeraCrypt' '' Security 'Disk encryption.' veracrypt.fr
 A 'Proton.ProtonVPN' 'ProtonVPN' 'بروتون' Security 'Secure VPN.' protonvpn.com
 A 'WireGuard.WireGuard' 'WireGuard' '' Security 'Fast modern VPN.' wireguard.com
 A 'OpenVPNTechnologies.OpenVPN' 'OpenVPN' '' Security 'Classic VPN client.' openvpn.net
 A 'Tailscale.Tailscale' 'Tailscale' 'تيل سكيل' Security 'Zero-config mesh VPN.' tailscale.com
 A 'Cloudflare.Warp' 'Cloudflare WARP' '' Security 'Secure DNS and VPN.' cloudflare.com
 # ---- Runtimes
 A 'Microsoft.VCRedist.2015+.x64' 'Visual C++ 2015-2022 x64' 'فيجوال سي++ 64' Runtimes 'Required by many apps.' microsoft.com Essential
 A 'Microsoft.VCRedist.2015+.x86' 'Visual C++ 2015-2022 x86' 'فيجوال سي++ 32' Runtimes '32-bit runtime.' microsoft.com Essential
 A 'Microsoft.VCRedist.2013.x64' 'Visual C++ 2013 x64' '' Runtimes 'Legacy runtime.' microsoft.com
 A 'Microsoft.VCRedist.2013.x86' 'Visual C++ 2013 x86' '' Runtimes 'Legacy runtime.' microsoft.com
 A 'Microsoft.VCRedist.2012.x64' 'Visual C++ 2012 x64' '' Runtimes 'Legacy runtime.' microsoft.com
 A 'Microsoft.VCRedist.2012.x86' 'Visual C++ 2012 x86' '' Runtimes 'Legacy runtime.' microsoft.com
 A 'Microsoft.VCRedist.2010.x64' 'Visual C++ 2010 x64' '' Runtimes 'Legacy runtime.' microsoft.com
 A 'Microsoft.VCRedist.2010.x86' 'Visual C++ 2010 x86' '' Runtimes 'Legacy runtime.' microsoft.com
 A 'Microsoft.DotNet.DesktopRuntime.8' '.NET Desktop Runtime 8' 'دوت نت 8' Runtimes 'Modern Windows apps.' dotnet.microsoft.com Essential
 A 'Microsoft.DotNet.DesktopRuntime.6' '.NET Desktop Runtime 6' 'دوت نت 6' Runtimes 'For older .NET apps.' dotnet.microsoft.com
 A 'Microsoft.DirectX' 'DirectX Runtime' 'دايركت إكس' Runtimes 'Legacy DirectX components.' microsoft.com
 A 'Microsoft.EdgeWebView2Runtime' 'WebView2 Runtime' '' Runtimes 'Required by modern apps.' microsoft.com
 A 'EclipseAdoptium.Temurin.21.JRE' 'Java Runtime 21' 'جافا 21' Runtimes 'Java LTS runtime.' adoptium.net
 A 'EclipseAdoptium.Temurin.8.JRE' 'Java Runtime 8' 'جافا 8' Runtimes 'Legacy Java for old systems.' adoptium.net
 # ---- Graphics
 A 'GIMP.GIMP' 'GIMP' 'جيمب' Graphics 'Open-source image editor.' gimp.org
 A 'dotPDN.PaintDotNet' 'Paint.NET' 'بينت دوت نت' Graphics 'Image editing for Windows.' getpaint.net
 A 'Inkscape.Inkscape' 'Inkscape' 'إنك سكيب' Graphics 'Vector graphics editor.' inkscape.org
 A 'KDE.Krita' 'Krita' 'كريتا' Graphics 'Digital painting.' krita.org
 A 'BlenderFoundation.Blender' 'Blender' 'بلندر' Graphics '3D modeling and rendering.' blender.org
 A 'Figma.Figma' 'Figma' 'فيجما' Graphics 'Collaborative UI design.' figma.com
 A 'Adobe.CreativeCloud' 'Adobe Creative Cloud' 'أدوبي كرييتف' Graphics 'Adobe apps manager.' adobe.com
 A 'FreeCAD.FreeCAD' 'FreeCAD' '' Graphics 'Parametric 3D CAD.' freecad.org
 A 'XnSoft.XnViewMP' 'XnView MP' '' Graphics 'Image browser and converter.' xnview.com
 # ---- Games
 A 'Valve.Steam' 'Steam' 'ستيم' Games 'PC game store.' steampowered.com
 A 'EpicGames.EpicGamesLauncher' 'Epic Games' 'إيبك' Games 'Epic game store.' epicgames.com
 A 'GOG.Galaxy' 'GOG Galaxy' 'جوج' Games 'DRM-free game library.' gog.com
 A 'ElectronicArts.EADesktop' 'EA app' '' Games 'EA game launcher.' ea.com
 A 'Ubisoft.Connect' 'Ubisoft Connect' '' Games 'Ubisoft launcher.' ubisoft.com
 A 'Blizzard.BattleNet' 'Battle.net' '' Games 'Blizzard launcher.' battle.net
 # ---- Added in JupiterOX (database, cloud, dev, AI, hardware, backup ...)
 A 'Microsoft.SQLServerManagementStudio' 'SQL Server Management Studio' '' Database 'Manage SQL Server and Azure SQL databases.' microsoft.com
 A 'Oracle.MySQLWorkbench' 'MySQL Workbench' '' Database 'Visual design and admin tool for MySQL.' mysql.com
 A 'Oracle.MySQL' 'MySQL Server' '' Database 'Popular open-source relational database server.' mysql.com
 A 'PostgreSQL.PostgreSQL' 'PostgreSQL' '' Database 'Advanced open-source relational database.' postgresql.org
 A 'PostgreSQL.pgAdmin' 'pgAdmin 4' '' Database 'Administration GUI for PostgreSQL.' pgadmin.org
 A 'MariaDB.Server' 'MariaDB Server' '' Database 'Community fork of MySQL database server.' mariadb.org
 A 'MongoDB.Compass.Full' 'MongoDB Compass' '' Database 'GUI to explore and query MongoDB data.' mongodb.com
 A 'Microsoft.AzureCLI' 'Azure CLI' '' Cloud 'Command-line tool for Microsoft Azure.' azure.microsoft.com
 A 'Amazon.AWSCLI' 'AWS CLI' '' Cloud 'Command-line tool for Amazon Web Services.' aws.amazon.com
 A 'Google.CloudSDK' 'Google Cloud CLI' '' Cloud 'Command-line tools for Google Cloud.' cloud.google.com
 A 'Hashicorp.Terraform' 'Terraform' '' Cloud 'Infrastructure as code provisioning tool.' terraform.io
 A 'Kubernetes.kubectl' 'kubectl' '' Cloud 'Kubernetes command-line client.' kubernetes.io
 A 'Helm.Helm' 'Helm' '' Cloud 'Package manager for Kubernetes.' helm.sh
 A 'Kubernetes.minikube' 'Minikube' '' Cloud 'Run a local Kubernetes cluster.' minikube.sigs.k8s.io
 A 'SUSE.RancherDesktop' 'Rancher Desktop' '' Cloud 'Containers and Kubernetes on the desktop.' rancherdesktop.io
 A 'RedHat.Podman-Desktop' 'Podman Desktop' '' Cloud 'GUI for Podman containers and pods.' podman-desktop.io
 A 'Hashicorp.Vagrant' 'Vagrant' '' Cloud 'Build and manage portable virtual environments.' vagrantup.com
 A 'Cygwin.Cygwin' 'Cygwin' '' Development 'Linux-like environment for Windows.' cygwin.com
 A 'MSYS2.MSYS2' 'MSYS2' '' Development 'Unix-like build environment and package manager.' msys2.org
 A 'LLVM.LLVM' 'LLVM' '' Development 'Clang compiler and LLVM toolchain.' llvm.org
 A 'Kitware.CMake' 'CMake' '' Development 'Cross-platform build system generator.' cmake.org
 A 'Ninja-build.Ninja' 'Ninja' '' Development 'Small, fast build system.' ninja-build.org
 A 'GoLang.Go' 'Go' '' Development 'The Go programming language.' go.dev
 A 'Rustlang.Rustup' 'Rustup' '' Development 'Rust toolchain installer.' rust-lang.org
 A 'PHP.PHP.8.4' 'PHP' '' Development 'PHP scripting language runtime.' php.net
 A 'RubyInstallerTeam.RubyWithDevKit.3.4' 'Ruby' '' Development 'Ruby language with MSYS2 DevKit.' rubyinstaller.org
 A 'StrawberryPerl.StrawberryPerl' 'Strawberry Perl' '' Development 'Perl distribution for Windows.' strawberryperl.com
 A 'Elixir.Elixir' 'Elixir' '' Development 'Functional language on the Erlang VM.' elixir-lang.org
 A 'Julialang.Julia' 'Julia' '' Development 'High-performance scientific computing language.' julialang.org
 A 'RProject.R' 'R' '' Development 'R language for statistical computing.' r-project.org
 A 'Posit.RStudio' 'RStudio' '' Development 'IDE for R and data science.' posit.co
 A 'Google.AndroidStudio' 'Android Studio' '' Development 'Official IDE for Android development.' developer.android.com
 A 'JetBrains.IntelliJIDEA.Community' 'IntelliJ IDEA Community' '' Development 'Java and Kotlin IDE.' jetbrains.com
 A 'JetBrains.PyCharm.Community' 'PyCharm Community' '' Development 'Python IDE.' jetbrains.com
 A 'JetBrains.WebStorm' 'WebStorm' '' Development 'JavaScript and TypeScript IDE.' jetbrains.com
 A 'JetBrains.PhpStorm' 'PhpStorm' '' Development 'PHP IDE.' jetbrains.com
 A 'JetBrains.Rider' 'Rider' '' Development 'Cross-platform .NET IDE.' jetbrains.com
 A 'JetBrains.CLion' 'CLion' '' Development 'C and C++ IDE.' jetbrains.com
 A 'JetBrains.GoLand' 'GoLand' '' Development 'Go IDE.' jetbrains.com
 A 'JetBrains.RubyMine' 'RubyMine' '' Development 'Ruby and Rails IDE.' jetbrains.com
 A 'JetBrains.DataGrip' 'DataGrip' '' Database 'Multi-database IDE for SQL.' jetbrains.com
 A 'SublimeHQ.SublimeMerge' 'Sublime Merge' '' Development 'Fast Git client.' sublimemerge.com
 A 'vim.vim' 'Vim' '' Development 'Modal text editor.' vim.org
 A 'Neovim.Neovim' 'Neovim' '' Development 'Extensible Vim-based editor.' neovim.io
 A 'GNU.Emacs' 'Emacs' '' Development 'Extensible, customizable text editor.' gnu.org
 A 'mRemoteNG.mRemoteNG' 'mRemoteNG' '' IT 'Multi-protocol remote connections manager.' mremoteng.org
 A 'Termius.Termius' 'Termius' '' IT 'Modern SSH client.' termius.com
 A 'MiKTeX.MiKTeX' 'MiKTeX' '' Development 'LaTeX distribution for Windows.' miktex.org
 A 'Graphviz.Graphviz' 'Graphviz' '' Development 'Graph visualization software.' graphviz.org
 A 'JGraph.Draw' 'Draw.io' '' Productivity 'Diagrams and flowcharts desktop app.' drawio.com
 A 'gnome.Dia' 'Dia' '' Productivity 'Structured diagram editor.' gnome.org
 A 'calibre.calibre' 'Calibre' '' Productivity 'E-book manager and converter.' calibre-ebook.com
 A 'Doist.Todoist' 'Todoist' '' Productivity 'Task and project manager.' todoist.com
 A 'Evernote.Evernote' 'Evernote' '' Productivity 'Note-taking and organization.' evernote.com
 A 'ClickUp.ClickUp' 'ClickUp' '' Productivity 'Project management workspace.' clickup.com
 A 'Asana.Asana' 'Asana' '' Productivity 'Work and project management.' asana.com
 A 'Appest.TickTick' 'TickTick' '' Productivity 'To-do list and calendar.' ticktick.com
 A 'Automattic.Simplenote' 'Simplenote' '' Productivity 'Simple note-taking app.' simplenote.com
 A 'StandardNotes.StandardNotes' 'Standard Notes' '' Productivity 'Encrypted notes app.' standardnotes.com
 A 'Logseq.Logseq' 'Logseq' '' Productivity 'Privacy-first outliner knowledge base.' logseq.com
 A 'LibreCAD.LibreCAD' 'LibreCAD' '' Graphics 'Free 2D CAD application.' librecad.org
 A 'OpenSCAD.OpenSCAD' 'OpenSCAD' '' Graphics 'Script-based 3D CAD modeler.' openscad.org
 A 'Scribus.Scribus' 'Scribus' '' Graphics 'Desktop publishing and page layout.' scribus.net
 A 'Natron.Natron' 'Natron' '' Media 'Node-based compositing and VFX.' natron.fr
 A 'Meltytech.Shotcut' 'Shotcut' '' Media 'Cross-platform video editor.' shotcut.org
 A 'OpenShot.OpenShot' 'OpenShot' '' Media 'Easy-to-use video editor.' openshot.org
 A 'Avidemux.Avidemux' 'Avidemux' '' Media 'Simple video cutting and filtering.' avidemux.org
 A 'MediaArea.MediaInfo.GUI' 'MediaInfo' '' Media 'Technical details of media files.' mediaarea.net
 A 'yt-dlp.yt-dlp' 'yt-dlp' '' Media 'Command-line audio/video downloader.' github.com
 A 'Winamp.Winamp' 'Winamp' '' Media 'Classic media player.' winamp.com
 A 'Deezer.Deezer' 'Deezer' '' Media 'Music streaming.' deezer.com
 A 'Jellyfin.JellyfinMediaPlayer' 'Jellyfin Media Player' '' Media 'Desktop client for Jellyfin servers.' jellyfin.org
 A 'Plex.Plex' 'Plex' '' Media 'Media server client and player.' plex.tv
 A 'Stremio.Stremio' 'Stremio' '' Media 'Media center for video streaming.' stremio.com
 A 'Nikse.SubtitleEdit' 'Subtitle Edit' '' Media 'Create and edit subtitles.' nikse.dk
 A 'MullvadVPN.MullvadBrowser' 'Mullvad Browser' '' Browsers 'Privacy-focused browser by Mullvad and Tor Project.' mullvad.net
 A 'LibreWolf.LibreWolf' 'LibreWolf' '' Browsers 'Privacy-hardened Firefox fork.' librewolf.net
 A 'Hibbiki.Chromium' 'Chromium' '' Browsers 'Open-source browser project behind Chrome.' chromium.org
 A 'Waterfox.Waterfox' 'Waterfox' '' Browsers 'Privacy-focused Firefox-based browser.' waterfox.net
 A 'Ablaze.Floorp' 'Floorp' '' Browsers 'Customizable Firefox-based browser.' floorp.app
 A 'Brave.Brave.Beta' 'Brave Beta' '' Browsers 'Brave browser beta channel.' brave.com
 A 'Opera.OperaGX' 'Opera GX' '' Browsers 'Gaming-oriented browser.' opera.com
 A 'Microsoft.Edge.Beta' 'Microsoft Edge Beta' '' Browsers 'Edge beta channel.' microsoft.com
 A 'Mozilla.Firefox.DeveloperEdition' 'Firefox Developer Edition' '' Browsers 'Firefox with developer tools.' mozilla.org
 A 'Element.Element' 'Element' '' Communication 'Matrix chat client.' element.io
 A 'TeamSpeakSystems.TeamSpeakClient' 'TeamSpeak' '' Communication 'Voice chat for teams and gamers.' teamspeak.com
 A 'Mumble.Mumble.Client' 'Mumble' '' Communication 'Low-latency voice chat.' mumble.info
 A 'Jitsi.Meet' 'Jitsi Meet' '' Communication 'Open-source video meetings.' jitsi.org
 A 'Session.Session' 'Session' '' Communication 'Private end-to-end encrypted messenger.' getsession.org
 A 'wire.wire' 'Wire' '' Communication 'Secure messaging and collaboration.' wire.com
 A 'Transmission.Transmission' 'Transmission' '' Utilities 'Lightweight BitTorrent client.' transmissionbt.com
 A 'DelugeTeam.Deluge' 'Deluge' '' Utilities 'BitTorrent client.' deluge-torrent.org
 A 'agalwood.Motrix' 'Motrix' '' Utilities 'Full-featured download manager.' motrix.app
 A 'Tonec.InternetDownloadManager' 'Internet Download Manager' '' Utilities 'Download accelerator (commercial).' internetdownloadmanager.com
 A 'FastCopy.FastCopy' 'FastCopy' '' Utilities 'Fast file copy and backup tool.' fastcopy.jp
 A 'Microsoft.Sysinternals.Autoruns' 'Autoruns' '' IT 'See what runs at startup.' microsoft.com
 A 'Microsoft.Sysinternals.ProcessExplorer' 'Process Explorer' '' IT 'Advanced task manager.' microsoft.com
 A 'Microsoft.Sysinternals.ProcessMonitor' 'Process Monitor' '' IT 'Real-time file, registry and process monitor.' microsoft.com
 A 'Microsoft.Sysinternals.TCPView' 'TCPView' '' IT 'Network connections viewer.' microsoft.com
 A 'Microsoft.Sysinternals.PsTools' 'PsTools' '' IT 'Command-line admin tools suite.' microsoft.com
 A 'Microsoft.WinDbg' 'WinDbg' '' IT 'Windows debugger.' microsoft.com
 A 'Microsoft.WindowsAdminCenter' 'Windows Admin Center' '' IT 'Browser-based server management.' microsoft.com
 A 'SoftPerfect.NetworkScanner' 'SoftPerfect Network Scanner' '' IT 'Multi-threaded IP and port scanner.' softperfect.com
 A 'NirSoft.WakeMeOnLan' 'WakeMeOnLan' '' IT 'Wake-on-LAN for network devices.' nirsoft.net
 A 'Microsoft.OpenSSH.Preview' 'OpenSSH (Preview)' '' IT 'OpenSSH client and server for Windows.' microsoft.com
 A 'ZeroTier.ZeroTierOne' 'ZeroTier One' '' IT 'Software-defined virtual network.' zerotier.com
 A 'Famatech.RadminVPN' 'Radmin VPN' '' IT 'Simple virtual LAN over the internet.' radmin-vpn.com
 A 'Malwarebytes.AdwCleaner' 'AdwCleaner' '' Security 'Adware and PUP cleaner.' malwarebytes.com
 A 'ClamWin.ClamWin' 'ClamWin' '' Security 'Free antivirus scanner.' clamwin.com
 A 'Cisco.ClamAV' 'ClamAV' '' Security 'Open-source antivirus engine.' clamav.net
 A 'GnuPG.GnuPG' 'GnuPG' '' Security 'Encryption and signing tool.' gnupg.org
 A 'Cryptomator.Cryptomator' 'Cryptomator' '' Security 'Client-side cloud storage encryption.' cryptomator.org
 A 'DominikReichl.KeePass' 'KeePass' '' Security 'Classic offline password manager.' keepass.info
 A 'AgileBits.1Password' '1Password' '' Security 'Password manager.' 1password.com
 A 'Proton.ProtonPass' 'Proton Pass' '' Security 'Encrypted password manager.' proton.me
 A 'MullvadVPN.MullvadVPN' 'Mullvad VPN' '' Security 'Privacy-focused VPN client.' mullvad.net
 A 'NordSecurity.NordVPN' 'NordVPN' '' Security 'Commercial VPN client.' nordvpn.com
 A 'Surfshark.Surfshark' 'Surfshark' '' Security 'Commercial VPN client.' surfshark.com
 A 'AOMEI.Backupper.Standard' 'AOMEI Backupper' '' Backup 'Backup, restore and cloning.' aomeitech.com
 A 'Duplicati.Duplicati' 'Duplicati' '' Backup 'Encrypted backups to cloud storage.' duplicati.com
 A 'Rclone.Rclone' 'Rclone' '' Backup 'Sync files to cloud storage.' rclone.org
 A 'restic.restic' 'Restic' '' Backup 'Fast, secure backup program.' restic.net
 A 'Eassos.DiskGenius' 'DiskGenius' '' Backup 'Partition manager and data recovery.' diskgenius.com
 A 'Victoria.Victoria' 'Victoria HDD/SSD' '' Backup 'Disk surface test and diagnostics.' hdd.by
 A 'Dell.CommandUpdate' 'Dell Command | Update' '' Hardware 'Dell drivers and BIOS updates.' dell.com
 A '9WZDNCRFJ4MV' 'Lenovo Vantage' '' Hardware 'Lenovo device settings and updates (Store).' lenovo.com
 A '9N7R5S6B0ZZH' 'MyASUS' '' Hardware 'ASUS device support and updates (Store).' asus.com
 A 'MSI.MSICenter' 'MSI Center' '' Hardware 'MSI system tuning and updates.' msi.com
 A 'Wagnardsoft.DisplayDriverUninstaller' 'Display Driver Uninstaller' '' Hardware 'Clean removal of GPU drivers.' wagnardsoft.com
 A 'LibreHardwareMonitor.LibreHardwareMonitor' 'Libre Hardware Monitor' '' Hardware 'Temperatures, fans, voltages and loads.' github.com
 A 'ALCPU.CoreTemp' 'Core Temp' '' Hardware 'CPU temperature monitor.' alcpu.com
 A 'FinalWire.AIDA64.Extreme' 'AIDA64 Extreme' '' Hardware 'System information and benchmarks (trial).' aida64.com
 A 'OCBase.OCCT.Personal' 'OCCT' '' Hardware 'Stress testing and monitoring.' ocbase.com
 A 'Geeks3D.FurMark' 'FurMark' '' Hardware 'GPU stress test.' geeks3d.com
 A 'Resplendence.LatencyMon' 'LatencyMon' '' Hardware 'DPC and interrupt latency checker.' resplendence.com
 A 'Glarysoft.GlaryUtilities' 'Glary Utilities' '' Utilities 'System cleanup and optimization.' glarysoft.com
 A 'WiseCleaner.WiseCare365' 'Wise Care 365' '' Utilities 'PC cleanup and tune-up.' wisecleaner.com
 A 'OpenAI.ChatGPT' 'ChatGPT' '' AI 'ChatGPT desktop app.' openai.com
 A 'Anthropic.Claude' 'Claude' '' AI 'Claude desktop app by Anthropic.' claude.ai
 A 'Microsoft.Copilot' 'Microsoft Copilot' '' AI 'Microsoft AI assistant.' microsoft.com
 A 'Quora.Poe' 'Poe' '' AI 'Chat with multiple AI models.' poe.com
 A 'ElementLabs.LMStudio' 'LM Studio' '' AI 'Run local LLMs on your PC.' lmstudio.ai
 A 'Ollama.Ollama' 'Ollama' '' AI 'Run large language models locally.' ollama.com
 A 'Jan.Jan' 'Jan' '' AI 'Offline ChatGPT alternative.' jan.ai
 A 'OpenWebUI.OpenWebUI' 'Open WebUI' '' AI 'Self-hosted web UI for LLMs.' openwebui.com
 A 'Upscayl.Upscayl' 'Upscayl' '' AI 'AI image upscaler.' upscayl.org
 A 'TopazLabs.TopazPhotoAI' 'Topaz Photo AI' '' AI 'AI photo enhancement (commercial).' topazlabs.com
 A 'TabbyML.Tabby' 'Tabby' '' AI 'Self-hosted AI coding assistant.' tabbyml.com
 A 'Langflow.Langflow' 'Langflow' '' AI 'Visual builder for AI workflows.' langflow.org
)

function C($k,$n,$ar,$i) { @{ Key=$k; Name=$n; Ar=$ar; Icon=$i } }
$categoryList = @(
 C all 'All Apps' 'كل التطبيقات' '✨'
 C Browsers 'Browsers' 'المتصفحات' '🌐'
 C Communication 'Communication' 'الاتصالات' '💬'
 C Remote 'Remote' 'التحكم عن بعد' '🖥️'
 C Media 'Media' 'الوسائط' '🎬'
 C Productivity 'Productivity' 'الإنتاجية' '📊'
 C Development 'Development' 'التطوير' '💻'
 C Utilities 'Utilities' 'الأدوات' '🛠️'
 C IT 'IT & Network' 'أدوات IT والشبكات' '📡'
 C Security 'Security' 'الأمان' '🛡️'
 C Runtimes 'Runtimes' 'بيئات التشغيل' '⚙️'
 C Graphics 'Graphics' 'الجرافيك' '🎨'
 C Database 'Databases' 'قواعد البيانات' '🗄️'
 C Cloud 'Cloud & DevOps' 'السحابة و DevOps' '☁️'
 C AI 'AI Tools' 'الذكاء الاصطناعي' '🤖'
 C Backup 'Backup & Disk' 'النسخ الاحتياطي والأقراص' '💾'
 C Hardware 'Hardware & Drivers' 'العتاد والتعريفات' '🔧'
 C Games 'Games' 'الألعاب' '🎮'
)

function P($n,$ar,$i,$apps) { @{ Name=$n; Ar=$ar; Icon=$i; Apps=$apps } }
$presets = @(
 P 'Essentials' 'الأساسيات' '⭐' @('Google.Chrome','Mozilla.Firefox','VideoLAN.VLC','7zip.7zip','Adobe.Acrobat.Reader.64-bit','Microsoft.VCRedist.2015+.x64','Microsoft.VCRedist.2015+.x86','Microsoft.DotNet.DesktopRuntime.8')
 P 'Office PC' 'جهاز مكتبي' '💼' @('Google.Chrome','Adobe.Acrobat.Reader.64-bit','7zip.7zip','VideoLAN.VLC','Microsoft.Teams','Zoom.Zoom','AnyDesk.AnyDesk','Microsoft.VCRedist.2015+.x64','Microsoft.VCRedist.2015+.x86','Microsoft.DotNet.DesktopRuntime.8')
 P 'IT Support' 'الدعم الفني' '🔧' @('AnyDesk.AnyDesk','TeamViewer.TeamViewer','Famatech.AdvancedIPScanner','Microsoft.Sysinternals.Suite','PuTTY.PuTTY','WinSCP.WinSCP','Rufus.Rufus','CrystalDewWorld.CrystalDiskInfo','CPUID.CPU-Z','REALiX.HWiNFO','Notepad++.Notepad++','7zip.7zip')
 P 'Developer' 'المطورين' '👨‍💻' @('Microsoft.VisualStudioCode','Git.Git','OpenJS.NodeJS','Python.Python.3.12','Microsoft.WindowsTerminal','Microsoft.PowerShell','Notepad++.Notepad++','Postman.Postman','DBeaver.DBeaver.Community','Microsoft.DotNet.DesktopRuntime.8')
 P 'Designer' 'المصممين' '🎨' @('Figma.Figma','GIMP.GIMP','Inkscape.Inkscape','KDE.Krita','Adobe.CreativeCloud','XnSoft.XnViewMP','Google.Chrome','7zip.7zip')
 P 'Multimedia' 'الوسائط' '🎥' @('VideoLAN.VLC','OBSProject.OBSStudio','HandBrake.HandBrake','Audacity.Audacity','Spotify.Spotify','Gyan.FFmpeg')
 P 'Security' 'الأمان' '🔐' @('Malwarebytes.Malwarebytes','KeePassXCTeam.KeePassXC','Bitwarden.Bitwarden','IDRIX.VeraCrypt','WireGuard.WireGuard')
 P 'AI Tools' 'أدوات الذكاء الاصطناعي' '🤖' @('Anthropic.Claude','OpenAI.ChatGPT','Ollama.Ollama','ElementLabs.LMStudio','Jan.Jan','Upscayl.Upscayl')
 P 'Database' 'قواعد البيانات' '🗄️' @('Microsoft.SQLServerManagementStudio','Oracle.MySQLWorkbench','PostgreSQL.pgAdmin','MongoDB.Compass.Full','DBeaver.DBeaver.Community')
 P 'Gaming' 'الألعاب' '🎮' @('Valve.Steam','EpicGames.EpicGamesLauncher','Discord.Discord','Microsoft.DirectX','Microsoft.VCRedist.2015+.x64','Microsoft.VCRedist.2015+.x86','Microsoft.DotNet.DesktopRuntime.8')
)

function ConvertTo-JsonArray {
    param($items)
    $json = ConvertTo-Json -InputObject @($items) -Compress -Depth 6
    return $json
}
$catalogJson  = ConvertTo-JsonArray $catalog
$categoryJson = ConvertTo-JsonArray $categoryList
$presetsJson  = ConvertTo-JsonArray $presets

# =========================================================
# HTML UI
# =========================================================
$htmlTemplate = @'
<!DOCTYPE html>
<html lang="en" dir="ltr">
<head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>JupiterOX</title>
<link rel="icon" type="image/png" href="data:image/png;base64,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">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500&family=IBM+Plex+Sans+Arabic:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>
:root{--bg:#EEEBE3;--sf:#F7F5EF;--sf2:#E8E4D9;--ink:#17150F;--ink2:#5B574C;--ink3:#8C877A;--line:#D3CEBF;--line2:#B5AF9C;--ac:#E8501A;--acink:#fff;--ok:#2E7D4F;--warn:#B7791F;--bad:#C0392B;--info:#4F5D75;--mono:'IBM Plex Mono',Consolas,'Courier New',monospace;--sans:'IBM Plex Sans Arabic','IBM Plex Sans','Segoe UI',Tahoma,sans-serif;--t-xs:11px;--t-sm:13px;--t-md:14px;--t-lg:16px;--t-xl:22px;--t-hero:56px}
[data-theme="dark"]{--bg:#12110E;--sf:#1A1915;--sf2:#23211C;--ink:#ECE8DC;--ink2:#A6A190;--ink3:#78746A;--line:#2E2C26;--line2:#47443B;--ac:#FF6B35;--acink:#12110E;--ok:#6FBF8E;--warn:#E0B04A;--bad:#F0705F;--info:#9BA9C4}
*{box-sizing:border-box;margin:0;padding:0}
html,body{height:100%;overflow:hidden}
body{font-family:var(--sans);background:var(--bg);color:var(--ink);font-size:var(--t-md);line-height:1.55;-webkit-font-smoothing:antialiased}
button{font-family:inherit;color:inherit}
.shell{display:grid;grid-template-columns:260px minmax(0,1fr);height:100vh}
/* rail */
.rail{border-inline-end:1px solid var(--line);display:flex;flex-direction:column;background:var(--bg);overflow-y:auto}
.brand{padding:22px 24px 18px;border-bottom:1px solid var(--line);color:var(--ink)}
.brand svg.logo{display:block;width:100%;height:auto;margin-bottom:10px}
[data-theme="dark"] .logo .sig{filter:url(#sfInv)}
.brand b{display:block;font-size:21px;letter-spacing:-.6px;font-weight:700;line-height:1}
.brand b i{font-style:normal;color:var(--ac)}
.brand small{display:block;margin-top:8px;font-family:var(--mono);font-size:var(--t-xs);letter-spacing:.12em;text-transform:uppercase;color:var(--ink3)}
.navg{padding:18px 0 4px}
.navg h6{font-family:var(--mono);font-size:var(--t-xs);font-weight:500;letter-spacing:.16em;text-transform:uppercase;color:var(--ink3);padding:0 24px 8px}
.nv{display:flex;gap:12px;align-items:baseline;width:100%;text-align:start;background:none;border:0;border-inline-start:3px solid transparent;padding:8px 24px 8px 21px;cursor:pointer;font-size:var(--t-sm);color:var(--ink2);transition:.12s}
.nv em{font-family:var(--mono);font-style:normal;font-size:var(--t-xs);color:var(--ink3);min-width:18px}
.nv:hover{color:var(--ink);background:var(--sf2)}
.nv.on{color:var(--ink);font-weight:600;border-inline-start-color:var(--ac);background:var(--sf)}
.nv.on em{color:var(--ac)}
.railft{margin-top:auto;padding:16px 24px;border-top:1px solid var(--line);display:flex;gap:6px;flex-wrap:wrap}
.chipbtn{font-family:var(--mono);font-size:var(--t-xs);letter-spacing:.08em;text-transform:uppercase;border:1px solid var(--line2);background:none;padding:5px 9px;cursor:pointer;color:var(--ink2)}
.chipbtn.on{background:var(--ink);color:var(--bg);border-color:var(--ink)}
/* stage */
.stage{overflow-y:auto;position:relative}
.page{max-width:1180px;margin:0 auto;padding:34px 40px 70px}
.ph{display:flex;justify-content:space-between;align-items:flex-end;gap:20px;padding-bottom:20px;margin-bottom:26px;border-bottom:2px solid var(--ink)}
.ph h1{font-size:32px;line-height:1.1;letter-spacing:-1px;font-weight:700}
.ph p{color:var(--ink2);margin-top:8px;max-width:640px}
.kick{font-family:var(--mono);font-size:var(--t-xs);letter-spacing:.14em;text-transform:uppercase;color:var(--ac);margin-bottom:10px;display:block}
/* controls */
.btn{border:1px solid var(--ink);background:transparent;color:var(--ink);padding:9px 16px;font-size:var(--t-sm);font-weight:600;cursor:pointer;border-radius:2px;transition:.1s;display:inline-flex;gap:8px;align-items:center}
.btn:hover{background:var(--ink);color:var(--bg)}
.btn.pri{background:var(--ac);border-color:var(--ac);color:var(--acink)}.btn.pri:hover{filter:brightness(1.08);background:var(--ac);color:var(--acink)}
.btn.solid{background:var(--ink);color:var(--bg)}.btn.solid:hover{background:var(--ac);border-color:var(--ac);color:var(--acink)}
.btn.sm{padding:5px 10px;font-size:var(--t-sm)}.btn.ghost{border-color:var(--line2);color:var(--ink2)}
.btn.dng{border-color:var(--bad);color:var(--bad)}.btn.dng:hover{background:var(--bad);color:#fff}
.btn:disabled{opacity:.4;cursor:not-allowed}
.inp,.sel{font-family:var(--sans);font-size:var(--t-md);padding:9px 12px;border:1px solid var(--line2);background:var(--sf);color:var(--ink);border-radius:2px;outline:none;min-width:0}
.inp:focus,.sel:focus{border-color:var(--ink);box-shadow:0 0 0 2px var(--ac)}
.ltr{direction:ltr;text-align:left;unicode-bidi:plaintext}
.row{display:flex;gap:10px;flex-wrap:wrap;align-items:center}.between{justify-content:space-between}
.lab{font-family:var(--mono);font-size:var(--t-xs);letter-spacing:.12em;text-transform:uppercase;color:var(--ink3);display:block;margin-bottom:7px}
.tag{font-family:var(--mono);font-size:var(--t-xs);letter-spacing:.1em;text-transform:uppercase;border:1px solid var(--line2);padding:2px 7px;color:var(--ink2);display:inline-block;white-space:nowrap}
.tag.ok{color:var(--ok);border-color:var(--ok)}.tag.warn{color:var(--warn);border-color:var(--warn)}.tag.bad{color:var(--bad);border-color:var(--bad)}.tag.ac{color:var(--acink);background:var(--ac);border-color:var(--ac)}.tag.info{color:var(--info);border-color:var(--info)}
.panel{border:1px solid var(--line);background:var(--sf);margin-bottom:18px}
.panel>h3{font-family:var(--mono);font-size:var(--t-xs);font-weight:500;letter-spacing:.14em;text-transform:uppercase;color:var(--ink2);padding:11px 18px;border-bottom:1px solid var(--line);display:flex;justify-content:space-between;align-items:center;gap:10px}
.panel>.pb{padding:18px}
.grid2{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:18px}.grid3{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:18px}
@media(max-width:980px){.grid2,.grid3{grid-template-columns:1fr}.shell{grid-template-columns:200px 1fr}.page{padding:24px 20px}}
.kv{display:flex;justify-content:space-between;gap:16px;padding:8px 0;border-bottom:1px solid var(--line);font-size:var(--t-sm)}.kv:last-child{border:0}.kv b{font-weight:500;color:var(--ink2)}.kv span{text-align:end;word-break:break-word}
.note{border-inline-start:3px solid var(--warn);background:var(--sf2);padding:12px 16px;margin-bottom:16px;font-size:var(--t-sm)}.note.ok{border-color:var(--ok)}.note.bad{border-color:var(--bad)}
.hint{font-size:var(--t-sm);color:var(--ink3);line-height:1.6;margin-top:8px}
.tbl{width:100%;border-collapse:collapse;font-size:var(--t-sm)}
.tbl th{font-family:var(--mono);font-size:var(--t-xs);font-weight:500;letter-spacing:.12em;text-transform:uppercase;color:var(--ink3);text-align:start;padding:8px 12px;border-bottom:1px solid var(--ink)}
.tbl td{padding:8px 12px;border-bottom:1px solid var(--line);vertical-align:top;word-break:break-word}
.tbl tr:last-child td{border-bottom:0}.tbl td:first-child{font-weight:500}
.tw{overflow-x:auto}
/* meter */
.meter{height:14px;border:1px solid var(--ink);background:var(--sf);position:relative;overflow:hidden}
.meter i{display:block;height:100%;background:var(--ac);transition:width .5s ease}
.meter.run i{background-image:repeating-linear-gradient(135deg,rgba(255,255,255,.28) 0 6px,transparent 6px 12px);background-color:var(--ac);background-size:17px 17px;animation:mv 1s linear infinite}
.meter.ok i{background:var(--ok)}.meter.err i{background:var(--bad)}.meter.sm{height:7px;border-color:var(--line2)}.meter.sm i{background:var(--ink)}.meter.sm.hot i{background:var(--bad)}
@keyframes mv{to{background-position:17px 0}}
.big{font-family:var(--mono);font-size:var(--t-hero);font-weight:500;letter-spacing:-3px;line-height:1;font-variant-numeric:tabular-nums}.big small{font-size:var(--t-xl);letter-spacing:0;color:var(--ink3);margin-inline-start:4px}
.cur div{font-family:var(--mono);font-size:var(--t-sm);color:var(--ink2);padding:3px 0;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
/* verdicts */
.vd{display:grid;grid-template-columns:120px 190px 1fr;gap:16px;padding:13px 18px;border-bottom:1px solid var(--line);border-inline-start:4px solid var(--line2);align-items:start}
.vd:last-child{border-bottom:0}.vd.ok{border-inline-start-color:var(--ok)}.vd.warn{border-inline-start-color:var(--warn)}.vd.bad{border-inline-start-color:var(--bad)}.vd.info{border-inline-start-color:var(--info)}
.vd b{font-weight:600}.vd span{color:var(--ink2);font-size:var(--t-sm)}
@media(max-width:820px){.vd{grid-template-columns:1fr}}
/* apps */
.tabs{display:flex;gap:0;flex-wrap:wrap;border-bottom:1px solid var(--line);margin-bottom:14px}
.tab{background:none;border:0;border-bottom:3px solid transparent;padding:9px 14px;font-size:var(--t-sm);color:var(--ink2);cursor:pointer;margin-bottom:-1px}
.tab:hover{color:var(--ink)}.tab.on{color:var(--ink);font-weight:600;border-bottom-color:var(--ac)}
.tab small{font-family:var(--mono);font-size:var(--t-xs);color:var(--ink3);margin-inline-start:5px}
.arow{display:grid;grid-template-columns:28px 34px minmax(0,1.1fr) minmax(0,1.6fr) auto;gap:14px;align-items:center;padding:11px 14px;border-bottom:1px solid var(--line);cursor:pointer;background:var(--sf)}
.arow:hover{background:var(--sf2)}.arow.sel{background:var(--sf2);box-shadow:inset 4px 0 0 var(--ac)}
.cb{width:18px;height:18px;border:1.5px solid var(--ink);display:flex;align-items:center;justify-content:center;font-size:var(--t-sm);color:transparent}.arow.sel .cb{background:var(--ink);color:var(--bg)}
.fav{width:26px;height:26px;object-fit:contain}.ini{width:26px;height:26px;border:1px solid var(--line2);display:flex;align-items:center;justify-content:center;font-family:var(--mono);font-size:var(--t-sm);color:var(--ink2)}
.arow .nm{font-weight:600}.arow .id{font-family:var(--mono);font-size:var(--t-xs);color:var(--ink3);display:block}.arow .ds{color:var(--ink2);font-size:var(--t-sm)}
@media(max-width:900px){.arow{grid-template-columns:28px 34px 1fr auto}.arow .ds{display:none}}
.tray{position:sticky;bottom:0;background:var(--ink);color:var(--bg);display:flex;align-items:center;gap:18px;padding:12px 40px;z-index:20}
.tray .cnt{font-family:var(--mono);font-size:22px;min-width:40px}.tray .lst{flex:1;font-size:var(--t-sm);opacity:.75;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.tray .btn{border-color:var(--bg);color:var(--bg)}.tray .btn.pri{background:var(--ac);border-color:var(--ac);color:var(--acink)}
.pre{display:flex;gap:8px;flex-wrap:wrap;margin-bottom:14px}
/* drives & choices */
.drvs{display:grid;grid-template-columns:repeat(auto-fill,minmax(200px,1fr));gap:10px}
.drv{text-align:start;background:var(--sf);border:1px solid var(--line2);padding:12px;cursor:pointer;display:flex;flex-direction:column;gap:8px}
.drv:hover{border-color:var(--ink)}.drv.on{border-color:var(--ink);box-shadow:inset 0 0 0 2px var(--ac)}
.drv b{font-size:var(--t-sm)}.drv small{font-family:var(--mono);font-size:var(--t-xs);color:var(--ink3)}
.choice{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:12px}
.opt{text-align:start;background:var(--sf);border:1px solid var(--line2);padding:16px;cursor:pointer;position:relative}
.opt:hover{border-color:var(--ink)}.opt.on{border-color:var(--ink);box-shadow:inset 0 0 0 2px var(--ac)}
.opt b{display:block;font-size:var(--t-lg);margin-bottom:4px;padding-inline-end:70px}.opt span{font-size:var(--t-sm);color:var(--ink2);display:block}.opt .tag{position:absolute;top:14px;inset-inline-end:14px}
.profs{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:10px;margin-top:14px}
.prof{text-align:start;background:var(--sf);border:1px solid var(--line2);padding:11px;cursor:pointer}.prof.on{border-color:var(--ink);box-shadow:inset 0 0 0 2px var(--ac)}
.prof b{font-size:var(--t-sm);display:block}.prof small{display:block;font-size:var(--t-xs);color:var(--ink2);min-height:30px}.prof .m{display:flex;justify-content:space-between;font-family:var(--mono);font-size:var(--t-xs);color:var(--ink3);letter-spacing:.06em;margin-top:3px}.prof .m em{font-style:normal;color:var(--ac);letter-spacing:2px}
.tg{display:flex;justify-content:space-between;align-items:center;gap:16px;padding:12px 0;border-bottom:1px solid var(--line)}.tg:last-child{border:0}.tg b{font-weight:600;font-size:var(--t-sm);display:block}.tg small{color:var(--ink2);font-size:var(--t-sm)}
.sw{position:relative;width:42px;height:22px;flex-shrink:0;cursor:pointer}.sw input{display:none}.sw span{position:absolute;inset:0;border:1.5px solid var(--ink);background:var(--sf)}
.sw span::before{content:'';position:absolute;width:14px;height:14px;top:2.5px;inset-inline-start:3px;background:var(--ink);transition:.15s}
.sw input:checked+span{background:var(--ac);border-color:var(--ac)}.sw input:checked+span::before{background:var(--acink);transform:translateX(19px)}[dir=rtl] .sw input:checked+span::before{transform:translateX(-19px)}
.cat{display:grid;grid-template-columns:28px minmax(0,1fr) 110px 70px;gap:14px;align-items:center;padding:11px 18px;border-bottom:1px solid var(--line);cursor:pointer}.cat:last-child{border:0}.cat:hover{background:var(--sf2)}
.cat.sel .cb{background:var(--ink);color:var(--bg)}.cat .n{font-weight:600}.cat .sz{font-family:var(--mono);text-align:end}.cat small{display:block;color:var(--ink3);font-size:var(--t-sm);font-weight:400}
.up{display:grid;grid-template-columns:minmax(0,1fr) auto;gap:12px;padding:10px 18px;border-bottom:1px solid var(--line);align-items:center}.up:last-child{border:0}
.modal{position:fixed;inset:0;background:rgba(10,9,6,.55);z-index:200;display:none;align-items:center;justify-content:center;padding:20px}.modal.on{display:flex}
.mbox{background:var(--bg);border:1px solid var(--ink);width:100%;max-width:520px}.mbox .mh{padding:16px 20px;border-bottom:1px solid var(--line);font-weight:700;font-size:var(--t-lg)}.mbox .mb{padding:20px}.mbox .mf{padding:14px 20px;border-top:1px solid var(--line);display:flex;justify-content:flex-end;gap:10px}
.field{display:block;margin-bottom:14px}.field .inp,.field .sel{width:100%}
.spin{display:inline-block;width:14px;height:14px;border:2px solid var(--line2);border-top-color:var(--ac);border-radius:50%;animation:sp .8s linear infinite;vertical-align:-2px;margin-inline-end:8px}@keyframes sp{to{transform:rotate(360deg)}}
.empty{padding:40px;text-align:center;color:var(--ink3)}
.chartw{border:1px solid var(--line);background:var(--sf);padding:10px 14px}

/* installed programs */
.seg{display:inline-flex;border:1px solid var(--ink);margin-bottom:22px;background:var(--sf)}
.seg button{border:0;background:transparent;color:var(--ink);padding:11px 22px;font:600 var(--t-sm) var(--sans);cursor:pointer;transition:.12s}
.seg button+button{border-inline-start:1px solid var(--ink)}
.seg button:hover{background:var(--sf2)}.seg button.on{background:var(--ink);color:var(--bg)}
.pgempty{text-align:center;padding:64px 24px}.pgempty h2{font-size:22px;letter-spacing:-.5px;margin:18px 0 6px}.pgempty p{color:var(--ink2);max-width:480px;margin:0 auto 20px}
.pgring{width:46px;height:46px;margin:0 auto;border:3px solid var(--line2);border-top-color:var(--ac);border-radius:50%;animation:pgspin 1s linear infinite}
@keyframes pgspin{to{transform:rotate(360deg)}}@media(prefers-reduced-motion:reduce){.pgring{animation:none}}
.pgtools{display:flex;gap:12px;flex-wrap:wrap;align-items:center;padding:14px 18px;border-bottom:1px solid var(--line)}
.pgsearch{position:relative;flex:1;min-width:220px}.pgsearch svg{position:absolute;inset-inline-start:12px;top:50%;transform:translateY(-50%);color:var(--ink3);pointer-events:none}.pgsearch .inp{width:100%;padding-inline-start:36px}
.chips{display:flex;gap:8px;flex-wrap:wrap}
.chip{border:1px solid var(--line2);background:var(--sf);color:var(--ink2);padding:6px 13px;font:600 var(--t-sm) var(--sans);cursor:pointer;display:inline-flex;align-items:center;gap:7px}
.chip:hover{border-color:var(--ink);color:var(--ink)}.chip.on{background:var(--ink);border-color:var(--ink);color:var(--bg)}
.chip b{font:500 var(--t-xs) var(--mono);opacity:.7}
.pgh,.pgr{display:grid;grid-template-columns:28px 38px minmax(0,1fr) 120px 92px 84px;gap:14px;align-items:center;padding:10px 18px}
.pgh{padding-block:8px;border-bottom:1px solid var(--ink);font:500 var(--t-xs) var(--mono);letter-spacing:.12em;text-transform:uppercase;color:var(--ink3)}
.pgrows{max-height:58vh;overflow:auto}
.pgr{border-bottom:1px solid var(--line);cursor:pointer}.pgr:last-child{border:0}.pgr:hover{background:var(--sf2)}
.pgr.sel{background:var(--sf2);box-shadow:inset 4px 0 0 var(--ac)}.pgr.sel .cb{background:var(--ink);color:var(--bg)}
.pgav{width:36px;height:36px;display:grid;place-items:center;font:700 var(--t-lg) var(--mono);color:#fff;background:hsl(var(--h) 36% 36%)}
.pgn{min-width:0}.pgn b{display:block;font-weight:600;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.pgn small{display:block;color:var(--ink3);font-size:var(--t-sm);white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
.pgloc{font-family:var(--mono);font-size:var(--t-xs)!important}
.pgbdg{display:flex;gap:4px;flex-wrap:wrap}.pgd{font:12px var(--mono);color:var(--ink2)}.pgs{font:12px var(--mono);text-align:end}
.pgnone{padding:48px 18px;text-align:center;color:var(--ink3)}
.pgbar{position:sticky;bottom:0;z-index:20;display:flex;align-items:center;gap:16px;padding:12px 18px;background:var(--ink);color:var(--bg);margin-top:18px}
.pgbar .cnt{font:500 22px var(--mono);min-width:34px}.pgbar .lst{flex:1;font-size:var(--t-sm);opacity:.75}
.pgbar .btn{border-color:var(--bg);color:var(--bg)}.pgbar .btn:hover{background:var(--bg);color:var(--ink)}.pgbar .btn.pri{background:var(--ac);border-color:var(--ac);color:var(--acink)}.pgbar .btn:disabled{opacity:.35}
.pgmeta{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:14px 22px;padding-bottom:12px}.pgv{font-size:var(--t-sm);word-break:break-word}
.cat.pgc{grid-template-columns:28px minmax(0,1fr) 150px 74px}.cat.pgc .n small{word-break:break-all}.cat.pgc.sel{box-shadow:inset 4px 0 0 var(--ac)}
@media(max-width:820px){.pgh,.pgr{grid-template-columns:28px 38px minmax(0,1fr) 80px}.pgh span:nth-child(n+5),.pgr .pgd,.pgr .pgbdg{display:none}.cat.pgc{grid-template-columns:28px minmax(0,1fr) 74px}.cat.pgc>div:nth-child(3){display:none}}
/* ===== unified stat tiles (replaces the two conflicting definitions) ===== */
.stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(168px,1fr));gap:14px;margin-bottom:18px}
.stat{min-width:0;border:1px solid var(--line);background:var(--sf);padding:14px 16px;border-inline-start:4px solid var(--ac)}
.stat small,.stat .lab{display:block;font:500 var(--t-xs)/1.3 var(--mono);letter-spacing:.12em;text-transform:uppercase;color:var(--ink3);margin:0 0 8px}
.stat b{display:block;font:500 var(--t-xl)/1.15 var(--mono);letter-spacing:-.5px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis;font-variant-numeric:tabular-nums}
.stat b i{font:500 var(--t-sm) var(--mono);font-style:normal;letter-spacing:0;color:var(--ink3);margin-inline-start:6px}
.bytes{font:500 var(--t-lg) var(--mono);font-variant-numeric:tabular-nums}
/* Arabic: letter-spacing breaks letter joining, and the mono face has no Arabic glyphs */
[dir=rtl] .lab,[dir=rtl] .kick,[dir=rtl] .tag,[dir=rtl] .navg h6,[dir=rtl] .panel>h3,[dir=rtl] .tbl th,[dir=rtl] .stat small,[dir=rtl] .brand small,[dir=rtl] .chipbtn,[dir=rtl] .dtt small{letter-spacing:0;font-family:var(--sans);text-transform:none}
/* ===== toasts ===== */
.toast{--tc:var(--info);position:fixed;bottom:22px;inset-inline-start:284px;z-index:300;display:none;align-items:stretch;min-width:260px;max-width:440px;background:var(--ink);color:var(--bg);overflow:hidden;animation:tin .18s ease-out}
.toast.ok{--tc:var(--ok)}.toast.bad{--tc:var(--bad)}.toast.warn{--tc:var(--warn)}
.toast .ti{flex:none;width:38px;display:grid;place-items:center;font:700 var(--t-lg) var(--mono);background:var(--tc);color:#fff}
.toast .tm{flex:1;padding:11px 14px;font-size:var(--t-sm);line-height:1.55}
.toast .tx{flex:none;background:none;border:0;color:inherit;opacity:.55;padding:0 13px;cursor:pointer;font-size:var(--t-xl);line-height:1}.toast .tx:hover{opacity:1}
.toast .tbar{position:absolute;inset-inline:0;bottom:0;height:2px;background:var(--tc);transform-origin:left;animation:tbar 3.6s linear forwards}
[dir=rtl] .toast .tbar{transform-origin:right}
@keyframes tin{from{opacity:0;transform:translateY(8px)}}@keyframes tbar{to{transform:scaleX(0)}}
@media(max-width:980px){.toast{inset-inline-start:216px}}
/* ===== confirm dialog ===== */
.dlg{position:fixed;inset:0;z-index:400;display:none;align-items:center;justify-content:center;padding:20px;background:rgba(10,9,6,.58)}
.dlg.on{display:flex;animation:dfade .14s ease-out}
.dbox{--dc:var(--ac);position:relative;width:100%;max-width:460px;background:var(--bg);border:1px solid var(--ink);box-shadow:6px 6px 0 var(--line2);animation:dpop .16s ease-out}
[dir=rtl] .dbox{box-shadow:-6px 6px 0 var(--line2)}
.dbox::before{content:'';position:absolute;inset-inline:0;top:-1px;height:4px;background:var(--dc)}
.dbox.warn{--dc:var(--warn)}.dbox.danger{--dc:var(--bad)}.dbox.info{--dc:var(--info)}
.dhead{display:flex;gap:14px;align-items:flex-start;padding:28px 24px 6px}
.dico{flex:none;width:38px;height:38px;border:1.5px solid var(--dc);color:var(--dc);display:grid;place-items:center;font:700 var(--t-lg) var(--mono)}
.dtt{min-width:0}.dtt small{display:block;font:500 var(--t-xs) var(--mono);letter-spacing:.14em;text-transform:uppercase;color:var(--dc);margin-bottom:5px}
.dtt h4{font-size:18px;line-height:1.35;letter-spacing:-.3px;font-weight:700}
.dmsg{padding:4px 24px 0;padding-inline-start:76px;color:var(--ink2);font-size:var(--t-md);line-height:1.65}
.dft{display:flex;gap:10px;justify-content:flex-end;padding:24px}
.btn.dng.fill{background:var(--bad);border-color:var(--bad);color:#fff}.btn.dng.fill:hover{filter:brightness(1.1);background:var(--bad)}
.dft .btn:focus-visible{outline:2px solid var(--ac);outline-offset:2px}
@keyframes dfade{from{opacity:0}}@keyframes dpop{from{opacity:0;transform:translateY(10px) scale(.98)}}
@media(prefers-reduced-motion:reduce){.dlg.on,.dbox,.toast,.toast .tbar{animation:none}}
/* ===== speed test (fast.com layout) ===== */
.fast{background:var(--sf);border:1px solid var(--line);padding:clamp(28px,5vw,56px) 24px 18px;text-align:center;font-family:'Helvetica Neue',Helvetica,Arial,var(--sans)}
.fast .fl{font-size:clamp(16px,2vw,21px);color:var(--ink2);margin-bottom:4px}
.fast .fn{display:flex;justify-content:center;align-items:baseline;gap:14px;direction:ltr;line-height:1}
.fast .fn b{font-weight:700;letter-spacing:-.045em;font-size:clamp(110px,21vw,232px);color:var(--ink3);transition:color .45s;font-variant-numeric:tabular-nums}
.fast .fn b.d3{font-size:clamp(90px,17vw,188px)}.fast .fn b.d4{font-size:clamp(72px,13vw,148px)}
.fast .fn.ok b{color:var(--ink)}
.fast .fu{font-size:clamp(20px,3vw,34px);font-weight:500;color:var(--ink2)}
.fast .fmsg{min-height:24px;margin-top:10px;font-size:var(--t-md);color:var(--bad)}.fast .fmsg.w{color:var(--warn)}
.fast .fact{display:flex;justify-content:center;align-items:center;gap:12px;margin-top:22px;min-height:44px}
.fast .fbtn{font:600 15px 'Helvetica Neue',Helvetica,Arial,var(--sans);border:1px solid var(--line2);background:transparent;color:var(--ink);border-radius:999px;padding:10px 24px;cursor:pointer;transition:.12s}
.fast .fbtn:hover{border-color:var(--ink);background:var(--sf2)}.fast .fbtn:disabled{opacity:.5;cursor:default}
.fast .fcirc{width:44px;height:44px;border-radius:50%;border:1px solid var(--line2);background:transparent;color:var(--ink);display:grid;place-items:center;cursor:pointer;transition:.12s}
.fast .fcirc:hover{border-color:var(--ink);background:var(--sf2)}.fast .fcirc svg{width:19px;height:19px}
.fast .fm{display:none;margin:34px auto 0;max-width:760px;text-align:start;border-top:1px solid var(--line);padding-top:26px;grid-template-columns:repeat(2,minmax(0,1fr));gap:26px 40px}
.fast .fm.on{display:grid}
.fast .fc h5{font:600 var(--t-xs) var(--sans);letter-spacing:.1em;text-transform:uppercase;color:var(--ink3);margin-bottom:12px}
[dir=rtl] .fast .fc h5{letter-spacing:0;text-transform:none}
.fast .fr{display:flex;align-items:baseline;gap:10px;margin-bottom:8px;min-width:0}
.fast .fr em{font-style:normal;font-size:var(--t-sm);color:var(--ink2);min-width:74px}
.fast .fr b{font-size:var(--t-xl);font-weight:700;direction:ltr;font-variant-numeric:tabular-nums}.fast .fr b i{font-style:normal;font-size:var(--t-sm);font-weight:500;color:var(--ink3);margin-inline-start:5px}
.fast .fr span{font-size:var(--t-md);color:var(--ink);word-break:break-word}
.fast .fc.w2{grid-column:1/-1}
.fast .fft{margin-top:34px;padding-top:12px;display:flex;justify-content:flex-end}
.fast .flink{background:none;border:0;color:var(--ink2);font:500 var(--t-sm) var(--sans);cursor:pointer;display:inline-flex;gap:7px;align-items:center}.fast .flink:hover{color:var(--ink)}
.fast .fs{margin:26px auto 0;max-width:620px;text-align:start;border:1px solid var(--line);background:var(--bg);padding:20px 22px}
.fast .fs h4{font-size:var(--t-lg);margin-bottom:14px}
.fast .fs .u{display:flex;gap:26px;flex-wrap:wrap;padding-bottom:14px;margin-bottom:14px;border-bottom:1px solid var(--line);font-size:var(--t-sm);color:var(--ink2)}.fast .fs .u b{color:var(--ink);font-family:var(--mono);font-weight:500;margin-inline-start:6px}
.fast .fs .g{display:grid;grid-template-columns:1fr auto auto;gap:10px 12px;align-items:center;margin-bottom:12px;font-size:var(--t-md)}
.fast .fs .g label{display:flex;gap:8px;align-items:center;font-size:var(--t-sm);color:var(--ink2)}
.fast .fs .g .inp{width:78px;padding:7px 9px;text-align:center;font-size:var(--t-md)}
.fast .fs .ck{display:flex;gap:10px;align-items:center;margin:10px 0;font-size:var(--t-md);cursor:pointer}.fast .fs .ck input{width:16px;height:16px;accent-color:var(--ac)}
.fast .fs .ba{display:flex;gap:10px;justify-content:flex-end;margin-top:18px}
@keyframes fsp{to{transform:rotate(360deg)}}.fast .busy svg{animation:fsp .9s linear infinite}
@media(max-width:700px){.fast .fm{grid-template-columns:1fr}.fast .fs .g{grid-template-columns:1fr 1fr}.fast .fs .g>span{grid-column:1/-1}}
</style>
</head>
<body>
<div class="shell">
  <aside class="rail"><div class="brand"><svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" class="logo" viewBox="0 0 1500 262.5" role="img" aria-label="JUPITEROX"><defs><filter id="sfInv" x="0" y="0" width="100%" height="100%"><feColorMatrix type="matrix" values="-1 0 0 0 1  0 -1 0 0 1  0 0 -1 0 1  0 0 0 1 0" color-interpolation-filters="sRGB"/></filter><filter x="0%" y="0%" width="100%" height="100%" id="814545b15b"><feColorMatrix values="0 0 0 0 1 0 0 0 0 1 0 0 0 0 1 0 0 0 1 0" color-interpolation-filters="sRGB"/></filter><filter x="0%" y="0%" width="100%" height="100%" id="e3749ad00f"><feColorMatrix values="0 0 0 0 1 0 0 0 0 1 0 0 0 0 1 0.2126 0.7152 0.0722 0 0" color-interpolation-filters="sRGB"/></filter><clipPath id="7683c0de67"><path d="M 1.4 0 L 1498.6 0 L 1498.6 262 L 1.4 262 Z M 1.4 0 " clip-rule="nonzero"/></clipPath><clipPath id="afd6c10b0c"><rect x="0" width="1232" y="0" height="178"/></clipPath><clipPath id="eaa4790449"><path d="M 929.3 144 L 1364 144 L 1364 258 L 929.3 258 Z M 929.3 144 " clip-rule="nonzero"/></clipPath><mask maskUnits="userSpaceOnUse" id="cdb153ba74"><g filter="url(#814545b15b)"><g filter="url(#e3749ad00f)" transform="matrix(0.4672, 0, 0, 0.4675, 929.307, 143.8781)"><image x="0" y="0" width="931" xlink:href="data:image/png;base64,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" height="245" preserveAspectRatio="xMidYMid meet"/></g></g></mask><clipPath id="366bc19911"><path d="M 1057.6 3.6 L 1208.8 3.6 L 1208.8 154.1 L 1057.6 154.1 Z M 1057.6 3.6 " clip-rule="nonzero"/></clipPath><clipPath id="5c76a5e8b2"><path d="M 1106 63 L 1208.8 63 L 1208.8 92 L 1106 92 Z M 1106 63 " clip-rule="nonzero"/></clipPath><clipPath id="929c62ca32"><path d="M 1094 133 L 1143 133 L 1143 154.1 L 1094 154.1 Z M 1094 133 " clip-rule="nonzero"/></clipPath><clipPath id="00e7a6bfd3"><path d="M 1113 3.6 L 1154 3.6 L 1154 26 L 1113 26 Z M 1113 3.6 " clip-rule="nonzero"/></clipPath><clipPath id="f3fc72ecf8"><path d="M 1057.6 78 L 1062 78 L 1062 86 L 1057.6 86 Z M 1057.6 78 " clip-rule="nonzero"/></clipPath></defs><g clip-path="url(#7683c0de67)"></g><g transform="matrix(1, 0, 0, 1, 134, 4)"><g clip-path="url(#afd6c10b0c)"><g fill="currentColor" fill-opacity="1"><g transform="translate(0.929019, 124.728349)"><g><path d="M 33.4 -79.1 L 33.4 -96.9 L 127.4 -96.9 L 127.4 -40.4 C 127.4 -26.8 122.2 -16.6 111.9 -10.0 C 101.6 -3.3 85.9 0 64.8 0 C 42.7 0 26.9 -5.5 17.3 -16.5 C 14.5 -19.6 12.5 -22.8 11.2 -26.0 C 9.9 -29.1 9.1 -32.0 8.8 -34.6 C 8.5 -37.2 8.3 -39.3 8.3 -40.8 L 26.2 -40.8 C 26.2 -40.6 26.2 -39.7 26.3 -38.3 C 26.4 -37.0 26.8 -35.4 27.4 -33.5 C 28.1 -31.7 29.2 -29.8 30.9 -28.0 C 37.1 -21.2 48.4 -17.9 64.8 -17.9 C 73.7 -17.9 81.1 -18.4 86.7 -19.5 C 92.4 -20.5 96.8 -21.9 100.0 -23.7 C 103.1 -25.4 105.3 -27.3 106.7 -29.3 C 108.0 -31.3 108.8 -33.3 109.1 -35.2 C 109.4 -37.2 109.5 -39.0 109.5 -40.4 L 109.5 -79.1 Z M 33.4 -79.1 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(136.745467, 124.728349)"><g><path d="M 139 -96.9 L 139 -57.9 C 139.1 -55.6 139.0 -52.7 138.9 -49.4 C 138.7 -46.0 138.2 -42.4 137.4 -38.5 C 136.6 -34.6 135.3 -30.7 133.3 -26.7 C 131.4 -22.75 128.7 -19.0 125.3 -15.5 C 115.1 -5.2 99.7 0 79.3 0 L 68.0 0 C 47.7 0 32.4 -5.2 22.2 -15.5 C 18.6 -19.0 15.9 -22.75 14.0 -26.7 C 12.2 -30.7 10.8 -34.6 10.0 -38.5 C 9.1 -42.4 8.6 -46.0 8.5 -49.4 C 8.4 -52.7 8.3 -55.6 8.3 -57.9 L 8.3 -96.9 L 26.2 -96.9 L 26.2 -57.9 C 26.2 -55.2 26.3 -52.1 26.5 -48.6 C 26.7 -45.1 27.5 -41.5 28.7 -37.9 C 29.9 -34.3 31.9 -31.1 34.75 -28.1 C 41.5 -21.3 52.6 -17.9 68.0 -17.9 L 79.3 -17.9 C 94.7 -17.9 105.8 -21.3 112.6 -28.1 C 115.5 -31.1 117.6 -34.3 118.8 -37.9 C 120.0 -41.5 120.7 -45.1 120.9 -48.6 C 121.2 -52.1 121.3 -55.2 121.3 -57.9 L 121.3 -96.9 Z M 139 -96.9 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(284.19146, 124.728349)"><g><path d="M 75.6 -96.9 C 79.7 -96.9 84.4 -96.8 89.7 -96.6 C 95.1 -96.5 100.5 -95.9 106.0 -95.0 C 111.6 -94.1 116.7 -92.5 121.4 -90.4 C 126.1 -88.3 129.9 -85.3 132.8 -81.5 C 135.6 -77.6 137.1 -72.7 137.1 -66.6 C 137.1 -59.4 135.5 -53.6 132.4 -49.2 C 129.2 -44.8 124.9 -41.5 119.3 -39.25 C 113.7 -37.0 107.3 -35.5 100.0 -34.7 C 92.7 -33.9 84.9 -33.5 76.7 -33.4 L 26.2 -33.4 L 26.2 0 L 8.3 0 L 8.3 -96.9 Z M 71.2 -51.2 C 81.0 -51.2 89.1 -51.5 95.2 -52.1 C 101.3 -52.7 106.1 -53.5 109.4 -54.5 C 112.8 -55.6 115.2 -56.7 116.5 -58.1 C 117.8 -59.4 118.6 -60.8 118.9 -62.3 C 119.1 -63.8 119.2 -65.2 119.2 -66.6 C 119.2 -69.1 118.1 -71.1 116.0 -72.7 C 113.8 -74.3 110.9 -75.5 107.4 -76.4 C 103.9 -77.2 100.2 -77.9 96.2 -78.2 C 92.25 -78.6 88.4 -78.8 84.8 -78.9 C 81.1 -79.0 78.1 -79.1 75.6 -79.1 L 26.2 -79.1 L 26.2 -51.2 Z M 71.2 -51.2 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(429.699199, 124.728349)"><g><path d="M 26.2 0 L 8.3 0 L 8.3 -96.9 L 26.2 -96.9 Z M 26.2 0 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(464.172489, 124.728349)"><g><path d="M 8.3 -79.1 L 8.3 -96.9 L 148.1 -96.9 L 148.1 -79.1 L 87.2 -79.1 L 87.2 0 L 69.4 0 L 69.4 -79.1 Z M 8.3 -79.1 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(620.617524, 124.728349)"><g><path d="M 8.3 0 L 8.3 -96.8 L 141.1 -96.8 L 141.1 -78.9 L 26.2 -78.9 L 26.2 -62.4 L 113.0 -62.4 L 113.0 -44.6 L 26.2 -44.6 L 26.2 -17.9 L 141.1 -17.9 L 141.1 0 Z M 8.3 0 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(770.001751, 124.728349)"><g><path d="M 141.1 -66.6 C 141.1 -59.1 139.3 -53.2 135.8 -48.7 C 132.3 -44.3 127.5 -41.0 121.4 -38.8 C 115.3 -36.7 108.3 -35.2 100.4 -34.3 L 143.9 0 L 114.9 0 L 72.7 -33.4 L 26.2 -33.4 L 26.2 0 L 8.3 0 L 8.3 -96.9 L 77.0 -96.9 C 80.4 -96.9 84.3 -96.8 88.8 -96.7 C 93.3 -96.6 97.9 -96.2 102.7 -95.7 C 107.5 -95.2 112.2 -94.4 116.8 -93.1 C 121.4 -91.9 125.5 -90.1 129.1 -87.9 C 132.8 -85.7 135.7 -82.9 137.8 -79.4 C 140.0 -75.9 141.1 -71.7 141.1 -66.6 Z M 71.2 -51.2 C 81.0 -51.2 89.1 -51.5 95.2 -52.1 C 101.3 -52.7 106.1 -53.5 109.4 -54.5 C 112.8 -55.6 115.2 -56.7 116.5 -58.1 C 117.8 -59.4 118.6 -60.8 118.9 -62.3 C 119.1 -63.8 119.2 -65.2 119.2 -66.6 C 119.2 -69.1 118.1 -71.1 116.0 -72.7 C 113.8 -74.3 110.9 -75.5 107.4 -76.4 C 103.9 -77.2 100.2 -77.9 96.2 -78.2 C 92.25 -78.6 88.4 -78.8 84.8 -78.9 C 81.1 -79.0 78.1 -79.1 75.6 -79.1 L 26.2 -79.1 L 26.2 -51.2 Z M 71.2 -51.2 "/></g></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(922.164059, 124.728349)"></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(961.067652, 124.728349)"></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(999.971244, 124.728349)"></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(1038.874837, 124.728349)"></g></g><g fill="#f5873a" fill-opacity="1"><g transform="translate(1077.785495, 124.728349)"><g><path d="M 142.2 -96.9 L 89.9 -49.7 L 144.8 0 L 118.2 0 L 76.6 -37.7 L 34.9 0 L 8.3 0 L 63.3 -49.7 L 11.1 -96.9 L 37.7 -96.9 L 76.6 -61.75 L 115.5 -96.9 Z M 142.2 -96.9 "/></g></g></g></g></g><g clip-path="url(#eaa4790449)"><g mask="url(#cdb153ba74)"><g class="sig" transform="matrix(0.4672, 0, 0, 0.4675, 929.307, 143.8781)"><image x="0" y="0" width="931" xlink:href="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAA6MAAAD1CAIAAAAqO7Q8AAAABmJLR0QA/wD/AP+gvaeTAAACrklEQVR4nO3BMQEAAADCoPVPbQdvoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPgMcogAAbqQ1mcAAAAASUVORK5CYII=" height="245" preserveAspectRatio="xMidYMid meet"/></g></g></g><g clip-path="url(#366bc19911)"><path fill="#252f33" d="M 1207.5 67.1 C 1207.6 65.9 1207.6 64.7 1207.0 63.7 C 1206.8 63.3 1206.7 62.9 1206.5 62.5 C 1206.2 57.1 1203.8 52.3 1201.8 47.4 C 1200.6 45.4 1200.2 43.1 1198.3 41.5 C 1198.3 41.3 1198.3 41.2 1198.3 41.0 C 1196.3 36.2 1192.8 32.6 1189.6 28.7 C 1187.5 26.7 1185.7 24.5 1183.1 23.0 C 1181.0 20.25 1178.1 18.5 1175.3 16.6 C 1165.0 9.6 1153.8 5.1 1141.2 4.3 C 1135.1 3.4 1129.0 3.4 1122.9 4.6 C 1122.5 4.6 1122.2 4.7 1121.8 4.8 C 1121.0 4.8 1120.3 4.8 1119.5 4.9 C 1107.2 7.3 1096.1 12.3 1086.5 20.3 C 1080.2 25.6 1074.4 31.5 1070.2 38.6 C 1069.2 39.3 1069.0 40.5 1068.4 41.5 C 1067.4 42.9 1066.6 44.4 1066.0 46.1 C 1062.9 52.0 1060.5 58.1 1059.6 64.8 C 1059.0 65.9 1059.1 67.1 1059.1 68.3 C 1058.2 71.6 1058.5 75.0 1058.0 78.3 C 1057.8 80.6 1057.5 82.9 1058.6 85.2 C 1058.5 87.4 1058.2 89.6 1059.0 91.7 C 1059.3 92.8 1059.5 94.0 1059.8 95.1 C 1060.0 95.7 1060.2 96.3 1060.4 96.9 C 1060.5 98.1 1060.75 99.4 1061.4 100.5 C 1062.5 104.5 1063.9 108.5 1066.0 112.1 C 1066.4 112.9 1066.8 113.6 1067.2 114.4 C 1068.2 116.4 1069.2 118.5 1070.8 120.2 C 1077.2 130.2 1085.4 138.3 1095.9 144.0 C 1098.6 145.4 1101.25 146.8 1103.9 148.2 C 1104.8 148.5 1105.6 148.7 1106.4 149.0 C 1116.9 153.2 1127.7 154.8 1138.9 153.8 C 1141.9 154.0 1144.7 152.9 1147.7 152.9 C 1150.6 152.7 1153.3 151.5 1156.1 150.6 C 1165.5 147.6 1174.1 143.2 1181.5 136.6 C 1185.1 134.0 1188.2 130.8 1190.9 127.3 C 1192.4 126.2 1193.1 124.4 1194.3 123.1 C 1194.8 122.3 1195.3 121.5 1195.9 120.7 C 1197.3 118.7 1198.8 116.8 1199.5 114.3 C 1201.9 110.8 1203.7 106.9 1204.7 102.7 C 1204.8 102.6 1204.9 102.4 1204.8 102.2 C 1206.0 99.8 1206.6 97.2 1206.9 94.6 C 1207.2 93.6 1206.9 92.5 1207.6 91.6 C 1207.8 91.4 1208.1 91.1 1208.1 90.9 C 1208.5 83.0 1209.2 75.0 1207.5 67.1 Z M 1104.1 63.6 C 1104.1 63.6 1104.0 63.6 1104.0 63.6 C 1104.0 63.6 1104.0 63.6 1104.0 63.6 C 1104.1 63.6 1104.1 63.6 1104.1 63.6 Z M 1140.1 48.0 C 1140.1 48.0 1140.0 48.1 1140.0 48.1 C 1140.0 48.1 1140.0 48.0 1140.0 48.0 C 1140.0 48.0 1140.1 48.0 1140.1 48.0 C 1140.1 48.0 1140.1 48.0 1140.1 48.0 C 1140.1 48.0 1140.1 48.0 1140.1 48.0 Z M 1106.9 81.1 C 1106.9 81.1 1106.9 81.1 1106.9 81.1 C 1106.9 81.1 1106.9 81.1 1106.9 81.1 C 1106.9 81.1 1106.9 81.1 1106.9 81.1 Z M 1110.2 46.6 C 1110.3 46.7 1110.3 46.7 1110.4 46.8 C 1110.3 46.8 1110.3 46.8 1110.2 46.8 C 1110.2 46.7 1110.2 46.7 1110.2 46.6 Z M 1157.4 92.5 C 1157.3 92.4 1157.3 92.3 1157.3 92.2 C 1157.4 92.2 1157.5 92.2 1157.7 92.2 C 1157.6 92.3 1157.5 92.4 1157.4 92.5 Z M 1151.9 41.5 C 1151.8 41.5 1151.8 41.5 1151.7 41.5 C 1151.8 41.5 1151.8 41.5 1151.9 41.4 C 1151.9 41.5 1151.9 41.5 1151.9 41.5 Z M 1136.7 32 C 1136.6 32.0 1136.5 32.0 1136.4 32.0 C 1136.5 32.0 1136.7 31.9 1136.8 31.9 C 1136.8 31.9 1136.7 32.0 1136.7 32 Z M 1095.7 41.4 C 1095.75 41.4 1095.8 41.5 1095.8 41.6 C 1095.7 41.6 1095.7 41.6 1095.6 41.6 C 1095.6 41.5 1095.7 41.4 1095.7 41.4 Z M 1072.0 91.1 C 1072.0 91.2 1072.0 91.2 1072.0 91.2 C 1072.0 91.2 1072.0 91.2 1071.9 91.1 C 1072.0 91.1 1072.0 91.1 1072.0 91.1 Z M 1100.5 120.8 C 1100.5 120.8 1100.5 120.8 1100.5 120.8 C 1100.5 120.8 1100.5 120.8 1100.4 120.8 C 1100.5 120.8 1100.5 120.8 1100.5 120.8 Z M 1100.5 120.8 " fill-opacity="1" fill-rule="nonzero"/></g><g clip-path="url(#5c76a5e8b2)"><path fill="#fceeab" d="M 1207.5 67.1 C 1209.2 75.0 1208.5 83.0 1208.1 90.9 C 1208.1 91.1 1207.8 91.4 1207.6 91.6 C 1207.3 91.5 1207.1 91.3 1206.9 91.0 C 1205.5 89.5 1203.6 89.6 1201.8 89.6 C 1196.4 89.4 1191.1 90.0 1185.8 89.2 C 1181.7 88.6 1177.4 88.6 1173.7 86.6 C 1170.6 84.9 1167.5 86.1 1164.3 85.6 C 1160.4 85.0 1156.5 84.3 1152.6 83.75 C 1149.7 83.3 1147.1 82.2 1144.5 80.8 C 1137.5 77.2 1130.0 76.9 1122.4 77.5 C 1119.0 77.8 1115.7 78.6 1112.4 79.0 C 1111.9 79.0 1111.4 79.0 1110.9 79.0 C 1107.0 78.8 1106.4 77.9 1108.3 74.5 C 1109.4 72.5 1110.0 70.7 1108.1 69.0 C 1107.7 68.7 1107.5 68.2 1107.3 67.8 C 1105.8 64.8 1106.4 63.7 1109.6 63.5 C 1110.2 63.4 1110.8 63.4 1111.4 63.4 C 1117.6 63.9 1123.7 65.2 1129.7 66.6 C 1135.7 68.0 1141.6 68.9 1147.8 67.6 C 1152.5 66.5 1157.4 66.8 1162.3 66.8 C 1171.5 66.8 1180.7 67.1 1189.9 66.7 C 1190.6 66.6 1191.2 66.8 1191.9 66.9 C 1195.9 66.8 1200.0 67.0 1204.0 66.4 C 1205.2 66.2 1206.5 66.2 1207.5 67.1 Z M 1207.5 67.1 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#f36612" d="M 1204.8 102.2 C 1204.9 102.4 1204.8 102.6 1204.7 102.7 C 1203.9 103.4 1202.9 103.5 1202.0 103.6 C 1190.8 103.9 1179.7 104.9 1168.6 104.8 C 1157.6 104.7 1146.7 104.8 1135.7 104.8 C 1133.6 104.8 1131.5 105.1 1129.4 105.4 C 1126.4 105.9 1124.4 107.3 1123.4 110.1 C 1118.4 115.0 1112.4 116.6 1105.7 115.4 C 1102.0 114.7 1098.3 113.8 1094.7 112.7 C 1094.4 112.6 1094.1 112.5 1093.9 112.3 C 1092.1 110.4 1089.9 108.8 1088.5 106.4 C 1087.9 105.2 1087.3 103.9 1089.3 103.3 C 1091.1 102.8 1089.4 101.2 1090.3 100.4 C 1088.3 97.7 1085.4 97.0 1082.5 97.0 C 1076.4 97.0 1070.3 97.3 1064.2 98.1 C 1062.8 98.3 1061.3 98.5 1060.4 96.9 C 1060.2 96.3 1060.0 95.7 1059.8 95.1 C 1062.2 93.7 1065.0 93.8 1067.6 93.7 C 1071.6 93.6 1075.5 93.8 1079.4 93.3 C 1078.0 92.2 1076.3 92.7 1074.7 92.4 C 1073.7 92.2 1072.0 92.9 1072.0 90.8 C 1074.1 89.7 1076.4 90.3 1078.6 90.2 C 1084.1 90.0 1089.7 90.0 1094.7 87.4 C 1097.7 86.4 1100.2 84.3 1103.4 83.4 C 1111.9 81.0 1119.4 82.0 1125.7 88.7 C 1126.5 89.5 1127.5 90.2 1128.5 90.8 C 1129.8 91.6 1131.3 91.3 1132.7 91.3 C 1139.7 91.4 1146.7 91.3 1153.7 91.4 C 1155.0 91.4 1157.2 90.9 1157.4 92.6 C 1157.6 94.1 1155.5 94.2 1154.1 94.2 C 1153.4 94.3 1153.0 94.8 1152.5 95.3 C 1151.8 95.8 1151.0 95.9 1150.2 95.9 C 1144.3 95.8 1138.3 96.2 1132.4 95.7 C 1128.2 95.3 1124.8 93.5 1121.7 90.5 C 1115.7 84.6 1106.3 84.1 1100.0 89.3 C 1104.6 86.7 1109.5 86.0 1114.6 87.1 C 1119.9 88.2 1123.5 91.7 1125.4 96.6 C 1126.0 98.2 1126.4 98.8 1128.1 98.5 C 1130.3 98.2 1132.6 98.3 1134.8 98.7 C 1141.0 99.4 1147.1 99.5 1153.4 99.1 C 1160.0 98.6 1166.7 98.3 1173.4 99.7 C 1178.2 100.8 1183.0 99.7 1187.8 99.2 C 1190.4 98.9 1192.8 98.8 1195.3 99.7 C 1197.5 100.4 1199.9 99.8 1202.2 100.1 C 1203.5 100.3 1205.2 100.0 1204.8 102.2 Z M 1204.8 102.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#ee914e" d="M 1141.2 4.3 C 1153.8 5.1 1165.0 9.6 1175.3 16.6 C 1178.1 18.5 1181.0 20.2 1183.1 23.0 C 1182.9 24.7 1181.5 24.8 1180.3 24.9 C 1173.25 25.2 1166.3 27.1 1159.2 26.3 C 1156.9 26.1 1155.4 27.5 1153.7 28.5 C 1150.8 28.2 1148.2 28.9 1145.6 30.2 C 1143.9 31.0 1142.1 31.3 1140.0 31.2 C 1137.9 31.2 1135.8 32.3 1133.9 33.0 C 1128.9 34.8 1124.1 33.75 1119.3 33.3 C 1117.4 33.2 1115.6 32.9 1114.0 34.0 C 1113.4 34.4 1112.7 34.4 1112.0 34.4 C 1106.6 34.3 1101.2 33.6 1095.9 35.6 C 1095.3 35.8 1094.6 35.7 1094.0 35.4 C 1091.6 32.6 1091.8 29.1 1091.3 25.9 C 1091.0 24.3 1092.7 23.8 1093.9 24.0 C 1097.8 24.8 1101.8 23.4 1105.7 24.8 C 1107.5 25.4 1109.5 25.2 1111.3 24.1 C 1112.7 23.2 1114.1 24.0 1115.5 24.3 C 1120.9 23.9 1126.4 24.5 1131.8 24.4 C 1132.6 24.4 1133.4 24.5 1134.1 24.2 C 1139.4 22.1 1145.0 21.6 1150.5 20.5 C 1151.2 20.4 1152.3 20.5 1152.4 19.6 C 1152.6 18.8 1151.7 18.3 1151.0 17.9 C 1147.3 15.5 1144.7 12.0 1141.7 8.8 C 1140.6 7.6 1139.3 6.1 1141.2 4.3 Z M 1141.2 4.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#c96127" d="M 1190.9 127.3 C 1188.2 130.8 1185.1 134.0 1181.5 136.6 C 1177.0 135.7 1172.6 135.0 1168.3 137.6 C 1165.8 139.1 1163.3 138.9 1160.9 137.4 C 1156.0 134.3 1150.8 134.0 1145.1 135.2 C 1140.2 136.2 1135.2 136.8 1130.2 137.2 C 1127 137.5 1124.0 136.7 1121.1 135.5 C 1115.8 133.8 1111.8 130.1 1107.3 127.0 C 1106.8 126.6 1106.5 126.1 1107.2 125.6 C 1114.4 123.8 1121.8 123.0 1129.1 122.0 C 1130.2 121.8 1131.2 122.3 1132.1 122.8 C 1132.4 122.9 1132.7 123.0 1133.0 123.1 C 1138.8 125.6 1144.5 124.1 1150.2 122.4 C 1153.0 121.6 1155.9 120.9 1158.9 120.4 C 1162.1 121.4 1165.4 121.0 1168.7 121.1 C 1169.9 121.1 1171.2 121.1 1172.4 121.1 C 1173.2 121.1 1174.1 121.0 1174.6 121.6 C 1178.5 125.2 1183.5 124.9 1188.25 125.7 C 1189.3 125.9 1190.7 125.6 1190.9 127.3 Z M 1190.9 127.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#cc662d" d="M 1115.6 25.2 C 1114.0 25.2 1112.5 23.5 1110.6 25.6 C 1109.6 26.6 1106.7 26.2 1104.7 25.5 C 1102.7 24.9 1100.9 24.5 1098.8 25.2 C 1097.2 25.7 1095.6 25.0 1094.0 24.7 C 1092.7 24.5 1091.5 24.7 1091.9 26.5 C 1092.6 29.4 1093.3 32.2 1094.1 35.1 C 1092.9 37.4 1090.5 37.1 1088.4 37.7 C 1085.8 37.9 1083.2 37.8 1080.6 37.8 C 1078.1 37.7 1075.6 37.9 1073.2 38.8 C 1072.2 39.2 1071.1 39.5 1070.2 38.6 C 1074.4 31.5 1080.2 25.6 1086.5 20.3 C 1096.1 12.3 1107.2 7.3 1119.5 4.9 C 1120.3 4.8 1121.0 4.8 1121.8 4.8 C 1122.2 4.7 1122.6 4.5 1122.9 4.6 C 1123.7 4.7 1124.9 4.2 1125.1 5.4 C 1125.4 6.4 1124.8 7.2 1124.0 7.8 C 1123.4 8.2 1122.7 8.2 1121.9 8.5 C 1122.5 10.3 1123.5 11.8 1124.6 13.2 C 1125.3 14.1 1126.4 15.0 1125.7 16.3 C 1125.0 17.5 1123.7 17.3 1122.6 17.25 C 1120.4 17.2 1118.3 17.5 1116.3 18.2 C 1115.1 18.7 1114.8 19.2 1115.4 20.4 C 1116.2 21.9 1116.9 23.5 1115.6 25.2 Z M 1115.6 25.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#dbb580" d="M 1095.3 88.2 C 1090.1 90.8 1084.5 90.9 1079.0 91.0 C 1075.5 88.6 1071.7 89.2 1068.1 90.3 C 1066.7 90.8 1065.4 91.3 1064.0 91.3 C 1062.3 91.2 1060.6 91.4 1059.0 91.7 C 1058.2 89.6 1058.5 87.3 1058.6 85.2 C 1061.8 82.6 1059.5 80.5 1058.0 78.3 C 1058.5 75.0 1058.2 71.6 1059.1 68.3 C 1059.6 67.9 1060.1 67.6 1060.7 67.7 C 1065.3 68.6 1069.0 66.2 1073.0 64.6 C 1075.4 63.6 1077.6 62.1 1080.4 62.7 C 1081.3 63.2 1081.5 64.1 1081.7 64.9 C 1083.5 72.3 1088.2 78.2 1092.3 84.4 C 1093.1 85.5 1094.3 86.2 1095.4 87.0 C 1095.6 87.4 1095.6 87.8 1095.3 88.2 Z M 1095.3 88.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#a63a0f" d="M 1120.9 134.7 C 1126.1 136.8 1131.3 136.6 1136.7 135.5 C 1141.3 134.5 1146.0 134.3 1150.7 133.5 C 1154.4 132.9 1157.6 134.4 1160.5 136.3 C 1164.0 138.7 1167.2 137.7 1170.3 135.9 C 1173.9 133.7 1177.4 135.5 1181.0 135.6 C 1181.2 135.7 1181.3 136.3 1181.5 136.6 C 1174.1 143.2 1165.5 147.6 1156.1 150.6 C 1153.3 151.5 1150.6 152.7 1147.6 152.9 C 1144.7 152.9 1141.9 154.0 1138.9 153.8 C 1138.1 153.3 1136.5 154.3 1136.2 152.7 C 1136.0 151.3 1137.0 150.6 1137.9 149.9 C 1139.0 149.0 1141.1 148.6 1140.6 146.9 C 1140.1 145.3 1137.9 146.4 1136.8 145.9 C 1133.3 144.4 1128.8 145.3 1126.1 141.4 C 1125.0 139.8 1122.7 139.4 1121.4 137.7 C 1120.6 136.8 1119.6 136.1 1120.1 134.7 C 1120.4 134.5 1120.6 134.5 1120.9 134.7 Z M 1120.9 134.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa7c1b" d="M 1080.6 63.0 C 1077.5 63.3 1074.7 64.6 1071.9 66.0 C 1067.8 67.9 1063.75 69.6 1059.1 68.3 C 1059.1 67.1 1059.0 65.9 1059.6 64.8 C 1062.1 63.6 1065.0 63.7 1067.4 62.7 C 1067.3 62.7 1066.9 62.8 1066.5 62.8 C 1065.6 62.9 1064.5 62.9 1064.5 61.8 C 1064.4 60.7 1065.6 60.6 1066.4 60.6 C 1070.0 60.6 1073.5 60.5 1077.0 59.4 C 1077.6 59.2 1078.8 59.3 1078.6 58.6 C 1078.0 55.6 1081.2 52.8 1079.0 49.7 C 1078.3 48.7 1078.6 47.4 1079.6 46.5 C 1085.3 45.8 1091.1 45.3 1096.9 45.3 C 1100.3 45.3 1103.6 45.4 1107.0 45.4 C 1108.2 45.4 1109.4 45.3 1110.3 46.2 C 1110.2 48.0 1108.7 47.4 1107.8 47.6 C 1104.8 47.9 1101.9 47.2 1099.0 47.0 C 1099.9 47.2 1101.0 46.8 1101.8 47.4 C 1104.2 48.9 1107.0 48.8 1109.7 48.9 C 1110.9 49.0 1112.3 49.0 1112.9 50.4 C 1113.4 51.9 1112.4 52.9 1111.5 54.0 C 1110.7 55.0 1108.6 55.4 1109.1 56.9 C 1109.6 58.2 1111.5 57.6 1112.8 57.9 C 1116.8 58.8 1120.9 58.6 1124.9 59.4 C 1126.1 59.6 1127.4 59.8 1128.3 60.7 C 1129.5 61.9 1130.3 63.2 1128.6 64.6 C 1126.7 65.2 1125.0 64.5 1123.2 64.1 C 1116.4 62.6 1109.6 63.0 1102.8 63.5 C 1102.5 63.5 1102.2 63.5 1101.8 63.4 C 1096.8 62.2 1091.7 62.7 1086.6 63.1 C 1084.6 63.4 1082.6 63.6 1080.6 63.0 Z M 1080.6 63.0 " fill-opacity="1" fill-rule="nonzero"/><g clip-path="url(#929c62ca32)"><path fill="#8b2a08" d="M 1120.2 134.7 C 1120.3 135.8 1121.1 136.4 1121.8 137.1 C 1123.9 139.5 1127.0 140.5 1129.0 143.0 C 1129.8 144.1 1131.5 143.8 1132.8 144.1 C 1135.4 144.7 1138.2 144.6 1140.8 145.7 C 1142.5 146.5 1142.4 147.4 1141.1 148.5 C 1140.4 149.1 1139.6 149.7 1138.8 150.2 C 1137.9 150.8 1136.7 151.2 1136.7 152.4 C 1136.7 153.9 1138.4 153.0 1138.9 153.8 C 1127.7 154.8 1116.9 153.2 1106.4 149.0 C 1105.6 148.7 1104.8 148.5 1103.9 148.2 C 1101.25 146.8 1098.6 145.4 1095.9 144.0 C 1096.0 143.1 1096.8 142.5 1095.6 141.4 C 1093.2 139.1 1094.9 135.3 1098.2 134.6 C 1100.1 134.2 1102.0 134.2 1103.9 134.4 C 1106.2 134.7 1108.5 134.6 1110.8 134.2 C 1114.0 133.7 1117.2 133.75 1120.2 134.7 Z M 1120.2 134.7 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#faa125" d="M 1122.6 110.25 C 1123.8 104.1 1128.9 104.1 1133.4 104.0 C 1148.5 103.7 1163.6 104.0 1178.7 103.8 C 1187.3 103.6 1196.0 102.6 1204.7 102.7 C 1203.7 106.9 1201.9 110.8 1199.5 114.3 C 1199.1 114.5 1199.6 114.4 1199.2 114.5 C 1194.0 116.5 1188.6 115.9 1183.25 115.2 C 1182.9 115.2 1182.7 114.8 1182.5 114.4 C 1182.6 113.0 1183.7 113.0 1184.6 113.0 C 1188.5 112.8 1192.3 112.0 1194.7 112.2 C 1180.9 111.9 1165.6 110.3 1150.3 110.6 C 1144.9 110.7 1139.5 111.6 1134.6 114.1 C 1134.5 114.2 1134.3 114.3 1134.2 114.4 C 1134.0 114.5 1133.7 114.6 1133.4 114.6 C 1131.4 113.7 1130.1 112.1 1128.8 110.4 C 1127.6 108.8 1126.3 108.4 1124.8 109.9 C 1124.5 110.2 1124.1 110.4 1123.7 110.6 C 1123.3 110.7 1122.9 110.6 1122.6 110.25 Z M 1122.6 110.25 " fill-opacity="1" fill-rule="nonzero"/><g clip-path="url(#00e7a6bfd3)"><path fill="#d97033" d="M 1115.6 25.2 C 1115.8 23.2 1115.5 21.4 1114.1 19.8 C 1113.2 18.7 1113.5 18.0 1115.1 17.6 C 1117.9 17.0 1120.6 16.2 1123.6 16.5 C 1124.2 16.6 1125.0 16.7 1125.3 15.8 C 1125.6 15.2 1124.9 14.9 1124.6 14.4 C 1123.7 13.2 1122.7 12.1 1122.2 10.8 C 1121.8 9.7 1118.2 6.9 1123.3 7.5 C 1124.2 7.6 1124.9 6.2 1124.6 5.5 C 1124.2 4.2 1122.7 5.2 1121.8 4.8 C 1128.2 3.4 1134.7 3.3 1141.2 4.3 C 1140.3 6.5 1141.7 7.8 1142.9 9.1 C 1146.0 12.3 1148.8 15.8 1152.6 18.1 C 1153.4 18.6 1154.2 19.0 1153.9 20.1 C 1153.5 21.2 1152.6 21.0 1151.7 21.2 C 1146.0 22.3 1140.1 22.7 1134.6 24.9 C 1133.2 25.5 1131.5 25.2 1130.0 25.2 C 1125.2 25.3 1120.4 25.2 1115.6 25.2 Z M 1115.6 25.2 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#ac4f20" d="M 1120.2 134.7 C 1115.4 134.3 1110.6 135.5 1105.8 135.3 C 1102.9 135.1 1100.0 135.1 1097.1 135.4 C 1096.7 135.5 1096.25 135.5 1096.0 135.75 C 1094.5 137.1 1095.9 138.0 1096.7 138.9 C 1095.7 139.8 1093.9 140.7 1096.9 141.2 C 1097.7 141.4 1098.5 141.9 1098.4 142.7 C 1098.2 144.2 1096.4 142.9 1095.8 144.0 C 1085.4 138.25 1077.2 130.2 1070.8 120.2 C 1072.1 119.0 1073.7 119.3 1075.2 119.5 C 1077.3 119.7 1079.4 120.1 1081.4 120.6 C 1083.5 121.1 1085.7 121.3 1087.7 120.7 C 1091.7 119.5 1095.7 119.8 1099.7 120.1 C 1101.9 122.3 1105.0 123.5 1106.8 126.0 C 1109.8 127.1 1111.7 129.6 1114.4 131.1 C 1116.5 132.3 1118.5 133.8 1120.9 134.7 C 1120.7 134.7 1120.5 134.7 1120.2 134.7 Z M 1120.2 134.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fce095" d="M 1133.1 114.3 C 1133.3 114.4 1133.5 114.4 1133.6 114.4 C 1136.2 116.4 1139.0 116.7 1142.1 116.0 C 1149.5 114.1 1156.7 115.4 1164.0 116.6 C 1166.1 116.9 1168.3 117.2 1170.4 116.9 C 1176.1 116.2 1181.5 116.9 1186.8 119.1 C 1188.6 119.8 1190.6 119.9 1192.6 119.9 C 1193.7 119.9 1194.9 119.8 1195.9 120.7 C 1195.3 121.5 1194.8 122.3 1194.3 123.1 C 1192.1 122.8 1189.9 122.6 1187.7 122.8 C 1182.2 123.4 1176.8 121.7 1171.4 121.6 C 1170.5 121.6 1169.5 121.4 1168.6 121.9 C 1165.3 121.5 1161.7 123.2 1158.6 120.8 C 1157.4 120.5 1156.3 120.0 1155.3 119.1 C 1153.4 117.2 1151.7 117.1 1149.8 119.0 C 1144.9 123.8 1138.9 124.5 1132.5 123.6 L 1132.5 123.6 C 1131.1 122.1 1129.5 121.7 1127.3 122.1 C 1125.7 122.4 1123.8 122.3 1122.2 121.7 C 1118.2 120.0 1114.0 120.3 1109.9 120.7 C 1106.9 121.1 1103.9 121.25 1100.9 120.7 C 1098.4 120 1096.6 118.6 1096.3 115.8 C 1097.4 114.5 1098.7 114.9 1100.1 115.0 C 1103.1 115.2 1106.2 115.7 1109.2 115.9 C 1115.0 116.2 1119.9 114.7 1123.7 110.2 C 1123.9 110.0 1124.1 109.8 1124.3 109.6 C 1125.9 108.9 1126.9 110.1 1127.8 110.9 C 1129.5 112.2 1131.2 113.4 1133.1 114.3 Z M 1133.1 114.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcf0c9" d="M 1189.6 28.7 C 1192.8 32.6 1196.3 36.2 1198.3 41.0 C 1196.9 42.1 1195.3 42.0 1193.8 41.7 C 1189.7 40.9 1185.7 41.2 1181.8 42.4 C 1180.7 42.8 1179.5 42.9 1178.3 42.9 C 1177.2 43.0 1176.1 43.1 1175.0 43.4 C 1172.7 43.5 1170.5 43.6 1168.3 43.8 C 1167.9 43.7 1167.5 43.5 1167.2 43.1 C 1166.9 41.2 1166.5 40.0 1164.2 41.5 C 1162.5 42.7 1160.4 42.1 1158.4 42.4 C 1156.1 42.9 1153.9 42.9 1151.8 41.75 C 1152.4 38.9 1154.8 39.4 1156.7 39.2 C 1157.8 39.0 1159.0 39.6 1160.2 39.4 C 1160.7 39.4 1161.4 39.3 1161.6 38.7 C 1161.9 38.0 1161.3 37.7 1160.9 37.3 C 1159.0 35.3 1158.1 33.0 1159.3 30.2 C 1160.4 29.6 1161.7 29.4 1162.6 30.1 C 1165.3 32.4 1168.4 31.7 1171.4 31.3 C 1177.5 30.5 1183.6 30.2 1189.6 28.7 Z M 1189.6 28.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d95913" d="M 1090.6 100.4 C 1090.4 101.5 1090.8 102.6 1091.3 103.6 C 1087.8 104.1 1087.9 104.1 1089.8 107.0 C 1091.0 108.9 1093.2 109.8 1094.1 111.9 C 1093.1 113.0 1091.8 112.9 1090.6 112.9 C 1086.8 112.8 1083.1 113.3 1079.3 113.8 C 1074.7 114.4 1070.2 114.1 1066.0 112.1 C 1063.9 108.5 1062.5 104.5 1061.4 100.5 C 1060.9 99.4 1061.5 98.9 1062.5 98.7 C 1063.2 98.6 1063.9 98.6 1064.5 98.9 C 1070.3 101.7 1076.2 99.9 1082.1 99.7 C 1084.9 99.6 1087.9 98.8 1090.6 100.4 Z M 1090.6 100.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fc871f" d="M 1152.3 95.1 C 1151.6 93.9 1152.0 93.4 1153.4 93.4 C 1154.6 93.3 1156.0 93.8 1157.7 92.2 C 1154.6 92.2 1152.1 92.2 1149.6 92.2 C 1143.4 92.2 1137.1 92.2 1130.8 92.2 C 1129.7 92.2 1128.5 92.4 1127.8 91.0 C 1128.3 89.2 1129.9 89.4 1131.25 89.0 C 1139.2 89.2 1147.1 88.5 1155.0 88.4 C 1156.8 88.3 1158.5 88.3 1160.2 89.0 C 1164.3 90.7 1168.6 90.6 1173 90.7 C 1183.1 91.0 1193.1 89.8 1203.2 90.1 C 1204.7 90.2 1206.3 89.8 1207.5 91.2 C 1207.5 91.3 1207.5 91.5 1207.6 91.6 C 1206.9 92.5 1207.2 93.6 1206.9 94.6 C 1206.2 96.1 1204.7 96.0 1203.4 96.0 C 1197.4 96.2 1191.5 96.6 1185.5 97.1 C 1180.1 97.6 1174.7 96.2 1169.3 96.6 C 1164.4 97.1 1159.5 96.5 1154.7 96.0 C 1153.8 95.9 1152.9 95.8 1152.3 95.1 Z M 1152.3 95.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#faa324" d="M 1152.3 95.1 C 1155.6 95.2 1159.0 95.9 1162.2 96.0 C 1166.4 96.1 1170.8 95.3 1174.9 95.8 C 1181.2 96.6 1187.3 96.0 1193.4 95.6 C 1197.9 95.3 1202.5 95.6 1206.9 94.6 C 1206.6 97.2 1206.0 99.8 1204.8 102.2 C 1204.5 100.7 1203.3 101.0 1202.3 100.9 C 1199.2 100.7 1196.1 100.9 1192.9 100.0 C 1189.8 99.25 1186.2 100.2 1182.9 100.6 C 1179.1 101.1 1175.4 101.1 1171.7 100.4 C 1165.0 99.2 1158.4 99.7 1151.7 100.1 C 1145.8 100.5 1140.0 100.6 1134.2 99.2 C 1134.25 97.2 1135.8 97.3 1137.1 97.3 C 1140.0 97.2 1142.8 97.0 1145.7 96.7 C 1147.3 96.5 1148.7 96.1 1150.0 95.1 C 1150.7 95.1 1151.5 95.1 1152.3 95.1 Z M 1152.3 95.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fab248" d="M 1195.9 120.7 C 1191.7 120.8 1187.9 120.5 1183.8 118.8 C 1180.7 117.5 1176.8 116.9 1173.1 117.6 C 1168.0 118.5 1163.0 117.5 1158.1 116.6 C 1152.3 115.5 1146.7 115.9 1141.0 117.0 C 1136.6 117.9 1135.4 117.4 1133.6 114.4 C 1133.6 114.4 1133.7 114.2 1133.7 114.2 C 1140.9 111.4 1148.4 110.7 1155.9 111.3 C 1162.8 111.8 1169.6 112.25 1176.4 112.3 C 1178.7 112.3 1180.9 112.5 1182.6 114.3 C 1183.6 115.0 1184.7 115.0 1185.9 114.9 C 1190.4 114.8 1195.0 115.0 1199.5 114.3 C 1198.8 116.8 1197.3 118.7 1195.9 120.7 Z M 1195.9 120.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#de5c14" d="M 1079.5 47.4 C 1079.4 47.5 1079.25 47.8 1079.3 47.9 C 1082.5 51.5 1078.6 55.3 1079.7 58.9 C 1080.2 60.4 1078.9 60.0 1078.1 60.2 C 1073.8 61.6 1069.3 61.3 1064.9 61.7 C 1066.6 62.7 1068.6 61.2 1070.7 62.6 C 1066.8 63.5 1063.5 65.2 1059.6 64.8 C 1060.5 58.1 1062.9 52.0 1066.0 46.1 C 1067.0 45.75 1068.0 45.5 1069.0 46.1 C 1071.5 47.0 1074.2 46.6 1076.8 46.4 C 1077.9 46.3 1078.9 46.1 1079.5 47.4 Z M 1079.5 47.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fdcd5b" d="M 1201.8 47.4 C 1203.8 52.3 1206.2 57.1 1206.5 62.5 C 1201.0 62.2 1195.6 63.4 1190.1 62.5 C 1187.3 61.0 1186.6 58.3 1185.9 55.6 C 1188.6 53.8 1190.2 51.6 1188.9 48.1 C 1188.8 47.9 1189.1 47.7 1189.4 47.5 C 1191.8 46.8 1194.2 47.0 1196.6 47.3 C 1198.3 47.5 1200.0 47.6 1201.8 47.4 Z M 1201.8 47.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f6a863" d="M 1189.6 28.7 C 1189.3 30.3 1188.0 30.4 1186.7 30.5 C 1180.0 30.9 1173.3 31.9 1166.6 33.0 C 1165.4 33.2 1164.7 32.4 1164.1 31.9 C 1162.7 30.5 1161.2 30.1 1159.3 30.6 C 1156.2 32.4 1153.6 31.4 1153.4 28.2 C 1155.3 25.5 1157.7 24.9 1160.8 25.7 C 1162.2 26.1 1164.0 26.1 1165.4 25.7 C 1170.2 24.2 1175.2 25.1 1180.0 24.1 C 1181.1 23.9 1182.3 23.9 1183.1 23.0 C 1185.7 24.5 1187.5 26.7 1189.6 28.7 Z M 1189.6 28.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#dba86e" d="M 1096.4 116.1 C 1097.7 117.6 1098.7 119.3 1100.5 120.2 C 1100.7 120.4 1100.6 120.6 1100.5 120.8 C 1096.0 121.0 1091.5 120.3 1087.0 121.8 C 1084.5 122.7 1081.7 121.6 1079.1 121.0 C 1076.4 120.3 1073.6 120.2 1070.8 120.2 C 1069.2 118.5 1068.2 116.4 1067.2 114.4 C 1071.4 113.6 1075.7 114.3 1079.8 114.8 C 1084.9 115.4 1089.8 114.5 1094.8 114.6 C 1095.8 114.6 1096.3 115.1 1096.4 116.1 Z M 1096.4 116.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#e4761c" d="M 1090.6 100.4 C 1084.5 100.3 1078.4 100.7 1072.4 101.5 C 1069.3 101.9 1066.5 100.3 1063.5 99.6 C 1062.4 99.3 1061.6 99.1 1061.4 100.5 C 1060.75 99.4 1060.5 98.1 1060.4 96.9 C 1064.1 98.1 1067.7 96.6 1071.4 96.5 C 1078.1 96.5 1084.9 94.6 1090.9 99.1 C 1091.4 99.4 1092.0 99.6 1092.1 100.3 C 1091.6 100.9 1091.1 100.2 1090.6 100.4 Z M 1090.6 100.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fde5a0" d="M 1189.1 47.8 C 1191.3 52.0 1190.5 54.0 1186.1 55.5 C 1185.4 55.8 1184.8 55.5 1184.5 55.1 C 1181.5 51.2 1178.9 47.1 1177.9 42.2 C 1181.6 42.2 1185.1 40.1 1188.8 40.4 C 1192.0 40.6 1195.1 41.3 1198.3 41.0 C 1198.3 41.2 1198.3 41.4 1198.3 41.5 C 1195.9 43.1 1193.1 42.2 1190.5 42.8 C 1187.4 43.4 1187.3 43.2 1188.7 46.2 C 1188.9 46.7 1189.2 47.2 1189.1 47.8 Z M 1189.1 47.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#e9bb7f" d="M 1070.2 38.6 C 1071.9 39.1 1073 37.7 1074.5 37.4 C 1079.3 36.5 1084.1 36.8 1088.8 36.9 C 1090.3 38.1 1092.3 38.1 1093.9 39.0 C 1094.9 39.6 1097.1 40.1 1095.2 42.1 C 1090.1 42.75 1085.0 42.5 1079.9 42.2 C 1078.0 41.7 1076.1 42.4 1074.2 42.6 C 1072.2 43.0 1070.0 43.5 1068.4 41.5 C 1069.0 40.5 1069.2 39.3 1070.2 38.6 Z M 1070.2 38.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fd8135" d="M 1189.1 47.8 C 1188.0 46.3 1185.9 44.5 1186.4 43.0 C 1186.9 41.2 1189.6 42.5 1191.2 42.0 C 1193.5 41.2 1195.9 41.8 1198.3 41.5 C 1200.2 43.1 1200.6 45.4 1201.8 47.4 C 1201.2 49.3 1199.6 48.6 1198.6 48.4 C 1195.4 47.8 1192.2 48.1 1189.1 47.8 Z M 1189.1 47.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d28446" d="M 1095.3 114.9 C 1091.3 115.8 1087.2 116.2 1083.1 116.0 C 1078.7 115.8 1074.3 114.6 1069.9 115.3 C 1068.9 115.5 1068.1 114.6 1067.2 114.4 C 1066.8 113.6 1066.4 112.9 1066.0 112.1 C 1067.0 112.0 1068.1 112.1 1069.1 112.3 C 1072.9 113.2 1076.7 113.6 1080.5 112.7 C 1085.0 111.6 1089.5 112.1 1094.1 111.9 C 1094.1 111.9 1094.1 112.1 1094.1 112.1 C 1095.2 112.7 1096.0 113.5 1095.3 114.9 Z M 1095.3 114.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#eba159" d="M 1168.6 121.9 C 1172.5 121.1 1176.4 121.3 1180.4 121.9 C 1184.0 122.4 1187.8 121.9 1191.5 121.9 C 1192.5 121.9 1194.0 121.3 1194.3 123.1 C 1193.1 124.4 1192.4 126.2 1190.9 127.3 C 1190.2 126.4 1189.1 126.5 1188.2 126.6 C 1184.1 127.1 1180.5 124.2 1176.4 124.8 C 1176.1 124.8 1175.7 124.6 1175.6 124.5 C 1174.5 120.2 1171.0 122.6 1168.6 121.9 Z M 1168.6 121.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#df3805" d="M 1059.0 91.7 C 1060.0 89.0 1062.2 91.2 1063.7 90.5 C 1065.1 90.9 1066.5 90.8 1067.9 90.4 C 1069.3 90.1 1070.8 89.9 1071.9 91.1 C 1073.6 92.1 1075.5 91.4 1077.3 91.6 C 1078.1 91.7 1078.9 91.6 1079.6 91.7 C 1080.7 91.9 1081.4 92.8 1081.4 93.7 C 1081.4 94.7 1080.2 94.5 1079.5 94.5 C 1077.0 94.6 1074.4 94.7 1071.9 94.5 C 1067.8 94.3 1063.8 95.0 1059.8 95.1 C 1059.5 94.0 1059.3 92.8 1059.0 91.7 Z M 1059.0 91.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d52f05" d="M 1068.4 41.5 C 1070.4 42.4 1072.5 42.2 1074.6 41.7 C 1076.2 41.4 1077.9 40.4 1079.6 41.4 C 1080.5 43.4 1082.0 44.3 1084.2 44.2 C 1084.8 44.1 1085.5 44.2 1086.2 44.5 C 1086.7 44.7 1087.3 45 1087.2 45.7 C 1087.1 46.4 1086.5 46.5 1085.9 46.5 C 1080.5 46.3 1075.1 47.0 1069.8 46.7 C 1069.3 46.7 1068.8 46.5 1068.4 46.2 C 1067.6 45.9 1066.8 46.9 1066.0 46.1 C 1066.6 44.4 1067.3 42.9 1068.4 41.5 Z M 1068.4 41.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcdf83" d="M 1207.5 67.1 C 1202.3 67.3 1197.1 68.0 1191.9 67.7 C 1191.2 66.9 1190.8 66.0 1191.5 65.0 C 1191.6 64.8 1191.7 64.6 1191.9 64.6 C 1196.9 63.9 1201.9 63.4 1207.0 63.7 C 1207.6 64.7 1207.6 65.9 1207.5 67.1 Z M 1207.5 67.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcba45" d="M 1207.0 63.7 C 1203.4 64.5 1199.8 64.9 1196.2 64.9 C 1194.6 64.9 1192.9 64.4 1191.4 65.5 C 1191.3 65.4 1191.2 65.4 1191.1 65.3 C 1190.5 64.3 1189.7 63.4 1189.4 62.3 C 1189.5 62.1 1189.6 62.0 1189.6 61.9 C 1194.1 61.7 1198.7 62.4 1203.2 61.4 C 1204.4 61.1 1205.6 61.4 1206.5 62.5 C 1206.7 62.9 1206.8 63.3 1207.0 63.7 Z M 1207.0 63.7 " fill-opacity="1" fill-rule="nonzero"/><g clip-path="url(#f3fc72ecf8)"><path fill="#e14514" d="M 1058.0 78.3 C 1058.5 78.6 1058.9 78.9 1059.4 79.3 C 1062.3 82.0 1062.1 83.3 1058.6 85.2 C 1057.5 82.9 1057.8 80.6 1058.0 78.3 Z M 1058.0 78.3 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#fbe286" d="M 1207.5 91.2 C 1197.4 90.6 1187.3 91.7 1177.3 91.6 C 1171.1 91.6 1164.9 91.9 1158.9 89.6 C 1155.9 88.5 1152.3 89.1 1149.1 89.4 C 1143.0 90.1 1136.9 89.7 1130.8 89.9 C 1127.9 88.6 1126.2 85.8 1123.1 84.8 C 1118.6 83.2 1114.3 81.6 1109.5 81.9 C 1108.7 82.0 1107.8 81.9 1107 81.4 C 1106.5 79.9 1107.8 79.7 1108.6 79.2 C 1109.7 78.6 1111.0 78.7 1112.1 78.2 C 1117.8 77.25 1123.5 76.2 1129.4 76.5 C 1135.6 76.9 1141.8 77.7 1147.2 81.4 C 1149.6 83.1 1152.8 82.9 1155.6 83.4 C 1158.8 84.0 1162.1 84.3 1165.3 84.8 C 1166.7 85.1 1167.8 85.2 1169.2 84.5 C 1171.3 83.4 1172.9 85.6 1174.7 86.1 C 1179.8 87.8 1185.0 88.4 1190.2 88.7 C 1194.6 88.9 1199.0 88.6 1203.3 88.8 C 1205 88.8 1207.2 88.5 1207.5 91.2 Z M 1207.5 91.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f8dba4" d="M 1112.1 78.2 C 1110.5 79.4 1108.3 79.6 1106.9 81.1 C 1106.6 81.3 1106.4 81.3 1106.2 81.2 C 1105.8 80.9 1105.7 80.1 1105.2 80.4 C 1104.8 80.8 1105.4 81.5 1105.3 82.1 C 1105.0 82.7 1104.5 83.2 1103.9 83.4 C 1100.8 84.1 1098.4 86.5 1095.2 87.0 C 1094.2 87.6 1093.6 87.0 1093.0 86.25 C 1087.7 79.1 1082.2 72.2 1080.6 63.0 C 1082.5 62.2 1084.5 62.7 1086.5 62.4 C 1091.75 62.3 1097.0 62.2 1102.2 63.1 C 1102.4 63.1 1102.6 63.1 1102.8 63.1 C 1103.3 62.7 1103.8 62.8 1104.1 63.4 C 1104.0 63.9 1103.4 64.0 1103.4 64.2 C 1103.3 64.8 1103.9 64.5 1104.1 64.5 C 1105.4 64.8 1105.8 63.3 1106.9 63.2 C 1108.3 63.4 1110.1 62.2 1111.0 64.2 C 1109.75 64.5 1107.9 63.5 1107.3 64.8 C 1106.8 66.0 1107.6 67.8 1108.7 68.6 C 1111.5 70.7 1110.2 72.8 1109.1 74.8 C 1107.3 78.3 1107.2 78.2 1111.3 78.2 C 1111.6 78.2 1111.8 78.2 1112.1 78.2 Z M 1112.1 78.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcba45" d="M 1104.1 63.6 C 1103.7 63.4 1103.2 63.3 1102.8 63.1 C 1105.8 61.7 1109.1 62.4 1112.3 62.2 C 1117.7 61.9 1123.1 63.1 1128.4 64.25 C 1129.9 64.3 1131.4 64.1 1132.6 64.8 C 1136.9 67.1 1141.2 66.1 1145.4 64.7 C 1154.5 65.1 1163.5 64.4 1172.6 64.5 C 1177.5 64.5 1182.4 64.5 1187.4 64.5 C 1188.7 64.5 1190.1 64.3 1191.2 65.3 C 1191.2 65.3 1191.4 65.5 1191.4 65.5 C 1191.7 66.2 1192.1 66.9 1191.9 67.7 C 1190.1 67.1 1188.25 67.8 1186.4 67.8 C 1176.2 67.6 1166.0 68.0 1155.7 67.5 C 1151.7 67.3 1147.6 68.1 1143.7 69.0 C 1140.5 69.8 1137.6 69.1 1134.6 68.5 C 1127.5 67.1 1120.4 65.7 1113.3 64.3 C 1112.6 64.1 1111.8 64.2 1111.0 64.2 C 1109.5 63.25 1107.9 63.8 1106.3 63.7 C 1105.5 64.2 1104.8 64.4 1104.1 63.6 Z M 1104.1 63.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa9345" d="M 1149.4 76.4 C 1150.8 76.4 1152.4 76.6 1152.6 78.2 C 1152.7 79.7 1151.2 80.0 1149.8 80.0 C 1148.6 79.9 1147.1 80.2 1147.1 78.3 C 1147 76.7 1148.1 76.4 1149.4 76.4 Z M 1149.4 76.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d10709" d="M 1107.4 111.5 C 1103.1 110.3 1099.5 108.5 1098.7 103.5 C 1097.8 98.2 1099.3 95.8 1104.6 94.0 C 1106.3 93.2 1107.8 93.9 1109.1 95.0 C 1112.7 98.0 1114.5 101.9 1114.0 106.7 C 1113.6 110.0 1110.9 111.9 1107.4 111.5 Z M 1107.4 111.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa871b" d="M 1150.0 95.1 C 1149.4 96.9 1148.2 97.4 1146.3 97.5 C 1143.0 97.7 1139.7 98.2 1136.3 98.0 C 1135.4 98.0 1134.7 98.3 1134.2 99.2 C 1131.5 99.5 1128.6 98.5 1126.0 100.0 C 1125.2 100.4 1125.1 99.7 1125.0 99.1 C 1123.1 91.1 1117.5 87.0 1109.4 87.4 C 1106.0 87.6 1103.0 88.6 1100.2 90.3 C 1099.6 90.6 1098.8 91.4 1098.1 90.6 C 1097.4 89.6 1098.5 89.2 1099.0 88.75 C 1100.8 87.2 1102.7 85.9 1105.1 85.6 C 1111.7 84.5 1118.0 84.9 1122.9 90.5 C 1126.2 94.2 1130.6 95.0 1135.2 95.1 C 1140.1 95.2 1145.0 95.1 1150.0 95.1 Z M 1150.0 95.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#e42706" d="M 1107.4 111.5 C 1111.4 111.1 1113.1 109.0 1113.3 105.1 C 1113.6 100.3 1108.6 93.4 1104.6 94.0 C 1106.5 92.7 1108.6 93.2 1110.4 94.1 C 1117.3 97.5 1120.2 104.9 1114.5 111.1 C 1112.2 113.7 1109.8 112.1 1107.4 111.5 Z M 1107.4 111.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#faa943" d="M 1106.3 81.2 C 1106.5 81.2 1106.7 81.2 1106.9 81.1 C 1113.4 80.4 1119.4 82.3 1125.3 84.8 C 1127.7 85.9 1129.1 88.0 1130.8 89.9 C 1129.8 90.2 1128.6 90.2 1127.8 91.0 C 1126.4 91.1 1125.9 89.9 1125.1 89.1 C 1119.4 83.1 1112.5 82.0 1104.6 83.9 C 1101.2 84.7 1098.4 86.7 1095.3 88.2 C 1095.2 87.8 1095.2 87.4 1095.2 87.0 C 1098.4 84.9 1102.1 84.0 1105.2 81.8 C 1105.4 81.3 1105.8 81.2 1106.3 81.2 Z M 1106.3 81.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f6b75d" d="M 1095.3 114.9 C 1094.9 114.0 1094.5 113.0 1094.1 112.1 C 1097.3 112.0 1100.2 113.1 1103.1 114.0 C 1110.4 116.2 1116.7 114.5 1122.6 110.25 C 1123.0 110.2 1123.3 110.2 1123.7 110.2 C 1121.7 115.2 1117.4 116.3 1112.7 116.7 C 1108.3 117.0 1103.9 116.3 1099.5 115.7 C 1098.4 115.5 1097.4 115.6 1096.4 116.1 C 1096.0 115.7 1095.7 115.3 1095.3 114.9 Z M 1095.3 114.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#dc9150" d="M 1071.9 91.1 C 1069.2 90.7 1066.4 91.5 1063.7 90.5 C 1067.9 89.6 1072.0 88.0 1076.4 88.7 C 1078.0 88.9 1079.0 89.2 1079.0 91.0 C 1076.6 91.0 1074.3 91.1 1071.9 91.1 Z M 1071.9 91.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f4b770" d="M 1092.7 103.7 C 1093.7 103.8 1094.7 103.9 1095.7 104.2 C 1096.2 104.4 1096.6 105.1 1096.3 105.6 C 1095.9 106.4 1095.4 105.9 1094.9 105.6 C 1094.2 105.0 1093.5 104.3 1092.7 103.7 Z M 1092.7 103.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fbe2a8" d="M 1095.8 41.5 C 1095.0 40.0 1093.7 39.5 1092.1 39.1 C 1090.8 38.8 1089.0 39.0 1088.8 36.9 C 1090.6 36.4 1092.5 36.3 1094.1 35.1 C 1100.2 33.2 1106.4 33.0 1112.7 33.6 C 1114.2 33.8 1114.6 31.6 1116.5 32.1 C 1119.1 32.7 1121.9 32.6 1124.6 33.0 C 1127.2 33.5 1129.7 33.6 1132.2 32.5 C 1133.4 31.9 1134.7 31.2 1136.1 31.9 C 1136.3 32.0 1136.6 32.1 1136.7 32 C 1140.0 28.6 1145.3 31.2 1148.8 28.0 C 1149.9 27.0 1151.9 27.2 1153.4 28.2 C 1154.4 31.3 1156.9 31.0 1159.3 30.6 C 1159.6 33.2 1159.3 36.0 1162.5 37.4 C 1164.0 38.1 1163.3 39.1 1162.3 39.7 C 1161.1 40.5 1159.7 40.6 1158.4 40.2 C 1155.9 39.3 1153.7 40.0 1151.7 41.5 C 1150.6 42.7 1149.1 42.8 1147.7 42.8 C 1141.4 42.9 1135.1 43.8 1129.0 42.2 C 1120.2 40.8 1111.5 40.7 1102.7 42.0 C 1100.7 42.3 1098.7 42.5 1096.7 42.1 C 1096.3 42.0 1096.1 41.8 1095.8 41.5 Z M 1095.8 41.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#da7a3b" d="M 1100.5 120.8 C 1100.5 120.6 1100.5 120.4 1100.5 120.2 C 1105.0 120.3 1109.4 119.9 1113.8 119.6 C 1116.7 119.4 1119.6 119.5 1122.4 120.9 C 1124.0 121.7 1125.8 121.5 1127.5 121.2 C 1129.9 120.8 1131.6 121.3 1132.5 123.6 C 1128.6 121.7 1124.7 123.6 1120.8 124.0 C 1116.1 124.5 1111.5 125.3 1106.9 126.0 C 1104.7 124.3 1101.4 124.0 1100.5 120.8 Z M 1100.5 120.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#db7838" d="M 1132.5 123.6 C 1137.4 124.4 1141.8 121.9 1146.4 121.2 C 1147.5 121.0 1148.0 119.9 1148.6 119.1 C 1150.7 116.1 1153.6 116.0 1156.0 118.6 C 1156.7 119.5 1157.7 120.1 1158.6 120.8 C 1152.7 122.8 1146.6 124.4 1140.4 125.4 C 1137.6 125.8 1135.1 124.2 1132.5 123.6 Z M 1132.5 123.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa9222" d="M 1144.7 65.4 C 1139.0 68.9 1133.8 66.0 1128.4 64.25 C 1129.1 62.0 1128.2 60.6 1125.7 60.2 C 1120.7 59.6 1115.8 59.0 1110.8 58.4 C 1110.7 58.4 1110.6 58.4 1110.5 58.4 C 1109.3 58.4 1107.6 58.4 1107.3 57.3 C 1106.9 56.1 1108.5 55.2 1109.5 54.6 C 1110.5 53.9 1111.4 53.2 1112.0 52.2 C 1112.9 50.7 1112.6 49.8 1110.7 49.7 C 1108.9 49.6 1107.1 49.6 1105.3 49.6 C 1102.4 49.5 1100.8 46.0 1097.7 46.8 C 1101.9 46.8 1106.2 46.8 1110.4 46.8 C 1110.9 46.1 1111.7 45.9 1112.5 46.1 C 1117.9 47.0 1123.4 46.2 1128.8 46.7 C 1131.3 47.5 1133.8 47.0 1136.3 47.1 C 1137.4 47.2 1138.6 47.0 1139.7 47.6 C 1140.8 49.0 1139.5 49.4 1138.6 49.7 C 1136.9 50.2 1135.2 50.2 1133.4 50.1 C 1128.9 49.8 1124.3 50.0 1119.8 50.1 C 1122.5 50.2 1125.2 50.1 1127.9 50.5 C 1130.2 50.9 1132.5 51.1 1134.3 52.7 C 1135.1 53.4 1136.1 53.4 1137.1 53.2 C 1140.1 52.8 1143.3 53.1 1146.3 52.5 C 1147.0 52.3 1147.7 52.4 1148.3 52.5 C 1149.3 52.6 1150.3 52.8 1150.7 53.9 C 1151.1 54.9 1150.3 55.4 1149.8 56.1 C 1148.1 58.3 1145.6 58.9 1143.1 59.1 C 1141.1 59.2 1140.1 60.0 1139.7 61.9 C 1138.4 63.1 1136.6 62.6 1134.9 63.4 C 1137.4 63.6 1139.8 63.3 1142.1 63.9 C 1143.1 64.2 1144.3 64.2 1144.7 65.4 Z M 1144.7 65.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f3480d" d="M 1129.0 47.4 C 1122.8 47.3 1116.6 47.6 1110.4 46.8 C 1109.9 46.2 1109.2 46.2 1108.5 46.2 C 1099.3 45.9 1090.0 46.5 1080.8 46.8 C 1080.3 46.8 1079.9 47.2 1079.5 47.4 C 1076.6 46.7 1073.8 47.8 1071 47.4 C 1070.0 47.2 1068.8 47.8 1068.4 46.2 C 1074.5 46.2 1080.6 46.2 1086.7 46.2 C 1086.7 46.0 1086.7 45.7 1086.7 45.4 C 1085.6 44.75 1084.2 45.0 1083.0 45.1 C 1080.2 45.3 1079.0 44.25 1079.6 41.4 C 1085.0 41.5 1090.4 41.5 1095.8 41.5 C 1096.0 41.6 1096.1 41.7 1096.3 41.6 C 1097.2 42.1 1098.4 41.4 1099.2 42.4 C 1101.1 44.1 1103.5 43.9 1105.7 44.1 C 1123.5 45.8 1141.3 45.2 1159.1 45.3 C 1161.6 45.3 1164.1 45.6 1166.6 46.1 C 1167.1 46.2 1167.8 46.3 1167.9 47.1 C 1167.9 47.8 1167.2 47.8 1166.6 48.0 C 1166.5 48.1 1166.3 48.1 1166.1 48.1 C 1157.4 48.0 1148.7 48.7 1140.0 47.7 C 1136.3 47.3 1132.6 48.0 1129.0 47.4 Z M 1129.0 47.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcba45" d="M 1102.2 63.1 C 1097.0 63.6 1091.7 62.5 1086.5 62.4 C 1091.8 62.0 1097.1 60.9 1102.2 63.1 Z M 1102.2 63.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa7815" d="M 1182.6 114.3 C 1175.3 112.6 1167.9 113.0 1160.6 112.9 C 1158.0 112.8 1155.5 112.0 1152.9 112.0 C 1147.5 111.9 1142.3 112.6 1137.1 113.9 C 1136.0 114.2 1134.9 114.5 1133.7 114.2 C 1135.6 111.1 1139.1 111.7 1141.9 110.9 C 1149.2 108.8 1156.7 109.7 1164.1 109.8 C 1169.2 109.9 1174.3 111.2 1179.4 110.7 C 1185.4 110.2 1191.2 111.9 1197.2 111.5 C 1197.9 111.4 1199.0 111.3 1199.0 112.3 C 1199.0 113.3 1197.9 113.2 1197.1 113.2 C 1193.0 112.8 1188.9 113.7 1184.7 113.8 C 1184.0 113.8 1183.1 113.6 1182.6 114.3 Z M 1182.6 114.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f6b75d" d="M 1133.1 114.3 C 1131.1 114.7 1129.7 113.3 1128.3 112.2 C 1127.1 111.2 1126.0 110.1 1124.3 109.6 C 1126.3 107.4 1127.5 107.2 1129.0 109.6 C 1130.2 111.4 1132.2 112.4 1133.1 114.3 Z M 1133.1 114.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#eaf4c1" d="M 1196.1 109.1 C 1195.2 109.1 1194.8 108.8 1194.8 108.0 C 1194.9 107.3 1195.4 107.0 1196.0 107.1 C 1196.7 107.1 1197.1 107.5 1197.1 108.2 C 1197.1 108.9 1196.5 109.0 1196.1 109.1 Z M 1196.1 109.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fbab2f" d="M 1139.5 61.9 C 1138.7 59.4 1139.3 58.3 1142.3 58.3 C 1144.9 58.4 1147.7 58.1 1149.4 55.4 C 1149.6 54.9 1150.5 54.8 1150.2 54.0 C 1150.0 53.3 1149.2 53.2 1148.5 53.2 C 1144.8 53.5 1141.1 53.7 1137.3 54.1 C 1135.7 54.2 1134.3 54.9 1133.2 52.8 C 1132.5 51.4 1130.4 51.5 1129.0 51.4 C 1126.1 51.1 1123.2 50.4 1120.2 51.2 C 1119.1 51.5 1117.8 51.4 1117.7 50.2 C 1117.7 48.9 1119.1 49.1 1120.0 49.1 C 1125.9 49.1 1131.8 49.1 1137.6 49.1 C 1138.7 49.1 1139.6 49.0 1140.1 48.0 C 1142.1 47.3 1144.1 47.7 1146.1 47.7 C 1152.5 47.6 1159.0 47.6 1165.5 47.7 C 1167.0 47.7 1168.3 47.5 1169.6 46.7 C 1171.0 46.2 1171.4 47.3 1171.9 48.3 C 1172.5 49.6 1173.6 50.3 1174.9 49.9 C 1176.6 49.3 1175.9 47.8 1175.8 46.6 C 1175.8 45.3 1174.5 44.2 1175.0 42.7 C 1175.9 42.0 1176.9 42.0 1177.9 42.2 C 1179.8 45.6 1181.3 49.3 1183.4 52.6 C 1184.2 53.7 1184.9 54.8 1186.1 55.5 C 1187.3 57.6 1188.4 59.8 1189.6 61.9 C 1189.6 61.9 1189.5 62.0 1189.5 62.0 C 1187.4 64.0 1184.8 63.5 1182.4 63.3 C 1178.8 62.9 1175.2 62.8 1171.6 62.8 C 1170.1 62.8 1168.5 62.7 1167.3 63.9 C 1166.9 64.3 1166.5 64.4 1165.9 64.2 C 1159.0 62.5 1151.9 63.9 1144.9 63.4 C 1143.0 63.3 1141.0 63.6 1139.5 61.9 Z M 1139.5 61.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fb6c1e" d="M 1170.3 46.8 C 1169.3 48.1 1167.8 47.9 1166.3 47.9 C 1157.6 47.9 1148.8 48.0 1140.1 48.0 C 1136.4 47.6 1132.6 48.6 1129.0 47.4 C 1141.8 47.4 1154.6 47.4 1167.4 47.4 C 1167.4 47.2 1167.4 47.1 1167.4 46.9 C 1164.7 46.7 1161.9 46.3 1159.2 46.2 C 1146.0 46.2 1132.8 46.75 1119.7 46.0 C 1113.2 45.6 1106.6 45.5 1100.2 44.4 C 1098.9 44.2 1097.8 43.8 1098.7 42.1 C 1108.8 40.8 1118.9 41.2 1129.0 41.4 C 1136.6 42.9 1144.1 42.3 1151.7 41.5 C 1154.0 41.6 1156.2 42.7 1158.5 41.6 C 1160.2 42.0 1161.9 41.9 1163.5 41.7 C 1165.0 41.4 1166.3 41.6 1167.4 42.7 C 1167.6 42.9 1167.9 43.1 1168.1 43.25 C 1169.1 44.3 1170.6 45.0 1170.3 46.8 Z M 1170.3 46.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fddb81" d="M 1170.3 46.8 C 1169.6 45.6 1168.8 44.4 1168.1 43.3 C 1170.3 42.5 1172.7 42.75 1175.0 42.7 C 1175.7 44.4 1177.0 45.9 1176.8 47.8 C 1176.6 49.0 1177.5 50.6 1175.5 50.9 C 1173.8 51.0 1172.0 51.0 1171.1 48.9 C 1170.8 48.25 1171.1 47.3 1170.3 46.8 Z M 1170.3 46.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fbe2a8" d="M 1167.4 42.7 C 1164.7 42.2 1162.0 41.8 1159.3 42.3 C 1158.8 42.4 1158.7 42.0 1158.5 41.7 C 1161.0 41.5 1163.5 41.8 1165.6 39.9 C 1166 39.5 1166.6 39.4 1167.2 39.8 C 1168.4 40.7 1167.5 41.8 1167.4 42.7 Z M 1167.4 42.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fc7918" d="M 1139.5 61.9 C 1147.0 63.2 1154.5 62.2 1162.0 62.6 C 1163.4 62.6 1165.0 61.9 1166.0 63.5 C 1166.2 63.9 1166.8 63.9 1166.8 63.5 C 1167.1 61.0 1169.0 62.0 1170.2 62 C 1174.2 62.0 1178.3 61.7 1182.3 62.4 C 1184.7 62.9 1187.1 62.5 1189.5 62.0 C 1190.1 63.1 1191.7 63.7 1191.2 65.3 C 1183.0 65.4 1174.8 65.4 1166.6 65.4 C 1159.3 65.4 1152.0 66.25 1144.7 65.4 C 1142.1 64.4 1139.4 64.2 1136.6 64.3 C 1135.3 64.3 1133.9 64.5 1132.6 63.0 C 1134.9 62.25 1137.2 61.9 1139.5 61.9 Z M 1139.5 61.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fceeab" d="M 1104.1 63.6 C 1104.8 63.6 1105.6 63.7 1106.3 63.7 C 1105.2 66.7 1103.6 65.3 1101.9 64.4 C 1102.6 63.3 1103.5 63.9 1104.1 63.6 Z M 1104.1 63.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fceeab" d="M 1106.3 81.2 C 1105.9 81.4 1105.6 81.6 1105.2 81.8 C 1104.2 81.3 1103.6 80.6 1104.3 79.5 C 1104.6 79.0 1105.1 78.8 1105.6 79.0 C 1106.7 79.4 1106.1 80.4 1106.3 81.2 Z M 1106.3 81.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f3c275" d="M 1129.0 41.4 C 1118.9 42.6 1108.8 42.0 1098.7 42.1 C 1097.9 42.0 1097.0 42.3 1096.3 41.6 C 1104.6 40.8 1113.0 39.9 1121.4 40.4 C 1123.9 40.5 1126.5 40.7 1129.0 41.4 Z M 1129.0 41.4 " fill-opacity="1" fill-rule="nonzero"/></svg><small>JupiterOX / <span id="hostn"></span></small></div><nav id="nav"></nav><div class="railft" id="railft"></div></aside>
  <main class="stage" id="stage"></main>
</div>
<div class="modal" id="modal"></div>
<div class="dlg" id="dlg"></div>
<script>
const CATALOG = __CATALOG__, CATEGORIES = __CATEGORIES__, PRESETS = __PRESETS__;
const PORT = '__PORT__', TOKEN = '__TOKEN__', LEGACY = __LEGACY__, HOST = '__HOST__';
const L = {
 n_apps:['Applications','التطبيقات'], n_drivers:['Drivers','التعريفات'], n_printers:['Printers','الطابعات'], n_backup:['Backup','النسخ الاحتياطي'], n_organizer:['File organizer','منظّم الملفات'], n_cleaner:['System cleaner','منظّف النظام'],
 n_device:['Device health','صحة الجهاز'], n_upgrade:['Upgrade readiness','جاهزية الترقية'], n_forensic:['Forensic audit','الفحص الجنائي'], n_netreset:['Network reset','إعادة ضبط الشبكة'], n_license:['Licensing','التراخيص'],
 g_deploy:['Deploy','التجهيز'], g_data:['Data','البيانات'], g_diag:['Diagnose','التشخيص'], g_net:['Network','الشبكة'], g_lic:['Licensing','التراخيص'],
 d_apps:['Pick programs and generate one silent installer for them.','اختر البرامج وولّد مثبّتاً صامتاً واحداً لها.'],
 d_drivers:['Detect the Windows version, find missing drivers and install them.','اكتشف نسخة الويندوز وابحث عن التعريفات الناقصة وثبّتها.'],
 d_printers:['Find printers on the network and add them to this PC.','ابحث عن الطابعات في الشبكة وأضفها لهذا الجهاز.'],
 d_backup:['Copy or compress folders, files and whole partitions at maximum speed.','انسخ أو اضغط المجلدات والملفات والبارتيشن كاملاً بأقصى سرعة.'],
 d_organizer:['Sort a messy folder into categories. Preview first, undo anytime.','رتّب مجلداً مبعثراً إلى فئات. معاينة أولاً وتراجع في أي وقت.'],
 d_cleaner:['Scan what can be removed, choose it, then reclaim the space.','افحص ما يمكن حذفه واختره ثم استرد المساحة.'],
 d_device:['Battery, disks, SMART, event logs and system state in one report.','البطارية والأقراص وSMART وسجلات الأحداث وحالة النظام في تقرير واحد.'],
 d_upgrade:['What can be upgraded (RAM, storage, CPU) and Windows 11 readiness.','ما الذي يمكن ترقيته (الرام والتخزين والمعالج) وجاهزية ويندوز 11.'],
 d_forensic:['Recent files, deleted files, sign-ins, USB history, startup items and threats.','الملفات الأخيرة والمحذوفة وتسجيلات الدخول وسجل USB والتشغيل التلقائي والتهديدات.'],
 d_netreset:['Repair network problems: Winsock, TCP/IP, DHCP, DNS, proxy.','إصلاح مشاكل الشبكة: Winsock وTCP/IP وDHCP وDNS والبروكسي.'],
 d_license:['Read the Windows and Office activation state and activate with your own keys or KMS server.','اقرأ حالة تفعيل ويندوز وأوفيس وفعّل بمفاتيحك أو خادم KMS الخاص بك.'],
 loading:['Loading...','جاري التحميل...'], refresh:['Refresh','تحديث'], close:['Close','إغلاق'], cancel:['Cancel','إلغاء'], add:['Add','إضافة'], browse:['Browse','استعراض'], run:['Run','تشغيل'], back:['Back','رجوع'], again:['Run again','تشغيل مرة أخرى'],
 search:['Search programs...','ابحث عن البرامج...'], selected:['selected','محدد'], generate:['Generate installer','توليد المثبّت'], clear:['Clear','مسح'], essential:['Essential','أساسي'], recommended:['Recommended','موصى به'], none:['Nothing selected','لا يوجد تحديد'], all:['All','الكل'], presets:['Presets','مجموعات'], noapps:['No programs match.','لا توجد نتائج.'],
 gen_ready:['Installer ready','المثبّت جاهز'], gen_run:['Run now','تشغيل الآن'], gen_folder:['Open folder','فتح المجلد'],
 legacy:['Windows 7/8 detected: winget is not available, so generated installers will not run. Drivers, printers, backup and the tools work normally.','تم اكتشاف ويندوز 7/8: أداة winget غير متاحة فلن تعمل المثبّتات المولّدة. التعريفات والطابعات والنسخ الاحتياطي والأدوات تعمل بشكل طبيعي.'],
 os:['Operating system','نظام التشغيل'], machine:['Machine','الجهاز'], k_os:['Windows','الويندوز'], k_ver:['Version','الإصدار'], k_build:['Build','رقم البناء'], k_arch:['Architecture','المعمارية'], k_maker:['Manufacturer','الشركة'], k_model:['Model','الموديل'], k_cpu:['CPU','المعالج'], k_ram:['RAM','الذاكرة'], k_gpu:['Graphics','كارت الشاشة'],
 prob:['Devices with driver problems','أجهزة بها مشاكل تعريف'], noprob:['All devices work. No missing drivers detected.','كل الأجهزة تعمل ولا توجد تعريفات ناقصة.'], errcode:['Error code','كود الخطأ'], dact:['Driver actions','إجراءات التعريفات'],
 d_wu:['Install drivers from Windows Update','تثبيت التعريفات من Windows Update'], d_wu_d:['Finds drivers that match this exact Windows version and hardware, then installs them.','يبحث عن التعريفات المناسبة لنسخة الويندوز والعتاد ويثبّتها.'],
 d_bk:['Back up all current drivers','نسخ احتياطي للتعريفات'], d_bk_d:['Exports every installed driver to a folder, useful before reinstalling Windows.','يصدّر كل التعريفات المثبتة إلى مجلد قبل إعادة تثبيت الويندوز.'],
 d_rs:['Restore drivers from a folder','استرجاع التعريفات من مجلد'], d_rs_d:['Installs every .inf driver found in a folder you choose.','يثبّت كل تعريفات inf الموجودة في مجلد تختاره.'], d_dm:['Open Device Manager','فتح إدارة الأجهزة'],
 vendor:['Vendor tools for this PC','أدوات الشركة المصنعة لهذا الجهاز'], install:['Install','تثبيت'], openpage:['Open page','فتح الصفحة'], started:['Started in a new window','بدأ في نافذة جديدة'],
 n_win11:['Windows 11: Windows Update covers most drivers. Use vendor tools for chipset, graphics and firmware.','ويندوز 11: Windows Update يغطي معظم التعريفات. استخدم أدوات الشركة للشيبسيت والكارت والـ BIOS.'],
 n_win10:['Windows 10: Windows Update covers most drivers. Use vendor tools for chipset, graphics and firmware.','ويندوز 10: Windows Update يغطي معظم التعريفات. استخدم أدوات الشركة للشيبسيت والكارت والـ BIOS.'],
 n_win8:['Windows 8/8.1 is out of support. Prefer the vendor website for drivers.','ويندوز 8/8.1 خارج الدعم. فضّل موقع الشركة المصنعة.'], n_win7:['Windows 7 or older is unsupported. Download drivers from the vendor website.','ويندوز 7 أو أقدم غير مدعوم. حمّل التعريفات من موقع الشركة.'],
 n_server:['Windows Server: use the server drivers from the hardware vendor.','ويندوز سيرفر: استخدم تعريفات السيرفر من الشركة المصنعة.'], n_arm:['ARM64 device: only ARM64 drivers work.','جهاز ARM64: تعمل تعريفات ARM64 فقط.'], n_vm:['Virtual machine: install the guest tools instead of hardware drivers.','جهاز افتراضي: ثبّت أدوات الضيف بدل تعريفات العتاد.'],
 p_inst:['Installed on this PC','المثبتة على هذا الجهاز'], p_scan:['Scan the network','فحص الشبكة'], p_scanning:['Scanning the network...','جاري فحص الشبكة...'], p_found:['Found on the network','المكتشفة في الشبكة'], p_none:['No printers found. Check that you are on the same network and the printer is on.','لم يتم العثور على طابعات. تأكد من الشبكة وتشغيل الطابعة.'], p_noinst:['No printers installed.','لا توجد طابعات مثبتة.'],
 p_add:['Add to this PC','إضافة لهذا الجهاز'], p_web:['Open web page','فتح صفحة الطابعة'], p_name:['Printer name','اسم الطابعة'], p_drv:['Driver','التعريف'], p_ports:['Open ports','المنافذ'], p_model:['Model','الموديل'], p_host:['Hostname','اسم الجهاز'], p_have:['Installed','مثبتة'], p_def:['Default','افتراضية'], p_net:['Network','شبكة'], p_loc:['Local','محلية'], p_added:['Printer added','تمت إضافة الطابعة'], p_nodrv:['No printer drivers installed. Install the maker driver first.','لا توجد تعريفات طابعات. ثبّت تعريف الشركة أولاً.'], p_subs:['Scanned','تم فحص'],
 b_src:['Source','المصدر'], b_dst:['Destination','الوجهة'], b_method:['Method','الطريقة'], b_opts:['Options','الخيارات'], b_sum:['Summary','الملخص'], b_folder:['Folder','مجلد'], b_file:['File','ملف'], b_part:['Partition / drive','بارتيشن / درايف'], b_path:['Path','المسار'], b_free:['free','فارغ'],
 b_notep:['A partition backup copies its files; it is not a bootable disk image. For a full system image use Disk2vhd or Windows Backup.','نسخ البارتيشن ينسخ الملفات وليس صورة قرص قابلة للإقلاع. لصورة نظام كاملة استخدم Disk2vhd أو نسخ ويندوز الاحتياطي.'],
 b_copy:['Fast copy','نسخ سريع'], b_copy_d:['Parallel multi-threaded engine, byte-level progress, no compression. The fastest option; re-running copies only changes.','محرك متوازي متعدد المسارات بتقدم دقيق وبدون ضغط. الأسرع، وعند تكراره ينسخ المتغير فقط.'], b_copy_b:['Fastest','الأسرع'],
 b_arch:['Compressed archive','أرشيف مضغوط'], b_arch_d:['One compressed file made with 7-Zip on all CPU cores. Saves space.','ملف مضغوط واحد بواسطة 7-Zip على كل الأنوية. يوفّر مساحة.'], b_arch_b:['Smaller','أصغر'],
 b_prof:['Compression profile','مستوى الضغط'], b_speed:['Speed','السرعة'], b_ratio:['Ratio','الضغط'],
 pr_store:['Store','تخزين'], pr_store_d:['No compression','بدون ضغط'], pr_turbo:['Turbo ZIP','ZIP توربو'], pr_turbo_d:['Deflate, fastest compression','Deflate أسرع ضغط'], pr_fast:['Fast 7z','7z سريع'], pr_fast_d:['LZMA2, better ratio','LZMA2 ضغط أفضل'], pr_bal:['Balanced 7z','7z متوازن'], pr_bal_d:['LZMA2, good ratio','LZMA2 ضغط جيد'], pr_max:['Maximum 7z','7z أقصى'], pr_max_d:['LZMA2, smallest, slow','LZMA2 الأصغر والأبطأ'],
 b_7ok:['7-Zip is ready','7-Zip جاهز'], b_7no:['7-Zip will be installed automatically','سيتم تثبيت 7-Zip تلقائياً'], b_enc:['Encrypt with a password','تشفير بكلمة مرور'], b_pw:['Password','كلمة المرور'],
 b_smart:['Store already-compressed files as they are','تخزين الملفات المضغوطة كما هي'], b_smart_d:['Images, video, Office and zip files are not recompressed. Much faster.','الصور والفيديو وملفات أوفيس وzip لا يُعاد ضغطها. أسرع بكثير.'],
 b_vss:['Include open / locked files (VSS snapshot)','تضمين الملفات المفتوحة / المقفولة (VSS)'], b_cloud:['Skip cloud-only files (OneDrive placeholders)','تخطي الملفات السحابية فقط (OneDrive)'], b_cloud_d:['Stops Windows from downloading files from the cloud, a common cause of very slow backups.','يمنع تحميل الملفات من السحابة وهو سبب شائع لبطء النسخ.'], b_verify:['Verify after the backup','التحقق بعد النسخ'], b_incr:['Incremental: copy only new / changed files','تزايدي: نسخ الجديد والمتغير فقط'],
 b_start:['Start backup','ابدأ النسخ'], b_tip:['Fastest: Fast copy to a USB 3 / SSD drive. Best balance: Turbo ZIP. Smallest: 7z Maximum.','الأسرع: نسخ سريع إلى USB 3 أو SSD. أفضل توازن: ZIP توربو. الأصغر: 7z أقصى.'],
 b_need_s:['Choose a source first','اختر المصدر أولاً'], b_need_d:['Choose a destination first','اختر الوجهة أولاً'], b_need_p:['Enter the encryption password','أدخل كلمة مرور التشفير'], b_same:['Source and destination are on the same physical disk. Speed will drop by half or more; use another drive if you can.','المصدر والوجهة على نفس القرص الفعلي. ستنخفض السرعة للنصف أو أكثر؛ استخدم قرصاً آخر إن أمكن.'],
 s_starting:['Starting','بدء'], s_scanning:['Scanning','فحص'], s_copying:['Copying','نسخ'], s_compressing:['Compressing','ضغط'], s_verifying:['Verifying','تحقق'], s_paused:['Paused','متوقف'], s_done:['Completed','اكتمل'], s_error:['Failed','فشل'], s_cancelled:['Cancelled','أُلغي'], s_running:['Running','يعمل'],
 j_eta:['Time remaining','الوقت المتبقي'], j_el:['Elapsed','المنقضي'], j_sp:['Speed','السرعة'], j_avg:['Average','المتوسط'], j_files:['Files','الملفات'], j_th:['Threads / errors','المسارات / الأخطاء'], j_cur:['Current files','الملفات الحالية'], j_chart:['Live speed','السرعة المباشرة'], j_peak:['Peak','الذروة'],
 j_pause:['Pause','إيقاف مؤقت'], j_resume:['Resume','استئناف'], j_cancel:['Cancel','إلغاء'], j_confirm:['Cancel this job?','إلغاء هذه العملية؟'], j_open:['Open destination','فتح الوجهة'], j_new:['New backup','نسخة جديدة'], j_total:['Total time','الوقت الكلي'], j_out:['Archive size','حجم الأرشيف'], j_calc:['Calculating...','جاري الحساب...'], j_skip:['Unchanged (skipped)','بدون تغيير'], j_cloud:['Cloud-only skipped','سحابية تم تخطيها'], j_det:['Details','التفاصيل'],
 t_dl:['Download report','تنزيل التقرير'], t_html:['HTML','HTML'], t_txt:['Text','نص'], t_csv:['CSV','CSV'], t_summary:['Summary','الخلاصة'], t_gen:['Generated','تاريخ الإنشاء'], t_phase:['Phase','المرحلة'], t_fail:['The job failed','فشلت العملية'],
 v_ok:['OK','سليم'], v_warn:['Attention','انتباه'], v_bad:['Problem','مشكلة'], v_info:['Info','معلومة'],
 dv_run:['Run health check','تشغيل فحص الصحة'], up_run:['Analyze this PC','تحليل هذا الجهاز'], fo_run:['Run forensic audit','تشغيل الفحص الجنائي'], fo_note:['Read-only. Nothing is changed or deleted on this PC.','للقراءة فقط. لا يتم تغيير أو حذف أي شيء.'],
 c_scan:['Scan for junk','فحص الملفات غير الضرورية'], c_clean:['Clean selected','تنظيف المحدد'], c_age:['Keep files newer than','إبقاء الملفات الأحدث من'], c_a0:['Delete everything','حذف كل شيء'], c_a1:['1 hour','ساعة'], c_a24:['24 hours','24 ساعة'], c_a168:['7 days','7 أيام'], c_exp:['Restart Windows Explorer afterwards','إعادة تشغيل مستكشف ويندوز بعد التنظيف'], c_total:['Selected','المحدد'], c_free:['Free space on system drive','المساحة الحرة على قرص النظام'], c_safe:['safe','آمن'], c_low:['low risk','خطر منخفض'], c_caution:['not recommended','غير موصى به'],
 o_folder:['Folder to organize','المجلد المراد ترتيبه'], o_style:['Sub-folders','المجلدات الفرعية'], o_s1:['Category','الفئة'], o_s2:['Category / Year','الفئة / السنة'], o_s3:['Category / Year / Month','الفئة / السنة / الشهر'], o_rec:['Include files inside sub-folders','تضمين ملفات المجلدات الفرعية'], o_age:['Skip files changed in the last (minutes)','تخطي الملفات المعدّلة خلال (دقائق)'],
 o_plan:['Analyze folder','تحليل المجلد'], o_go:['Organize now','رتّب الآن'], o_undo:['Undo this organization','تراجع عن هذا الترتيب'], o_hist:['Previous organizations','عمليات الترتيب السابقة'], o_none:['Nothing to organize in this folder.','لا يوجد ما يُرتّب في هذا المجلد.'], o_pick:['Choose a folder first','اختر مجلداً أولاً'],
 f_dl:['Downloads','التنزيلات'], f_dt:['Desktop','سطح المكتب'], f_doc:['Documents','المستندات'], f_pic:['Pictures','الصور'], f_vid:['Videos','الفيديو'], f_mus:['Music','الموسيقى'],
 r_steps:['Repair steps','خطوات الإصلاح'], r_winsock:['Reset Winsock catalog','إعادة ضبط Winsock'], r_ip:['Reset TCP/IP stack','إعادة ضبط TCP/IP'], r_release:['Release and renew DHCP lease','تجديد عنوان DHCP'], r_flush:['Flush DNS cache','مسح كاش DNS'], r_reg:['Re-register DNS names','إعادة تسجيل DNS'], r_arp:['Clear ARP cache','مسح كاش ARP'], r_proxy:['Reset WinHTTP proxy','إعادة ضبط البروكسي'], r_ad:['Restart network adapters','إعادة تشغيل كروت الشبكة'], r_sites:['Check access to restricted websites (hosts-file block list)','فحص فتح المواقع المحجوبة (قائمة الحظر في ملف hosts)'],
 r_warn:['The connection will drop for a few seconds while the steps run. A restart finishes Winsock / TCP-IP resets.','سينقطع الاتصال لثوانٍ أثناء التنفيذ. يلزم إعادة التشغيل لإتمام إعادة ضبط Winsock وTCP/IP.'], r_run:['Run repair','تشغيل الإصلاح'],
 l_win:['Windows','ويندوز'], l_off:['Office','أوفيس'], l_key:['Product key','مفتاح المنتج'], l_ik:['Install key and activate','تثبيت المفتاح والتفعيل'], l_act:['Activate now','فعّل الآن'], l_kms:['KMS server (your organization)','خادم KMS (مؤسستك)'], l_kset:['Use this KMS server and activate','استخدم هذا الخادم وفعّل'], l_kclr:['Clear KMS server','مسح خادم KMS'], l_okey:['Install Office key and activate','تثبيت مفتاح أوفيس والتفعيل'], l_oact:['Activate Office','تفعيل أوفيس'], l_note:['Use genuine keys or your organization volume-license (KMS / MAK) servers. Keys are sent to Microsoft only by Windows itself.','استخدم مفاتيح أصلية أو خوادم الترخيص المجمع (KMS / MAK) لمؤسستك. المفاتيح ترسل لمايكروسوفت عبر ويندوز نفسه فقط.'], l_reading:['Reading license state...','جاري قراءة حالة التراخيص...'],
 w_lang:['Language','اللغة'], w_theme:['Theme','المظهر'], w_light:['Light','فاتح'], w_dark:['Dark','داكن'],
 b_op:['Operation','العملية'], b_op_copy:['Copy','نسخ'], b_op_copy_b:['Safe','آمن'], b_op_copy_d:['The original files stay where they are.','تبقى الملفات الأصلية في مكانها.'],
 b_op_cut:['Cut (move)','قص (نقل)'], b_op_cut_b:['Move','نقل'], b_op_cut_d:['Each file is deleted from the source only after its copy was checked. On the same drive it is an instant rename.','يُحذف كل ملف من المصدر فقط بعد التأكد من سلامة نسخته. على نفس القرص يتم النقل فوراً بإعادة تسمية.'],
 b_start_cut:['Start cut','ابدأ القص'], b_cut_confirm:['Cut will delete the original files after each one is copied and checked. Continue?','القص سيحذف الملفات الأصلية بعد نسخ كل ملف والتأكد منه. هل تريد المتابعة؟'],
 b_pol:['If the file already exists at the destination','إذا كان الملف موجوداً في الوجهة'], b_pol_smart:['Skip identical, replace changed','تخطَّ المتطابق واستبدل المتغيّر'], b_pol_newer:['Replace only if the source is newer','استبدل فقط إذا كان المصدر أحدث'], b_pol_skip:['Never overwrite','لا تستبدل أبداً'], b_pol_always:['Always overwrite','استبدل دائماً'],
 b_vmode:['Verification level','مستوى التحقق'], b_v_quick:['Quick (size and date)','سريع (الحجم والتاريخ)'], b_v_deep:['Deep (compare every byte)','عميق (مقارنة كل بايت)'],
 b_deepcut:['Compare every byte before deleting the source','قارن كل بايت قبل حذف المصدر'], b_deepcut_d:['Slower, but the safest way to cut.','أبطأ لكنه أأمن طريقة للقص.'],
 b_excl:['Exclude (names or patterns, comma separated)','استثناء (أسماء أو أنماط مفصولة بفواصل)'], b_low:['Low impact mode','وضع الأداء المنخفض'], b_low_d:['Uses fewer threads and a lower priority so the PC stays responsive.','يستخدم مسارات أقل وأولوية أدنى ليبقى الجهاز سريع الاستجابة.'],
 j_srcdel:['Sources moved / deleted','المصادر المنقولة / المحذوفة'], j_srckept:['Sources kept (not safe to delete)','مصادر أُبقيت (غير آمن حذفها)'], j_instant:['Moved instantly: source and destination are on the same drive, so no data had to be copied.','تم النقل فوراً: المصدر والوجهة على نفس القرص فلم يلزم نسخ أي بيانات.'], j_log:['Open log','فتح السجل'],
 n_eraser:['Force delete & wipe','حذف إجباري ومسح الأثر'], n_diskfix:['Disk repair','إصلاح الأقراص'],
 d_eraser:['Uninstall any program completely, or force-delete files that refuse to go - and remove every trace they left behind.','ألغِ تثبيت أي برنامج بالكامل، أو احذف الملفات العنيدة قسريًا، مع إزالة كل أثر تركته على الجهاز.'],
 d_diskfix:['Diagnose and repair flash drives and hard disks without losing data. Never formats.','شخّص وأصلح الفلاشات والهاردات بدون فقد بيانات. لا يقوم بالفورمات أبداً.'],
 er_warn:['This permanently deletes the items you list. They do not go to the Recycle Bin. System folders are refused automatically.','هذا يحذف العناصر نهائياً ولا تذهب لسلة المحذوفات. مجلدات النظام مرفوضة تلقائياً.'],
 er_targets:['Files or folders to delete (one full path per line)','الملفات أو المجلدات المراد حذفها (مسار كامل في كل سطر)'], er_ph:['Full path, one per line','المسار الكامل، واحد في كل سطر'],
 er_analyze:['Analyze (nothing is deleted yet)','تحليل (لا يُحذف شيء الآن)'], er_need:['Add at least one path','أضف مساراً واحداً على الأقل'],
 er_opts:['Delete options','خيارات الحذف'], er_kill:['Close programs that lock the items','إغلاق البرامج التي تقفل العناصر'], er_kill_d:['Safe list: system processes and services are never touched. Otherwise the delete is finished at restart.','قائمة آمنة: عمليات وخدمات النظام لا تُمس. وإلا يكتمل الحذف عند إعادة التشغيل.'],
 er_shred:['Overwrite the contents before deleting','الكتابة فوق المحتوى قبل الحذف'], er_sh0:['No (fastest)','لا (الأسرع)'], er_sh1:['1 pass (random data)','مرة واحدة (بيانات عشوائية)'], er_sh3:['3 passes (random, zeros, random)','3 مرات (عشوائي، أصفار، عشوائي)'],
 er_traces:['Remove usage traces','مسح آثار الاستخدام'], er_traces_d:['Recent items, jump lists, Prefetch, run history, MRU lists, MUICache, UserAssist, BAM.','العناصر الأخيرة وقوائم القفز وPrefetch وسجل التشغيل وقوائم MRU وMUICache وUserAssist وBAM.'],
 er_startup:['Remove startup entries and shortcuts','حذف التشغيل التلقائي والاختصارات'], er_startup_d:['Run keys, Start menu, desktop and Startup shortcuts that point to the items.','مفاتيح Run وقائمة ابدأ وسطح المكتب واختصارات Startup التي تشير للعناصر.'],
 er_reg:['Remove program registrations','حذف تسجيلات البرنامج'], er_reg_d:['Services, scheduled tasks, uninstall entries, App Paths and firewall rules of the items.','الخدمات والمهام المجدولة وسجلات الإزالة وApp Paths وقواعد الجدار الناري الخاصة بالعناصر.'],
 er_thumbs:['Clear the thumbnail and icon cache','مسح كاش الصور المصغرة والأيقونات'], er_thumbs_d:['Explorer restarts for a moment.','يُعاد تشغيل المستكشف لحظياً.'],
 er_wipe:['Overwrite the free space of the drive afterwards','الكتابة فوق المساحة الفارغة بعد الحذف'], er_wipe_d:['Slow (minutes to hours). Prevents recovery of the deleted data.','بطيء (دقائق إلى ساعات). يمنع استرجاع البيانات المحذوفة.'],
 er_left:['Possible leftovers with the same name','مخلفات محتملة بنفس الاسم'], er_type:['Type DELETE to confirm','اكتب DELETE للتأكيد'], er_run:['Delete permanently','احذف نهائياً'],
 df_safe:['Safe by design: this tool never formats, never repartitions and never deletes your files. It reads first, then repairs only what is broken.','آمن بالتصميم: لا يقوم بالفورمات ولا بإعادة التقسيم ولا يحذف ملفاتك. يقرأ أولاً ثم يصلح التالف فقط.'],
 df_scan:['Scan all disks','فحص كل الأقراص'], df_steps:['Repair steps','خطوات الإصلاح'], df_repair:['Repair selected','أصلح المحدد'], df_surface:['Surface read test','فحص سطح القرص'], df_rescue:['Rescue my files first','أنقذ ملفاتي أولاً'],
 df_confirm:['Repairs change the disk. If the files are important, copy them first with "Rescue my files first". Continue?','الإصلاح يغيّر القرص. إذا كانت الملفات مهمة انسخها أولاً بزر "أنقذ ملفاتي أولاً". هل تتابع؟'],
 df_more:['Recovery and options','الاسترجاع والخيارات'], df_force:['I understand the risk: allow heavy repairs even when the disk reports hardware trouble','أتحمل المخاطرة: اسمح بالإصلاح الثقيل حتى لو أبلغ القرص عن عطل'], df_dm:['Open Disk Management','فتح إدارة الأقراص'],
 df_raw_note:['RAW volume or "you need to format the disk"? Do NOT format. Install TestDisk or DiskGenius to restore the partition or boot sector, or copy the files out first.','وحدة RAW أو رسالة "يجب فورمات القرص"؟ لا تقم بالفورمات. ثبّت TestDisk أو DiskGenius لاسترجاع البارتيشن أو سجل الإقلاع، أو انسخ الملفات أولاً.'],
 df_i_ok:['No problems detected.','لا توجد مشاكل.'], df_i_offline:['The disk is offline.','القرص غير متصل (Offline).'], df_i_readonly:['The disk is flagged read-only (check the lock switch on SD cards).','القرص بحالة قراءة فقط (افحص مفتاح القفل في كروت SD).'],
 df_i_hw:['The disk reports hardware trouble. Copy your files first; avoid heavy repairs.','القرص يبلغ عن مشكلة في العتاد. انسخ ملفاتك أولاً وتجنب الإصلاح الثقيل.'], df_i_noletter:['The volume has no drive letter, so it is invisible in Explorer.','الوحدة بلا حرف قرص فلا تظهر في المستكشف.'],
 df_i_dirty:['The file system was not closed cleanly (dirty bit).','نظام الملفات لم يُغلق بشكل سليم (Dirty).'], df_i_raw:['No recognised file system (RAW). Do not format; use the recovery tools below.','لا يوجد نظام ملفات معروف (RAW). لا تفرمت؛ استخدم أدوات الاسترجاع بالأسفل.'],
 df_i_rawdisk:['The disk has no readable partition table. Use the recovery tools below.','القرص بلا جدول أقسام مقروء. استخدم أدوات الاسترجاع بالأسفل.'], df_i_unhealthy:['Windows reports the volume as not healthy.','ويندوز يبلغ أن الوحدة غير سليمة.'],
 df_i_hidden:['Hidden / system-flagged files at the root (typical after a shortcut virus). They can be shown again.','ملفات مخفية / نظامية في الجذر (شائع بعد فيروس الاختصارات). يمكن إظهارها.'], df_i_lnk:['Fake shortcuts that copy your folder names (shortcut virus) or autorun.inf were found.','اختصارات وهمية بأسماء مجلداتك (فيروس الاختصارات) أو autorun.inf.'],
 df_s_online:['Bring online and clear read-only','تشغيل القرص وإزالة القراءة فقط'], df_s_online_d:['Changes flags only; no data is touched.','يغيّر الإعدادات فقط دون المساس بالبيانات.'],
 df_s_rescan:['Rescan storage','إعادة فحص التخزين'], df_s_rescan_d:['Makes Windows re-read the disk layout.','يجعل ويندوز يعيد قراءة تقسيم القرص.'],
 df_s_letter:['Assign a drive letter','تعيين حرف قرص'], df_s_letter_d:['Makes the hidden volume appear in Explorer.','يُظهر الوحدة المخفية في المستكشف.'],
 df_s_chkscan:['Check the file system (read-only)','فحص نظام الملفات (قراءة فقط)'], df_s_chkscan_d:['Finds errors without changing anything.','يكتشف الأخطاء دون تغيير أي شيء.'],
 df_s_unhide:['Show hidden / system-flagged files','إظهار الملفات المخفية / النظامية'], df_s_unhide_d:['Clears the Hidden and System flags. Files are not moved or deleted.','يزيل علامتي المخفي والنظام. لا يتم نقل أو حذف أي ملف.'],
 df_s_lnkclean:['Remove fake shortcuts and autorun.inf','حذف الاختصارات الوهمية وautorun.inf'], df_s_lnkclean_d:['Only shortcuts named like a folder on the drive.','فقط الاختصارات التي تحمل اسم مجلد على القرص.'],
 df_s_spot:['Spot-fix (NTFS)','إصلاح سريع (NTFS)'], df_s_spot_d:['Fixes known errors in seconds.','يصلح أخطاء معروفة في ثوانٍ.'],
 df_s_chkfix:['Fix file system errors (chkdsk /f)','إصلاح أخطاء نظام الملفات (chkdsk /f)'], df_s_chkfix_d:['The standard repair. Back up first if the files matter.','الإصلاح القياسي. انسخ احتياطياً أولاً إذا كانت الملفات مهمة.'],
 df_s_chkbad:['Find bad sectors (chkdsk /r)','البحث عن القطاعات التالفة (chkdsk /r)'], df_s_chkbad_d:['Very slow. Only for drives that are not failing.','بطيء جداً. فقط للأقراص غير المعطوبة.'],
 df_s_reset:['Restart the USB device','إعادة تشغيل جهاز USB'], df_s_reset_d:['Like unplugging and re-plugging the drive.','مثل فصل الفلاشة وإعادة توصيلها.'],
 lg_t:['Restricted tool','أداة مقيّدة'], lg_p:['Enter the launch password.','أدخل كلمة مرور التشغيل.'],
 pg_tab_prog:['Installed programs','البرامج المثبتة'],
 pg_tab_files:['Files & folders','الملفات والمجلدات'],
 pg_scan_t:['Scanning this computer','جارٍ فحص هذا الجهاز'],
 pg_scan_d:['Reading installed programs, Store apps and leftover folders. This can take a minute.','قراءة البرامج المثبتة وتطبيقات المتجر والمجلدات المتبقية. قد يستغرق ذلك دقيقة.'],
 pg_scan:['Scan installed programs','فحص البرامج المثبتة'],
 pg_rescan:['Rescan','إعادة الفحص'],
 pg_search:['Search by name, publisher or folder','ابحث بالاسم أو الناشر أو المجلد'],
 pg_f_all:['All','الكل'],
 pg_f_apps:['Desktop programs','برامج سطح المكتب'],
 pg_f_store:['Store apps','تطبيقات المتجر'],
 pg_f_orphan:['Leftovers','البقايا'],
 pg_s_name:['Sort: name','ترتيب: الاسم'],
 pg_s_size:['Sort: size','ترتيب: الحجم'],
 pg_s_date:['Sort: install date','ترتيب: تاريخ التثبيت'],
 pg_s_pub:['Sort: publisher','ترتيب: الناشر'],
 pg_col_name:['Program','البرنامج'],
 pg_col_type:['Type','النوع'],
 pg_col_date:['Installed','التثبيت'],
 pg_col_size:['Size','الحجم'],
 pg_shown:['shown','معروض'],
 pg_none:['No programs match your search.','لا توجد برامج مطابقة للبحث.'],
 pg_sel:['selected','محدد'],
 pg_clear:['Clear','مسح التحديد'],
 pg_selall:['Select all shown','تحديد كل المعروض'],
 pg_go:['Review & uninstall','مراجعة وإلغاء التثبيت'],
 pg_need:['Select at least one program.','اختر برنامجًا واحدًا على الأقل.'],
 pg_warn:['Uninstalling removes the program and everything it left behind. You will see the full plan first, and nothing is deleted until you confirm.','إلغاء التثبيت يزيل البرنامج وكل ما تركه خلفه. ستشاهد الخطة كاملة أولًا ولن يُحذف شيء قبل تأكيدك.'],
 pg_b_orphan:['LEFTOVER','بقايا'],
 pg_b_shared:['Shared component','مكوّن مشترك'],
 pg_shared_note:['This looks like a shared component. Other programs may depend on it, so check before removing it.','يبدو هذا مكوّنًا مشتركًا وقد تعتمد عليه برامج أخرى، فتأكد قبل إزالته.'],
 pg_st_prog:['Programs','البرامج'],
 pg_st_items:['Items to remove','عناصر للإزالة'],
 pg_st_size:['Space to free','مساحة ستُحرَّر'],
 pg_pub:['Publisher','الناشر'],
 pg_ver:['Version','الإصدار'],
 pg_method:['Removal method','طريقة الإزالة'],
 pg_loc:['Install location','مكان التثبيت'],
 pg_all:['All','الكل'],
 pg_nonee:['None','لا شيء'],
 pg_c_maybe:['Check first','راجع أولًا'],
 pg_nothing:['Nothing else was found for this program.','لم يُعثر على شيء آخر لهذا البرنامج.'],
 pg_back_list:['Back to the list','العودة إلى القائمة'],
 pg_opts:['How to remove','طريقة الإزالة'],
 pg_o_silent:['Silent uninstall','إلغاء تثبيت صامت'],
 pg_o_silent_d:['Run the uninstaller without windows when the program supports it. Turn off to see the uninstaller and answer its questions.','تشغيل برنامج الإزالة دون نوافذ عندما يدعم ذلك. أوقفه لتشاهد برنامج الإزالة وتجيب عن أسئلته.'],
 pg_o_restore:['Create a restore point first','إنشاء نقطة استعادة أولًا'],
 pg_o_restore_d:['Lets you roll Windows back if something goes wrong. Needs System Protection to be on.','تتيح إرجاع ويندوز إن حدث خطأ. تتطلب تفعيل حماية النظام.'],
 pg_run:['Uninstall & wipe','إلغاء التثبيت والمسح النهائي'],
 pg_m_store:['Store app removal','إزالة تطبيق المتجر'],
 pg_m_none:['No uninstaller - folder cleanup','لا يوجد برنامج إزالة - تنظيف المجلد'],
 pg_m_msi:['Windows Installer (silent)','Windows Installer (صامت)'],
 pg_m_quiet:['Uninstaller (quiet command)','برنامج الإزالة (أمر صامت)'],
 pg_m_win:['Uninstaller (its own window may appear)','برنامج الإزالة (قد تظهر نافذته)'],
 pg_m_force:['No uninstaller - forced removal','لا يوجد برنامج إزالة - إزالة قسرية'],
 pg_k_install:['Install folder','مجلد التثبيت'],
 pg_k_pf:['Program Files folder','مجلد في Program Files'],
 pg_k_data:['Program data','بيانات البرنامج'],
 pg_k_start:['Start menu folder','مجلد قائمة ابدأ'],
 pg_k_store:['Store app data','بيانات تطبيق المتجر'],
 pg_k_left:['Leftover folder','مجلد متبقٍ'],
 pg_k_arp:['Programs and Features entry','سجل البرنامج في قائمة البرامج'],
 pg_k_msi:['Windows Installer record','سجل Windows Installer'],
 pg_k_reg:['Application settings','إعدادات البرنامج في السجل'],
 pg_t_folder:['Folder','مجلد'],
 pg_t_reg:['Registry','سجل'],
 pg_t_svc:['Service','خدمة'],
 pg_t_task:['Task','مهمة'],
};
const S = { lang: localStorage.getItem('sf4-lang') || 'en', theme: localStorage.getItem('sf4-theme') || 'light', view: 'apps', sel: new Set(), cat: 'all', q: '', lastGen: null };
const NAV = [['g_deploy', [['apps', '01'], ['drivers', '02'], ['printers', '03']]], ['g_data', [['backup', '04'], ['organizer', '05'], ['cleaner', '06'], ['eraser', '07'], ['diskfix', '08']]], ['g_diag', [['device', '09'], ['upgrade', '10'], ['forensic', '11']]], ['g_net', [['netreset', '12']]], ['g_lic', [['license', '13']]], ['g_sys', [['diagnose', '14'], ['fleet', '15'], ['security', '16'], ['handover', '17'], ['offline', '18'], ['settings', '19']]]];
const $ = id => document.getElementById(id);
const t = k => { const v = L[k]; return v ? v[S.lang === 'ar' ? 1 : 0] : k; };
const esc = s => String(s == null ? '' : s).replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const fmtB = n => { n = +n || 0; const u = ['B', 'KB', 'MB', 'GB', 'TB']; let i = 0; while (n >= 1024 && i < 4) { n /= 1024; i++; } return (i > 1 ? n.toFixed(2) : n.toFixed(i ? 1 : 0)) + ' ' + u[i]; };
const fmtT = s => { s = Math.max(0, Math.round(+s || 0)); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60), x = s % 60; return (h ? h + ':' + String(m).padStart(2, '0') : m) + ':' + String(x).padStart(2, '0'); };
async function api(path, body) {
  try { const r = await fetch(path, { method: 'POST', headers: { 'Content-Type': 'application/json', 'X-Token': TOKEN }, body: JSON.stringify(body || {}) }); if (r.status === 403) { location.reload(); return { ok: false, message: 'Session expired' }; } return await r.json(); }
  catch (e) { return { ok: false, message: e.message }; }
}
let toastTimer;
function toast(m, k) {
  k = k || 'warn'; let e = $('toast'); if (!e) { e = document.createElement('div'); e.id = 'toast'; e.setAttribute('role', 'status'); e.setAttribute('aria-live', 'polite'); document.body.appendChild(e); }
  e.className = 'toast ' + k; e.style.display = 'flex';
  e.innerHTML = `<span class="ti">${{ ok: '&#10003;', bad: '&#10005;', warn: '!', info: 'i' }[k] || '!'}</span><span class="tm">${esc(m)}</span><button class="tx" aria-label="${esc(t('dlg_close'))}" onclick="this.parentNode.style.display='none'">&times;</button><i class="tbar"></i>`;
  clearTimeout(toastTimer); toastTimer = setTimeout(() => e.style.display = 'none', 3600);
}
function modal(html) { $('modal').innerHTML = `<div class="mbox">${html}</div>`; $('modal').classList.add('on'); }
function closeModal() { $('modal').classList.remove('on'); }
function dl(name, mime, content) { const b = new Blob(['\ufeff' + content], { type: mime + ';charset=utf-8' }); const a = document.createElement('a'); a.href = URL.createObjectURL(b); a.download = name; document.body.appendChild(a); a.click(); setTimeout(() => { URL.revokeObjectURL(a.href); a.remove(); }, 800); }
function imgFail(i) { const s = document.createElement('span'); s.className = 'ini'; s.textContent = i.dataset.i || '?'; i.replaceWith(s); }
function head(view, right) { return `<div class="ph"><div><span class="kick">${NAV.flatMap(g => g[1]).find(x => x[0] === view)[1]} / ${esc(t('n_' + view))}</span><h1>${esc(t('n_' + view))}</h1><p>${esc(t('d_' + view))}</p></div>${right || ''}</div>`; }
function setTheme(x) { S.theme = x; document.documentElement.dataset.theme = x; localStorage.setItem('sf4-theme', x); drawRail(); }
function setLang(x) { S.lang = x; document.documentElement.lang = x; document.documentElement.dir = x === 'ar' ? 'rtl' : 'ltr'; localStorage.setItem('sf4-lang', x); drawRail(); render(); }
function drawRail() {
  $('nav').innerHTML = NAV.map(g => `<div class="navg"><h6>${esc(t(g[0]))}</h6>${g[1].map(i => `<button class="nv ${S.view === i[0] ? 'on' : ''}" onclick="go('${i[0]}')"><em>${i[1]}</em>${esc(t('n_' + i[0]))}</button>`).join('')}</div>`).join('');
  $('railft').innerHTML = `<button class="chipbtn ${S.lang === 'en' ? 'on' : ''}" onclick="setLang('en')">EN</button><button class="chipbtn ${S.lang === 'ar' ? 'on' : ''}" onclick="setLang('ar')">عربي</button><button class="chipbtn ${S.theme === 'light' ? 'on' : ''}" onclick="setTheme('light')">${esc(t('w_light'))}</button><button class="chipbtn ${S.theme === 'dark' ? 'on' : ''}" onclick="setTheme('dark')">${esc(t('w_dark'))}</button>`;
}
function go(v) { if (S.view === 'netreset' && v !== 'netreset') spAbort(); S.view = v; drawRail(); render(); $('stage').scrollTop = 0; }
function render() { const f = VIEWS[S.view]; if (f) f(); }
const VIEWS = {};

/* ================= APPS ================= */
const catName = c => S.lang === 'ar' ? (c.Ar || c.Name) : c.Name;
VIEWS.apps = function () {
  $('stage').innerHTML = `<div class="page" style="padding-bottom:0">${head('apps')}${LEGACY ? `<div class="note">${esc(t('legacy'))}</div>` : ''}
   <div class="pre" id="myprof"></div>
   <div class="pre">${PRESETS.map((p, i) => `<button class="btn sm ghost" onclick="applyPreset(${i})">${esc(S.lang === 'ar' ? p.Ar : p.Name)}</button>`).join('')}</div>
   <div class="row" style="margin-bottom:14px"><input id="q" class="inp" style="flex:1;max-width:420px" placeholder="${esc(t('search'))}" value="${esc(S.q)}" oninput="S.q=this.value;drawApps()"></div>
   <div class="tabs" id="tabs"></div><div id="alist"></div></div><div class="tray" id="tray"></div>`;
  drawApps(); profLoad();
};
function drawApps() {
  $('tabs').innerHTML = CATEGORIES.map(c => { const n = c.Key === 'all' ? CATALOG.length : CATALOG.filter(a => a.C === c.Key).length; return `<button class="tab ${S.cat === c.Key ? 'on' : ''}" onclick="S.cat='${c.Key}';drawApps()">${esc(catName(c))}<small>${n}</small></button>`; }).join('');
  let apps = CATALOG.filter(a => S.cat === 'all' || a.C === S.cat);
  if (S.q) { const q = S.q.toLowerCase(); apps = apps.filter(a => a.N.toLowerCase().includes(q) || (a.Ar || '').includes(q) || a.D.toLowerCase().includes(q) || a.Id.toLowerCase().includes(q)); }
  $('alist').innerHTML = apps.length ? apps.map(a => { const n = S.lang === 'ar' && a.Ar ? a.Ar : a.N, sel = S.sel.has(a.Id);
    const b = a.B === 'Essential' ? `<span class="tag ac">${esc(t('essential'))}</span>` : a.B === 'Recommended' ? `<span class="tag">${esc(t('recommended'))}</span>` : '';
    return `<div class="arow ${sel ? 'sel' : ''}" data-id="${esc(a.Id)}" onclick="tapp(this.dataset.id)"><div class="cb">&#10003;</div><img class="fav" src="https://www.google.com/s2/favicons?domain=${esc(a.Dom)}&sz=64" data-i="${esc(n[0])}" loading="lazy" onerror="imgFail(this)"><div><span class="nm">${esc(n)}</span><span class="id ltr">${esc(a.Id)}</span></div><div class="ds">${esc(a.D)}</div><div>${b}</div></div>`; }).join('') : `<div class="empty">${esc(t('noapps'))}</div>`;
  drawTray();
}
function tapp(id) { S.sel.has(id) ? S.sel.delete(id) : S.sel.add(id); drawApps(); }
function applyPreset(i) { S.sel = new Set(PRESETS[i].Apps); drawApps(); }
function drawTray() {
  const names = [...S.sel].map(id => { const a = CATALOG.find(x => x.Id === id); return a ? a.N : id; });
  $('tray').innerHTML = `<span class="cnt">${S.sel.size}</span><span>${esc(t('selected'))}</span><span class="lst ltr">${names.length ? esc(names.join('  ·  ')) : esc(t('none'))}</span>${S.sel.size ? `<button class="btn sm" onclick="S.sel.clear();drawApps()">${esc(t('clear'))}</button>` : ''}<button class="btn" ${S.sel.size ? '' : 'disabled'} onclick="go('offline')">${esc(t('of_btn'))}</button><button class="btn pri" ${S.sel.size ? '' : 'disabled'} onclick="genInstaller()">${esc(t('generate'))}</button>`;
}
async function genInstaller() {
  const d = await api('/api/generate', { packages: [...S.sel] });
  if (!d.ok) return toast(d.message || 'Error', 'bad'); S.lastGen = d;
  modal(`<div class="mh">${esc(t('gen_ready'))}</div><div class="mb"><div class="kv"><b>${d.count}</b><span class="tag">winget</span></div><div class="ltr" style="font-family:var(--mono);font-size:12px;word-break:break-all;margin-top:10px">${esc(d.path)}</div></div><div class="mf"><button class="btn ghost" onclick="closeModal()">${esc(t('close'))}</button><button class="btn" onclick="api('/api/open-folder',{})">${esc(t('gen_folder'))}</button><button class="btn pri" onclick="api('/api/run',{path:S.lastGen.path});closeModal()">${esc(t('gen_run'))}</button></div>`);
}

/* ================= DRIVERS ================= */
Object.assign(L, {
  d_scan: ['Scan drivers', 'فحص التعريفات'], d_scan_d: ['Finds missing or faulty drivers, lists old third-party drivers and checks Windows Update.', 'يكتشف التعريفات الناقصة أو المعطلة ويعرض القديمة ويفحص Windows Update.'],
  d_wu_rp: ['Create a restore point first', 'إنشاء نقطة استعادة أولاً'], d_confirm: ['Download and install all pending drivers from Windows Update now?', 'تنزيل وتثبيت كل التعريفات المتاحة من Windows Update الآن؟'],
  d_bk_dest: ['Backup location (optional)', 'مكان النسخ الاحتياطي (اختياري)'], d_zip: ['Also create a ZIP file', 'إنشاء ملف ZIP أيضاً'], d_rs_path: ['Folder that contains the drivers', 'المجلد الذي يحتوي على التعريفات'],
  d_pick: ['Choose the drivers folder first.', 'اختر مجلد التعريفات أولاً.'], d_open: ['Open backup folder', 'فتح مجلد النسخة'], d_rescan: ['Scan for hardware changes', 'البحث عن تغييرات العتاد'],
  d_rescan_d: ['Asks Windows to detect devices again and apply drivers it already has.', 'يطلب من الويندوز إعادة اكتشاف الأجهزة وتطبيق التعريفات المتوفرة لديه.'], d_tools: ['Tools', 'أدوات']
});
const DRV = { data: null, dest: '', path: '', zip: false, rp: true };
VIEWS.drivers = async function () {
  const T = ts('drivers');
  if (T.phase === 'run') { $('stage').innerHTML = `<div class="page">${head('drivers')}${runPanel(T)}</div>`; if (T.st) tpUpdate(T); return; }
  if (T.phase === 'fail') { $('stage').innerHTML = `<div class="page">${head('drivers')}${failView(T)}</div>`; return; }
  if (T.phase === 'end') {
    const dest = T.res && T.res.extra && T.res.extra.dest;
    $('stage').innerHTML = `<div class="page">${head('drivers')}${dlBar('drivers')}<div style="height:16px"></div>${reportView(T.res)}<div class="row" style="margin-top:6px"><button class="btn" onclick="drvBack()">${esc(t('back'))}</button>${dest ? `<button class="btn" onclick="drvOpen()">${esc(t('d_open'))}</button>` : ''}</div></div>`; return;
  }
  if (!DRV.data) { $('stage').innerHTML = `<div class="page">${head('drivers')}<div class="empty"><span class="spin"></span>${esc(t('loading'))}</div></div>`; DRV.data = await api('/api/sysinfo'); if (S.view !== 'drivers' || ts('drivers').phase !== 'idle') return; }
  const d = DRV.data; if (!d.ok) { $('stage').innerHTML = `<div class="page">${head('drivers')}<div class="note bad">${esc(d.message || 'Error')}</div></div>`; return; }
  const notes = ['n_' + d.osKey].concat(d.arm ? ['n_arm'] : [], d.vm ? ['n_vm'] : []);
  const sw = (id, on, fn) => `<label class="sw"><input type="checkbox" ${on ? 'checked' : ''} onchange="${fn}"><span></span></label>`;
  $('stage').innerHTML = `<div class="page">${head('drivers', `<button class="btn" onclick="DRV.data=null;render()">${esc(t('refresh'))}</button>`)}
   ${notes.map(n => `<div class="note">${esc(t(n))}</div>`).join('')}
   <div class="grid3"><div class="panel"><h3>${esc(t('os'))}</h3><div class="pb">${kv('k_os', d.osName)}${kv('k_ver', d.osVersion)}${kv('k_build', d.build)}${kv('k_arch', d.arch)}</div></div>
    <div class="panel"><h3>${esc(t('machine'))}</h3><div class="pb">${kv('k_maker', d.maker)}${kv('k_model', d.model)}${kv('k_cpu', d.cpu)}${kv('k_ram', d.ram + ' GB')}</div></div>
    <div class="panel"><h3>${esc(t('k_gpu'))}</h3><div class="pb">${d.gpus.map(g => `<div class="kv"><b>${esc(g.name)}</b><span class="ltr">${esc(g.version)}</span></div>`).join('') || '-'}</div></div></div>
   <div class="grid2">
    <div class="panel"><h3>${esc(t('d_scan'))}</h3><div class="pb"><div class="hint" style="margin:0 0 12px">${esc(t('d_scan_d'))}</div><button class="btn pri" onclick="drvRun('scan')">${esc(t('run'))}</button></div></div>
    <div class="panel"><h3>${esc(t('d_wu'))}</h3><div class="pb"><div class="hint" style="margin:0 0 6px">${esc(t('d_wu_d'))}</div>
      <div class="tg"><b>${esc(t('d_wu_rp'))}</b>${sw('rp', DRV.rp, 'DRV.rp=this.checked')}</div><button class="btn pri" onclick="drvRun('install_wu')">${esc(t('run'))}</button></div></div>
    <div class="panel"><h3>${esc(t('d_bk'))}</h3><div class="pb"><div class="hint" style="margin:0 0 10px">${esc(t('d_bk_d'))}</div>
      <label class="field"><span class="lab">${esc(t('d_bk_dest'))}</span><span class="row"><input class="inp ltr" style="flex:1" value="${esc(DRV.dest)}" oninput="DRV.dest=this.value"><button class="btn" onclick="drvBrowse('dest')">${esc(t('browse'))}</button></span></label>
      <div class="tg"><b>${esc(t('d_zip'))}</b>${sw('zip', DRV.zip, 'DRV.zip=this.checked')}</div><button class="btn pri" onclick="drvRun('backup')">${esc(t('run'))}</button></div></div>
    <div class="panel"><h3>${esc(t('d_rs'))}</h3><div class="pb"><div class="hint" style="margin:0 0 10px">${esc(t('d_rs_d'))}</div>
      <label class="field"><span class="lab">${esc(t('d_rs_path'))}</span><span class="row"><input class="inp ltr" style="flex:1" value="${esc(DRV.path)}" oninput="DRV.path=this.value"><button class="btn" onclick="drvBrowse('path')">${esc(t('browse'))}</button></span></label>
      <button class="btn pri" onclick="drvRun('restore')">${esc(t('run'))}</button></div></div>
    <div class="panel"><h3>${esc(t('d_rescan'))}</h3><div class="pb"><div class="hint" style="margin:0 0 12px">${esc(t('d_rescan_d'))}</div><button class="btn" onclick="drvRun('rescan')">${esc(t('run'))}</button></div></div>
    <div class="panel"><h3>${esc(t('d_tools'))}</h3><div class="pb"><div class="hint" style="margin:0 0 12px">${esc(t('d_dm'))}</div><button class="btn" onclick="drvAct('devmgmt')">${esc(t('run'))}</button></div></div>
   </div>
   <div class="panel"><h3>${esc(t('vendor'))}</h3>${d.vendor.map((v, i) => `<div class="up"><b>${esc(v.n)}</b><span class="row">${v.w ? `<button class="btn sm pri" onclick="drvWg(${i})">${esc(t('install'))}</button>` : ''}${v.u ? `<button class="btn sm" onclick="openUrl(DRV.data.vendor[${i}].u)">${esc(t('openpage'))}</button>` : ''}</span></div>`).join('')}</div>
   <div class="panel"><h3>${esc(t('prob'))} <span class="tag ${d.problems.length ? 'bad' : 'ok'}">${d.problems.length}</span></h3>${d.problems.length ? `<div class="tw"><table class="tbl"><tr><th>Device</th><th>ID</th><th>${esc(t('errcode'))}</th></tr>${d.problems.map(p => `<tr><td>${esc(p.name || '-')}</td><td class="ltr" style="font-family:var(--mono);font-size:11px">${esc(p.id)}</td><td>${p.code}</td></tr>`).join('')}</table></div>` : `<div class="pb">${esc(t('noprob'))}</div>`}</div></div>`;
};
const kv = (k, v) => `<div class="kv"><b>${esc(t(k))}</b><span>${esc(v)}</span></div>`;
async function drvRun(a) {
  const o = { action: a };
  if (a === 'install_wu') { if (!(await ask({ kind: 'warn', title: t('d_confirm_t'), msg: t('d_confirm'), ok: t('d_confirm_ok') }))) return; o.restorePoint = DRV.rp; }
  if (a === 'backup') { o.dest = DRV.dest; o.zip = DRV.zip; }
  if (a === 'restore') { if (!DRV.path.trim()) return toast(t('d_pick')); o.path = DRV.path; }
  toolStart('drivers', o, 'end');
}
function drvBack() { DRV.data = null; ts('drivers').phase = 'idle'; render(); }
async function drvBrowse(k) { const r = await api('/api/browse', { kind: 'folder' }); if (r.path) { DRV[k] = r.path; render(); } }
async function drvOpen() { const T = ts('drivers'); await api('/api/open-folder', { path: T.res && T.res.extra && T.res.extra.dest }); }
async function drvAct(a) { const r = await api('/api/driver-action', { action: a }); toast(r.ok ? t('started') : (r.message || 'Error'), r.ok ? 'ok' : 'bad'); }
async function drvWg(i) { const r = await api('/api/driver-action', { action: 'winget', id: DRV.data.vendor[i].w }); toast(r.ok ? t('started') : (r.message || 'Error'), r.ok ? 'ok' : 'bad'); }
async function openUrl(u) { await api('/api/open-url', { url: u }); }

/* ================= PRINTERS ================= */
const PR = { installed: [], found: null, drivers: [], subnets: [], loaded: false };
VIEWS.printers = async function () {
  if (!PR.loaded) { $('stage').innerHTML = `<div class="page">${head('printers')}<div class="empty"><span class="spin"></span>${esc(t('loading'))}</div></div>`; const d = await api('/api/printers/installed'); PR.installed = d.installed || []; PR.drivers = d.drivers || []; PR.loaded = true; if (S.view !== 'printers') return; }
  const inst = PR.installed.length ? `<div class="tw"><table class="tbl"><tr><th>${esc(t('p_name'))}</th><th>${esc(t('p_drv'))}</th><th>Port</th><th></th></tr>${PR.installed.map(p => `<tr><td>${esc(p.name)} ${p.isDefault ? `<span class="tag ok">${esc(t('p_def'))}</span>` : ''}</td><td>${esc(p.driver)}</td><td class="ltr">${esc(p.host || p.port)}</td><td><span class="tag">${esc(p.network ? t('p_net') : t('p_loc'))}</span></td></tr>`).join('')}</table></div>` : `<div class="pb">${esc(t('p_noinst'))}</div>`;
  let found = '';
  if (PR.found) found = `<div class="panel"><h3>${esc(t('p_found'))} <span class="tag ${PR.found.length ? 'ok' : ''}">${PR.found.length}</span></h3>${PR.found.length ? `<div class="tw"><table class="tbl"><tr><th>IP</th><th>${esc(t('p_model'))}</th><th>${esc(t('p_host'))}</th><th>MAC</th><th>${esc(t('p_ports'))}</th><th></th></tr>${PR.found.map((p, i) => `<tr><td class="ltr">${esc(p.ip)}</td><td>${esc(p.model || '-')} ${p.installed ? `<span class="tag ok">${esc(t('p_have'))}</span>` : ''}</td><td class="ltr">${esc(p.host || '-')}</td><td class="ltr">${esc(p.mac || '-')}</td><td class="ltr">${p.ports.join(', ')}</td><td><span class="row">${p.installed ? '' : `<button class="btn sm pri" onclick="prAdd(${i})">${esc(t('p_add'))}</button>`}<button class="btn sm" onclick="openUrl('http://${esc(p.ip)}')">${esc(t('p_web'))}</button></span></td></tr>`).join('')}</table></div>` : `<div class="pb">${esc(t('p_none'))}</div>`}${PR.subnets.length ? `<div class="pb hint">${esc(t('p_subs'))}: ${PR.subnets.map(esc).join(' , ')}</div>` : ''}</div>`;
  $('stage').innerHTML = `<div class="page">${head('printers', `<div class="row"><button class="btn pri" onclick="prScan()">${esc(t('p_scan'))}</button><button class="btn" onclick="PR.loaded=false;render()">${esc(t('refresh'))}</button></div>`)}${found}<div class="panel"><h3>${esc(t('p_inst'))} <span class="tag">${PR.installed.length}</span></h3>${inst}</div></div>`;
};
async function prScan() {
  $('stage').innerHTML = `<div class="page">${head('printers')}<div class="empty"><span class="spin"></span>${esc(t('p_scanning'))}</div></div>`;
  const d = await api('/api/printers/scan'); if (d.ok) { PR.found = d.found; PR.subnets = d.subnets; PR.installed = d.installed; PR.drivers = d.drivers; } else { PR.found = []; toast(d.message || 'Error', 'bad'); }
  render();
}
function prAdd(i) {
  const p = PR.found[i]; if (!PR.drivers.length) return toast(t('p_nodrv'));
  const def = PR.drivers.find(d => p.model && d.toLowerCase().includes(p.model.split(' ')[0].toLowerCase())) || PR.drivers[0];
  modal(`<div class="mh">${esc(t('p_add'))} <span class="tag ltr">${esc(p.ip)}</span></div><div class="mb"><label class="field"><span class="lab">${esc(t('p_name'))}</span><input id="pn" class="inp" value="${esc(p.model || ('Printer ' + p.ip))}"></label><label class="field"><span class="lab">${esc(t('p_drv'))}</span><select id="pd" class="sel">${PR.drivers.map(d => `<option ${d === def ? 'selected' : ''}>${esc(d)}</option>`).join('')}</select></label></div><div class="mf"><button class="btn ghost" onclick="closeModal()">${esc(t('cancel'))}</button><button class="btn pri" onclick="prDo(${i})">${esc(t('add'))}</button></div>`);
}
async function prDo(i) { const p = PR.found[i]; const r = await api('/api/printers/add', { ip: p.ip, ports: p.ports, name: $('pn').value, driver: $('pd').value }); closeModal(); toast(r.ok ? t('p_added') : (r.message || 'Error'), r.ok ? 'ok' : 'bad'); if (r.ok) { const d = await api('/api/printers/installed'); PR.installed = d.installed || []; p.installed = true; render(); } }

/* ================= BACKUP ================= */
const BK = { kind: 'folder', src: '', drive: '', dst: '', mode: 'copy', profile: 'turbo', enc: false, pw: '', vss: true, cloud: true, verify: true, incr: true, smart: true, op: 'copy', vmode: 'quick', pol: 'smart', excl: '', low: false, info: null, job: null, hist: [], last: null, timer: null };
const PROFS = [['store', 5, 1], ['turbo', 5, 2], ['fast', 4, 3], ['bal', 3, 4], ['max', 1, 5]];
const dots = n => '■'.repeat(n) + '<span style="opacity:.25">' + '■'.repeat(5 - n) + '</span>';
VIEWS.backup = async function () {
  if (!BK.info) { $('stage').innerHTML = `<div class="page">${head('backup')}<div class="empty"><span class="spin"></span>${esc(t('loading'))}</div></div>`; BK.info = await api('/api/backup/info'); if (BK.info.ok) { if (BK.info.drives.length && !BK.drive) BK.drive = BK.info.drives[0].letter; if (BK.info.job && BK.info.running && !BK.job) { BK.job = BK.info.job; startPoll(); } } if (S.view !== 'backup') return; }
  if (BK.job) return renderJob();
  const i = BK.info; if (!i.ok) { $('stage').innerHTML = `<div class="page">${head('backup')}<div class="note bad">${esc(i.message || 'Error')}</div></div>`; return; }
  const dr = i.drives || [];
  const tile = (d, sel, click) => { const used = Math.max(0, d.size - d.free), pct = d.size ? Math.round(used / d.size * 100) : 0; return `<button class="drv ${sel ? 'on' : ''}" onclick="${click}"><b>${esc(d.letter)} ${esc(d.label || '')}</b><small>${esc(d.type)} · ${esc(d.fs || '')}</small><div class="meter sm ${pct > 90 ? 'hot' : ''}"><i style="width:${pct}%"></i></div><small>${d.free} GB ${esc(t('b_free'))} / ${d.size} GB</small></button>`; };
  const srcBody = BK.kind === 'partition' ? `<div class="drvs" style="margin-top:14px">${dr.map(d => tile(d, BK.drive === d.letter, `bkSet('drive','${esc(d.letter)}')`)).join('')}</div><div class="hint">${esc(t('b_notep'))}</div>`
    : `<div class="row" style="margin-top:14px"><input class="inp ltr" style="flex:1" placeholder="${BK.kind === 'file' ? 'C:\\\\Users\\\\...\\\\file.ext' : 'C:\\\\Users\\\\...\\\\Folder'}" value="${esc(BK.src)}" oninput="BK.src=this.value"><button class="btn" onclick="bkBrowse('src','${BK.kind}')">${esc(t('browse'))}</button></div>`;
  const dstSel = l => BK.dst.toUpperCase().startsWith(l.toUpperCase());
  const arch = BK.mode === 'archive' ? `<span class="lab" style="margin-top:20px">${esc(t('b_prof'))}</span><div class="profs">${PROFS.map(p => `<button class="prof ${BK.profile === p[0] ? 'on' : ''}" onclick="bkSet('profile','${p[0]}')"><b>${esc(t('pr_' + p[0]))}</b><small>${esc(t('pr_' + p[0] + '_d'))}</small><div class="m"><span>${esc(t('b_speed'))}</span><em>${dots(p[1])}</em></div><div class="m"><span>${esc(t('b_ratio'))}</span><em>${dots(p[2])}</em></div></button>`).join('')}</div>
    <div class="hint" style="color:var(--${i.has7z ? 'ok' : 'warn'})">${esc(i.has7z ? t('b_7ok') : t('b_7no'))}</div>
    ${BK.profile === 'turbo' ? tog('smart', t('b_smart'), t('b_smart_d')) : ''}${tog('enc', t('b_enc'), '')}${BK.enc ? `<input class="inp ltr" type="password" autocomplete="new-password" placeholder="${esc(t('b_pw'))}" value="${esc(BK.pw)}" oninput="BK.pw=this.value" style="width:100%;margin-top:8px">` : ''}` : '';
  const mname = BK.mode === 'copy' ? t('b_copy') : t('b_arch') + ' / ' + t('pr_' + BK.profile);
  $('stage').innerHTML = `<div class="page">${head('backup', `<span class="tag">CPU ${i.cores}</span>`)}
   <div class="grid2" style="grid-template-columns:minmax(0,1fr) 330px;align-items:start"><div>
   <div class="panel"><h3>1 — ${esc(t('b_src'))}</h3><div class="pb"><div class="row">${[['folder'], ['file'], ['partition']].map(k => `<button class="btn sm ${BK.kind === k[0] ? 'solid' : 'ghost'}" onclick="bkSet('kind','${k[0]}')">${esc(t(k[0] === 'partition' ? 'b_part' : 'b_' + k[0]))}</button>`).join('')}</div>${srcBody}</div></div>
   <div class="panel"><h3>2 — ${esc(t('b_dst'))}</h3><div class="pb"><div class="drvs">${dr.map(d => tile(d, dstSel(d.letter), `bkQuick('${esc(d.letter)}')`)).join('')}</div><div class="row" style="margin-top:14px"><input class="inp ltr" style="flex:1" placeholder="E:\\\\Backup" value="${esc(BK.dst)}" oninput="BK.dst=this.value"><button class="btn" onclick="bkBrowse('dst','folder')">${esc(t('browse'))}</button></div></div></div>
   <div class="panel"><h3>3 — ${esc(t('b_method'))}</h3><div class="pb"><div class="choice" style="margin-bottom:14px"><button class="opt ${BK.op === 'copy' ? 'on' : ''}" onclick="bkSet('op','copy')"><span class="tag ac">${esc(t('b_op_copy_b'))}</span><b>${esc(t('b_op_copy'))}</b><span>${esc(t('b_op_copy_d'))}</span></button><button class="opt ${BK.op === 'move' ? 'on' : ''}" ${BK.kind === 'partition' ? 'disabled' : ''} onclick="bkSet('op','move')"><span class="tag warn">${esc(t('b_op_cut_b'))}</span><b>${esc(t('b_op_cut'))}</b><span>${esc(t('b_op_cut_d'))}</span></button></div><div class="choice"><button class="opt ${BK.mode === 'copy' ? 'on' : ''}" onclick="bkSet('mode','copy')"><span class="tag ac">${esc(t('b_copy_b'))}</span><b>${esc(t('b_copy'))}</b><span>${esc(t('b_copy_d'))}</span></button><button class="opt ${BK.mode === 'archive' ? 'on' : ''}" onclick="bkSet('mode','archive')"><span class="tag">${esc(t('b_arch_b'))}</span><b>${esc(t('b_arch'))}</b><span>${esc(t('b_arch_d'))}</span></button></div>${arch}</div></div>
   <div class="panel"><h3>4 — ${esc(t('b_opts'))}</h3><div class="pb">${tog('vss', t('b_vss'), '')}${tog('cloud', t('b_cloud'), t('b_cloud_d'))}${tog('verify', t('b_verify'), '')}${BK.verify && BK.mode === 'copy' && BK.op === 'copy' ? `<label class="field" style="margin:8px 0 0"><span class="lab">${esc(t('b_vmode'))}</span><select class="sel" onchange="BK.vmode=this.value">${[['quick', 'b_v_quick'], ['deep', 'b_v_deep']].map(p => `<option value="${p[0]}" ${BK.vmode === p[0] ? 'selected' : ''}>${esc(t(p[1]))}</option>`).join('')}</select></label>` : ''}${BK.op === 'move' && BK.mode === 'copy' ? tog('deepcut', t('b_deepcut'), t('b_deepcut_d')) : ''}${BK.mode === 'copy' ? `<label class="field" style="margin:8px 0 0"><span class="lab">${esc(t('b_pol'))}</span><select class="sel" onchange="BK.pol=this.value">${[['smart', 'b_pol_smart'], ['newer', 'b_pol_newer'], ['skip', 'b_pol_skip'], ['always', 'b_pol_always']].map(p => `<option value="${p[0]}" ${BK.pol === p[0] ? 'selected' : ''}>${esc(t(p[1]))}</option>`).join('')}</select></label>` : ''}<label class="field" style="margin:8px 0 0"><span class="lab">${esc(t('b_excl'))}</span><input class="inp ltr" placeholder="*.tmp, node_modules, Thumbs.db" value="${esc(BK.excl)}" oninput="BK.excl=this.value"></label>${tog('low', t('b_low'), t('b_low_d'))}</div></div></div>
   <div class="panel" style="position:sticky;top:20px"><h3>${esc(t('b_sum'))}</h3><div class="pb"><div class="kv"><b>${esc(t('b_src'))}</b><span class="ltr">${esc(BK.kind === 'partition' ? BK.drive : (BK.src || '-'))}</span></div><div class="kv"><b>${esc(t('b_dst'))}</b><span class="ltr">${esc(BK.dst || '-')}</span></div><div class="kv"><b>${esc(t('b_op'))}</b><span>${esc(BK.op === 'move' ? t('b_op_cut') : t('b_op_copy'))}</span></div><div class="kv"><b>${esc(t('b_method'))}</b><span>${esc(mname)}</span></div><button class="btn pri" style="width:100%;justify-content:center;margin-top:16px" onclick="bkStart()">${esc(t(BK.op === 'move' ? 'b_start_cut' : 'b_start'))}</button><div class="hint">${esc(t('b_tip'))}</div></div></div></div></div>`;
};
function tog(key, label, desc) { return `<div class="tg"><div><b>${esc(label)}</b>${desc ? `<small>${esc(desc)}</small>` : ''}</div><label class="sw"><input type="checkbox" ${BK[key] ? 'checked' : ''} onchange="BK.${key}=this.checked;render()"><span></span></label></div>`; }
function bkSet(k, v) { BK[k] = v; if (k === 'kind' && v === 'partition') BK.op = 'copy'; render(); }
function bkQuick(v) { BK.dst = v + '\\Backup'; render(); }
async function bkBrowse(target, kind) { const r = await api('/api/browse', { kind: kind === 'file' ? 'file' : 'folder' }); if (r.path) { BK[target] = r.path; render(); } }
async function bkStart() {
  if (BK.kind !== 'partition' && !BK.src.trim()) return toast(t('b_need_s'));
  if (!BK.dst.trim()) return toast(t('b_need_d'));
  if (BK.mode === 'archive' && BK.enc && !BK.pw) return toast(t('b_need_p'));
  if (BK.op === 'move' && !(await ask({ kind: 'danger', title: t('b_cut_t'), msg: t('b_cut_confirm') }))) return;
  const r = await api('/api/backup/start', { kind: BK.kind, src: BK.src, drive: BK.drive, dst: BK.dst, mode: BK.mode, profile: BK.profile, enc: BK.mode === 'archive' && BK.enc, pw: BK.pw, vss: BK.vss, cloud: BK.cloud, verify: BK.verify, incr: BK.pol !== 'always', smart: BK.smart, op: BK.op, pol: BK.pol, vmode: (BK.op === 'move' && BK.deepcut) ? 'deep' : BK.vmode, excl: BK.excl, low: BK.low });
  if (!r.ok) return toast(r.message || 'Error', 'bad');
  BK.job = r.id; BK.hist = []; BK.last = null; BK.pw = ''; render(); startPoll();
}
function startPoll() { stopPoll(); pollJob(); BK.timer = setInterval(pollJob, 1000); }
function stopPoll() { if (BK.timer) { clearInterval(BK.timer); BK.timer = null; } }
async function pollJob() {
  const s = await api('/api/backup/status', { id: BK.job }); if (!s || !s.state) return; BK.last = s;
  if (['done', 'error', 'cancelled'].includes(s.state)) stopPoll(); else if (s.state !== 'paused') { BK.hist.push(+s.speed || 0); if (BK.hist.length > 120) BK.hist.shift(); }
  if (S.view === 'backup' && BK.job) updateJob(s);
}
function renderJob() {
  $('stage').innerHTML = `<div class="page">${head('backup', `<span class="tag" id="jState">-</span>`)}<div id="jSame"></div>
   <div class="panel"><div class="pb"><div class="row between" style="align-items:flex-end;margin-bottom:16px"><div class="big"><span id="jPct">0</span><small>%</small></div><div style="text-align:end"><div id="jBytes" class="bytes"></div><div id="jPhase" class="hint" style="margin:4px 0 0"></div></div></div><div class="meter run" id="jBar"><i style="width:0"></i></div><div class="hint ltr" id="jDest" style="margin-top:12px"></div></div></div>
   <div class="stats"><div class="stat"><small>${esc(t('j_eta'))}</small><b id="jEta">-</b></div><div class="stat"><small>${esc(t('j_el'))}</small><b id="jEl">0:00</b></div><div class="stat"><small>${esc(t('j_sp'))}</small><b id="jSp">-</b></div><div class="stat"><small>${esc(t('j_avg'))}</small><b id="jAvg">-</b></div><div class="stat"><small>${esc(t('j_files'))}</small><b id="jFiles">-</b></div><div class="stat"><small>${esc(t('j_th'))}</small><b id="jTh">-</b></div></div>
   <div class="panel"><h3>${esc(t('j_chart'))} <span id="jPeak" class="tag"></span></h3><div class="chartw"><svg id="jChart" viewBox="0 0 600 100" preserveAspectRatio="none" style="width:100%;height:100px;display:block"></svg></div></div>
   <div class="panel"><h3>${esc(t('j_cur'))}</h3><div class="pb cur ltr" id="jCur"></div></div><div id="jDone"></div><div id="jErr"></div><div class="row" id="jCtl"></div></div>`;
  if (BK.last) updateJob(BK.last);
}
function updateJob(s) {
  if (!$('jPct')) return;
  const run = ['starting', 'scanning', 'copying', 'compressing', 'verifying'].includes(s.state), paused = s.state === 'paused', fin = ['done', 'error', 'cancelled'].includes(s.state);
  const pct = Math.max(0, Math.min(100, +s.percent || 0)), indet = s.state === 'scanning' || s.state === 'starting';
  $('jPct').textContent = indet ? '…' : pct.toFixed(pct < 10 ? 1 : 0);
  const bar = $('jBar'); bar.className = 'meter ' + (run ? 'run' : '') + (s.state === 'error' ? ' err' : '') + (s.state === 'done' ? ' ok' : ''); bar.firstChild.style.width = (indet ? 100 : pct) + '%';
  const sc = $('jState'); sc.textContent = t('s_' + s.state); sc.className = 'tag ' + (s.state === 'done' ? 'ok' : s.state === 'error' ? 'bad' : s.state === 'paused' || s.state === 'cancelled' ? 'warn' : 'ac');
  $('jBytes').textContent = s.bytesTotal > 0 ? fmtB(s.bytesDone) + ' / ' + fmtB(s.bytesTotal) : (s.state === 'scanning' ? (s.filesTotal || 0).toLocaleString() + ' ' + t('j_files') : '');
  $('jPhase').textContent = s.phase || ''; $('jDest').textContent = (s.mode === 'archive' ? '[ARCHIVE] ' : '[COPY] ') + (s.dest || '');
  $('jSame').innerHTML = (s.instant ? `<div class="note ok">${esc(t('j_instant'))}</div>` : '') + (s.sameDisk && !s.move ? `<div class="note">${esc(t('b_same'))}</div>` : '');
  $('jEta').textContent = fin ? (s.state === 'done' ? '0:00' : '-') : (s.eta >= 0 ? fmtT(s.eta) : t('j_calc')); $('jEl').textContent = fmtT(s.elapsed);
  $('jSp').innerHTML = (run || paused) && s.speed > 0 ? fmtBH(s.speed, '/s') : '-'; $('jAvg').innerHTML = s.avgSpeed > 0 ? fmtBH(s.avgSpeed, '/s') : '-';
  $('jFiles').innerHTML = s.filesTotal > 0 ? esc((s.filesDone || 0).toLocaleString()) + '<i>/ ' + esc(s.filesTotal.toLocaleString()) + '</i>' : '-'; $('jTh').innerHTML = esc(s.threads || '-') + '<i>/ ' + esc(s.errors || 0) + '</i>';
  $('jCur').innerHTML = (s.current || []).map(c => `<div>${esc(c)}</div>`).join('') || '<div style="opacity:.4">-</div>';
  const h = BK.hist, svg = $('jChart');
  if (h.length > 1) { const mx = Math.max(...h, 1), W = 600, H = 100, st = W / (h.length - 1); const pts = h.map((v, i) => (i * st).toFixed(1) + ',' + (H - 4 - (v / mx) * (H - 12)).toFixed(1)).join(' '); svg.innerHTML = `<polygon points="0,${H} ${pts} ${W},${H}" fill="var(--ac)" opacity=".18"/><polyline points="${pts}" fill="none" stroke="var(--ac)" stroke-width="2" vector-effect="non-scaling-stroke"/>`; $('jPeak').textContent = t('j_peak') + ' ' + fmtB(mx) + '/s'; }
  $('jErr').innerHTML = (s.errors > 0 || s.message) ? `<div class="note ${s.state === 'error' ? 'bad' : ''}"><b>${esc(t('j_det'))} (${s.errors || 0})</b>${s.message ? `<div style="margin:6px 0">${esc(s.message)}</div>` : ''}<div class="ltr" style="font-family:var(--mono);font-size:12px;max-height:140px;overflow:auto">${(s.errorSamples || []).map(e => `<div>${esc(e)}</div>`).join('')}</div></div>` : '';
  if (fin) {
    $('jDone').innerHTML = `<div class="stats"><div class="stat"><small>${esc(t('j_total'))}</small><b>${fmtT(s.elapsed)}</b></div><div class="stat"><small>${esc(t('j_avg'))}</small><b>${s.avgSpeed > 0 ? fmtBH(s.avgSpeed, '/s') : '-'}</b></div><div class="stat"><small>${esc(s.mode === 'archive' ? t('j_out') : t('j_files'))}</small><b>${s.mode === 'archive' ? fmtBH(s.outputSize) : (s.filesDone || 0).toLocaleString()}</b></div>${s.filesSkipped > 0 ? `<div class="stat"><small>${esc(t('j_skip'))}</small><b>${s.filesSkipped.toLocaleString()}</b></div>` : ''}${s.cloudSkipped > 0 ? `<div class="stat"><small>${esc(t('j_cloud'))}</small><b>${s.cloudSkipped.toLocaleString()}</b></div>` : ''}${s.move && !s.instant ? `<div class="stat"><small>${esc(t('j_srcdel'))}</small><b>${((s.srcDeleted || 0) + (s.renamed || 0)).toLocaleString()}</b></div>` : ''}${s.move && s.srcKept > 0 ? `<div class="stat"><small>${esc(t('j_srckept'))}</small><b>${s.srcKept.toLocaleString()}</b></div>` : ''}</div>`;
    $('jCtl').innerHTML = `<button class="btn pri" onclick="jobCtl('open')">${esc(t('j_open'))}</button><button class="btn" onclick="jobCtl('log')">${esc(t('j_log'))}</button><button class="btn" onclick="jobNew()">${esc(t('j_new'))}</button>`;
  } else { $('jDone').innerHTML = ''; $('jCtl').innerHTML = `<button class="btn" onclick="jobCtl('${paused ? 'resume' : 'pause'}')">${esc(paused ? t('j_resume') : t('j_pause'))}</button><button class="btn dng" onclick="jobCancel()">${esc(t('j_cancel'))}</button>`; }
}
async function jobCtl(a) { await api('/api/backup/control', { id: BK.job, action: a }); if (a === 'pause' || a === 'resume') pollJob(); }
function jobNew() { stopPoll(); BK.job = null; BK.last = null; BK.hist = []; render(); }

/* ================= DIALOGS (replace the browser's confirm box) ================= */
Object.assign(L, {
  dlg_confirm: ['Confirm', 'تأكيد'], dlg_warn: ['Warning', 'تحذير'], dlg_cancel: ['Cancel', 'إلغاء'], dlg_continue: ['Continue', 'متابعة'], dlg_close: ['Close', 'إغلاق'],
  d_confirm_t: ['Install all pending drivers?', 'تثبيت كل التعريفات المتاحة؟'], d_confirm_ok: ['Install now', 'ثبّت الآن'],
  b_cut_t: ['Delete the originals after copying?', 'حذف الأصل بعد النسخ؟'],
  df_confirm_t: ['Repair this disk?', 'إصلاح هذا القرص؟'], df_confirm_ok: ['Start repair', 'ابدأ الإصلاح'],
  j_confirm_m: ['The running operation will be stopped.', 'ستتوقف العملية الجارية.'], j_yes: ['Yes, cancel job', 'نعم، ألغِ العملية'], j_keep: ['Keep running', 'متابعة التنفيذ']
});
let dlgDone = null;
function ask(o) {
  return new Promise(res => {
    if (dlgDone) dlgDone(false);
    const k = o.kind || 'warn', box = $('dlg'), prev = document.activeElement;
    box.innerHTML = `<div class="dbox ${k}" role="alertdialog" aria-modal="true" aria-labelledby="dlgT"${o.msg ? ' aria-describedby="dlgM"' : ''}>
      <div class="dhead"><div class="dico" aria-hidden="true">${k === 'info' ? '?' : '!'}</div><div class="dtt"><small>${esc(t(k === 'danger' ? 'dlg_warn' : 'dlg_confirm'))}</small><h4 id="dlgT">${esc(o.title)}</h4></div></div>
      ${o.msg ? `<div class="dmsg" id="dlgM">${esc(o.msg)}</div>` : ''}
      <div class="dft"><button class="btn ghost" id="dlgNo">${esc(o.no || t('dlg_cancel'))}</button><button class="btn ${k === 'danger' ? 'dng fill' : 'pri'}" id="dlgYes">${esc(o.ok || t('dlg_continue'))}</button></div></div>`;
    box.classList.add('on');
    const key = e => {
      if (e.key === 'Escape') { e.preventDefault(); done(false); }
      else if (e.key === 'Tab') { const a = [$('dlgNo'), $('dlgYes')], i = a.indexOf(document.activeElement); e.preventDefault(); a[(i + (e.shiftKey ? -1 : 1) + 2) % 2].focus(); }
    };
    const done = v => { dlgDone = null; document.removeEventListener('keydown', key, true); box.classList.remove('on'); box.innerHTML = ''; try { prev && prev.focus && prev.focus(); } catch (e) { } res(v); };
    dlgDone = done;
    box.onmousedown = e => { if (e.target === box) done(false); };
    $('dlgNo').onclick = () => done(false); $('dlgYes').onclick = () => done(true);
    document.addEventListener('keydown', key, true);
    (k === 'danger' || o.safe ? $('dlgNo') : $('dlgYes')).focus();
  });
}
const askCancel = () => ask({ kind: 'warn', safe: true, title: t('j_confirm'), msg: t('j_confirm_m'), ok: t('j_yes'), no: t('j_keep') });
async function jobCancel() { if (await askCancel()) jobCtl('cancel'); }
const fmtBH = (n, suf) => { const s = fmtB(n), i = s.lastIndexOf(' '); return esc(s.slice(0, i)) + '<i>' + esc(s.slice(i + 1)) + (suf || '') + '</i>'; };

/* ================= NETWORK RESET: tabs + SPEED TEST (fast.com style) ================= */
Object.assign(L, {
  nr_repair: ['Repair', 'الإصلاح'], nr_speed: ['Speed test', 'اختبار السرعة'], nr_visits: ['Site visits report', 'تقرير زيارة المواقع'],
  vs_note: ['Scans the browser history (Chrome, Edge, Brave, Opera, Vivaldi, Firefox) of every user profile on this PC and the DNS cache, and reports ONLY whether the listed adult websites were visited: website, pages, visits and last visit. Nothing is blocked, changed or deleted, and full URLs are not stored in the report. Use it only on devices you are authorised to audit. Private/incognito browsing and cleared history are not recorded, so no result is not proof of no visits.', 'يفحص سجل التصفح (Chrome وEdge وBrave وOpera وVivaldi وFirefox) لكل مستخدمين هذا الجهاز وكاش DNS، ويُصدر تقريراً عن زيارة المواقع المدرجة فقط: الموقع وعدد الصفحات والزيارات وآخر زيارة. لا يتم حجب أو تعديل أو حذف أي شيء، ولا تُحفظ الروابط الكاملة في التقرير. استخدمه فقط على أجهزة مصرّح لك بفحصها. التصفح الخفي أو مسح السجل لا يظهران، لذلك عدم وجود نتيجة ليس دليلاً على عدم الزيارة.'], vs_run: ['Run visits report', 'إنشاء تقرير الزيارات'],
  sp_title: ['Your Internet speed is', 'سرعة الإنترنت لديك'], sp_more: ['Show more info', 'عرض المزيد من المعلومات'], sp_less: ['Hide more info', 'إخفاء المعلومات'], sp_refresh: ['Refresh', 'إعادة الاختبار'],
  sp_lat: ['Latency', 'زمن الاستجابة'], sp_unl: ['Unloaded', 'بدون ضغط'], sp_ld: ['Loaded', 'تحت الضغط'], sp_up: ['Upload', 'الرفع'], sp_cl: ['Client', 'العميل'], sp_sv: ['Server(s)', 'الخوادم'],
  sp_set: ['Settings', 'الإعدادات'], sp_data: ['Data usage', 'استهلاك البيانات'], sp_down: ['Downloaded', 'تم التنزيل'], sp_upl: ['Uploaded', 'تم الرفع'],
  sp_par: ['Parallel connections', 'الاتصالات المتوازية'], sp_dur: ['Test duration (seconds)', 'مدة الاختبار (بالثواني)'], sp_min: ['Min', 'الأدنى'], sp_max: ['Max', 'الأقصى'],
  sp_lul: ['Measure loaded latency during upload', 'قياس زمن الاستجابة أثناء الرفع'], sp_all: ['Always show all metrics', 'عرض كل المقاييس دائماً'], sp_save_cfg: ['Save config per device', 'حفظ الإعدادات على هذا الجهاز'],
  sp_reset: ['Reset', 'استعادة'], sp_save: ['Save', 'حفظ'], sp_unstable: ['Your network seems unstable', 'يبدو أن اتصالك غير مستقر'], sp_noserver: ['Could not reach our servers', 'تعذّر الوصول إلى خوادم الاختبار'], sp_prep: ['Preparing…', 'جارٍ التحضير…']
});
const NR = { tab: 'repair' };
const SP_DEF = { min: 3, max: 8, dmin: 5, dmax: 30, lul: true, all: false, save: false };
const SP = { cfg: spCfgLoad(), phase: 'idle', run: 0, ac: null, live: null, dl: 0, ul: null, latU: null, latL: null, latUL: null, client: null, servers: [], used: { d: 0, u: 0 }, more: false, set: false, draft: null, msg: '', started: false };
function spCfgLoad() { try { const j = JSON.parse(localStorage.getItem('jx-fast-cfg') || 'null'); if (j) return Object.assign({}, SP_DEF, j, { save: true }); } catch (e) { } return Object.assign({}, SP_DEF); }
const nrTabs = () => `<div class="seg">${[['repair', 'nr_repair'], ['speed', 'nr_speed'], ['visits', 'nr_visits']].map(x => `<button class="${NR.tab === x[0] ? 'on' : ''}" onclick="nrTab('${x[0]}')">${esc(t(x[1]))}</button>`).join('')}</div>`;
function nrTab(x) { if (NR.tab === x) return; NR.tab = x; if (x !== 'speed') spAbort(); render(); if (x === 'speed' && !SP.started) spRun(); }

const sleep = ms => new Promise(r => setTimeout(r, ms));
const med = a => { if (!a.length) return null; const s = a.slice().sort((x, y) => x - y); return s[s.length >> 1]; };
const subAc = p => { const c = new AbortController(); if (p.signal.aborted) c.abort(); else p.signal.addEventListener('abort', () => c.abort(), { once: true }); return c; };
const spDlUrl = (tg, n) => tg.cf ? `https://speed.cloudflare.com/__down?bytes=${n}` : tg.url.replace(/\/speedtest(\?|$)/, `/speedtest/range/0-${n}$1`);
const spUpUrl = tg => tg.cf ? 'https://speed.cloudflare.com/__up' : tg.url;
function spFetch(url, ms, ac) {
  const c = new AbortController(), tm = setTimeout(() => c.abort(), ms), on = () => c.abort();
  ac.signal.addEventListener('abort', on, { once: true });
  return fetch(url, { cache: 'no-store', signal: c.signal }).then(r => { if (!r.ok) throw new Error('HTTP ' + r.status); return r.arrayBuffer(); }).finally(() => { clearTimeout(tm); ac.signal.removeEventListener('abort', on); });
}
async function spPing(tg, ac) { const t0 = performance.now(); await spFetch(spDlUrl(tg, 1), 4000, ac); return performance.now() - t0; }
const spFmt = m => { m = +m || 0; if (m === 0) return ['0', 'Mbps']; if (m < 1 && m > 0) return [String(Math.round(m * 1000)), 'Kbps']; return [m < 10 ? m.toFixed(1) : String(Math.round(m)), 'Mbps']; };
const spMs = v => v == null ? '-' : `${Math.round(v)}<i>ms</i>`;
function spAbort() {
  SP.run++; try { SP.ac && SP.ac.abort(); } catch (e) { }
  if (SP.phase === 'init' || SP.phase === 'down') { SP.phase = 'idle'; SP.started = false; } else if (SP.phase === 'up') SP.phase = 'done';
}
function spRate(smp, a, b) { const g = x => { let k = smp.length - 1; while (k > 0 && smp[k][0] > x) k--; return smp[k]; }; const p = g(a), q = g(b), dt = (q[0] - p[0]) / 1000; return dt > 0.2 ? (q[1] - p[1]) * 8 / dt / 1e6 : 0; }
/* Runs one measurement phase. start(spawn) launches workers; read() returns total bytes so far. */
function spMeasure(run, pc, o) {
  return new Promise(resolve => {
    const t0 = performance.now(), smp = [[0, 0]], lat = []; let ended = false, workers = 0, lastAdd = 0, lastCur = 0, hasLat = !!o.ping;
    const fin = r => { if (ended) return; ended = true; clearInterval(tick); try { pc.abort(); } catch (e) { } if (r) r.lat = med(lat.slice(2)); resolve(r); };
    const live = () => !ended && run === SP.run;
    const spawn = () => { o.worker(workers++, live, () => fin(null)); };
    if (hasLat) (async () => { while (live()) { try { const v = await spPing(o.ping, pc); if (live()) lat.push(v); } catch (e) { } await sleep(300); } })();
    const tick = setInterval(() => {
      if (run !== SP.run) return fin(null);
      const now = performance.now() - t0, bytes = o.bytes(); smp.push([now, bytes]);
      const cur = now < 1500 ? spRate(smp, 0, now) : spRate(smp, now - 2000, now);
      o.onSpeed(cur);
      if (workers < o.max && now > 1200 && now - lastAdd > 1500 && cur > lastCur * 1.12) { spawn(); lastAdd = now; lastCur = cur; }
      if (now > 8000 && bytes === 0) return fin(null);
      if (now >= o.dmin * 1000) {
        const w = [spRate(smp, now - 3000, now - 2000), spRate(smp, now - 2000, now - 1000), spRate(smp, now - 1000, now)], mx = Math.max.apply(null, w), mn = Math.min.apply(null, w);
        if (mx > 0 && (mx - mn) / mx < 0.05) return fin({ speed: (w[0] + w[1] + w[2]) / 3, unstable: false });
      }
      if (now >= o.dmax * 1000) return fin({ speed: spRate(smp, now - 3000, now), unstable: true });
    }, 100);
    for (let i = 0; i < Math.max(1, Math.min(o.max, o.min)); i++) spawn();
  });
}
function spDown(run, ac, live) {
  const pc = subAc(ac), c = SP.cfg; let bytes = 0;
  return spMeasure(run, pc, {
    min: c.min, max: Math.max(c.min, c.max), dmin: c.dmin, dmax: Math.max(c.dmin, c.dmax), ping: live[0], bytes: () => bytes,
    onSpeed: v => { SP.dl = v; spUi(); },
    worker: async (ix, alive, giveUp) => {
      let errs = 0;
      while (alive()) {
        try {
          const r = await fetch(spDlUrl(live[ix % live.length], 26214400), { cache: 'no-store', signal: pc.signal }); if (!r.ok) throw new Error('HTTP ' + r.status);
          const rd = r.body.getReader();
          for (; ;) { const o = await rd.read(); if (o.done) break; bytes += o.value.length; SP.used.d += o.value.length; if (!alive()) { try { rd.cancel(); } catch (e) { } break; } }
        } catch (e) { if (!alive()) return; if (++errs > 8 && bytes === 0) return giveUp(); await sleep(250); }
      }
    }
  });
}
function spUp(run, ac, live) {
  const pc = subAc(ac), c = SP.cfg, chunk = new Uint8Array(65536); try { crypto.getRandomValues(chunk); } catch (e) { }
  const blob = new Blob(Array(64).fill(chunk)); let bytes = 0;
  return spMeasure(run, pc, {
    min: 3, max: 4, dmin: Math.min(c.dmin, 5), dmax: Math.min(Math.max(c.dmax, 8), 15), ping: c.lul ? live[0] : null, bytes: () => bytes,
    onSpeed: () => { },
    worker: async (ix, alive, giveUp) => {
      let errs = 0;
      while (alive()) {
        const ok = await new Promise(done => {
          const x = new XMLHttpRequest(); let last = 0;
          x.open('POST', spUpUrl(live[ix % live.length]));
          x.upload.onprogress = e => { const d = e.loaded - last; last = e.loaded; bytes += d; SP.used.u += d; };
          x.onload = () => done(x.status < 400); x.onerror = x.ontimeout = x.onabort = () => done(false);
          pc.signal.addEventListener('abort', () => x.abort(), { once: true }); x.send(blob);
        });
        if (!ok) { if (!alive()) return; if (++errs > 3 && bytes === 0) return giveUp(); await sleep(250); }
      }
    }
  });
}
async function spRun() {
  spAbort();
  const run = ++SP.run, ac = SP.ac = new AbortController(), alive = () => run === SP.run;
  Object.assign(SP, { phase: 'init', started: true, dl: 0, ul: null, latU: null, latL: null, latUL: null, msg: '', more: !!SP.cfg.all, used: { d: 0, u: 0 }, live: null });
  spUi();
  let live = [], cf = { cf: true, city: 'Cloudflare', country: '' };
  const tg = await api('/api/speed/targets'); if (!alive()) return;
  if (tg && tg.ok) {
    SP.client = tg.client || null;
    const arr = [].concat(tg.targets || []).filter(x => x && x.url);
    live = (await Promise.all(arr.map(async x => { try { await spPing(x, ac); const a = []; for (let i = 0; i < 3; i++) a.push(await spPing(x, ac)); x.rtt = med(a); return x; } catch (e) { return null; } }))).filter(Boolean);
  }
  if (!alive()) return;
  if (!live.length) {
    try {
      cf.rtt = await spPing(cf, ac); live = [cf];
      if (!SP.client) { try { const m = await (await fetch('https://speed.cloudflare.com/meta', { cache: 'no-store', signal: ac.signal })).json(); SP.client = { ip: m.clientIp, isp: m.asOrganization, city: m.city, country: m.country }; } catch (e) { } }
    } catch (e) { }
  }
  if (!alive()) return;
  if (!live.length) { SP.phase = 'fail'; SP.msg = 'sp_noserver'; spUi(); return; }
  SP.live = live; SP.latU = Math.min.apply(null, live.map(x => x.rtt));
  SP.servers = [...new Set(live.map(x => [x.city, x.country].filter(Boolean).join(', ')).filter(Boolean))];
  SP.phase = 'down'; spUi();
  const r = await spDown(run, ac, live); if (!alive()) return;
  if (!r) { SP.phase = 'fail'; SP.msg = 'sp_noserver'; spUi(); return; }
  SP.dl = r.speed; SP.latL = r.lat; SP.msg = r.unstable ? 'sp_unstable' : ''; SP.phase = 'done'; spUi();
  if (SP.more) spUpload();
}
async function spUpload() {
  if (SP.phase !== 'done' || SP.ul != null || !SP.live) return;
  const run = SP.run, ac = SP.ac, alive = () => run === SP.run; SP.phase = 'up'; spUi();
  let r = await spUp(run, ac, SP.live); if (!alive()) return;
  if (!r && !SP.live[0].cf) { try { const cf = { cf: true }; await spPing(cf, ac); r = await spUp(run, ac, [cf]); if (!alive()) return; } catch (e) { } }
  SP.ul = r ? r.speed : -1; SP.latUL = r ? r.lat : null; SP.phase = 'done'; spUi();
}
function spMore() { SP.more = !SP.more; spUi(); if (SP.more) spUpload(); }
function spSet(on) { SP.set = on; SP.draft = on ? Object.assign({}, SP.cfg) : null; spDraw(); }
function spField(k, v) { const n = Math.max(1, Math.min(k === 'min' || k === 'max' ? 16 : 120, parseInt(v, 10) || 1)); SP.draft[k] = n; }
function spSave() {
  const d = SP.draft; if (d.min > d.max) d.max = d.min; if (d.dmin > d.dmax) d.dmax = d.dmin; SP.cfg = d;
  try { if (d.save) localStorage.setItem('jx-fast-cfg', JSON.stringify(d)); else localStorage.removeItem('jx-fast-cfg'); } catch (e) { }
  spSet(false);
}
function spReset() { SP.draft = Object.assign({}, SP_DEF); spDraw(); }
const spIcon = '<svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12a9 9 0 1 1-3-6.7"/><path d="M21 4v5h-5"/></svg>';
const spGear = '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z"/></svg>';
function spSettingsHtml() {
  const d = SP.draft, num = (k, v) => `<input class="inp" type="number" min="1" value="${v}" onchange="spField('${k}',this.value)">`, ck = (k, l) => `<label class="ck"><input type="checkbox" ${d[k] ? 'checked' : ''} onchange="SP.draft.${k}=this.checked"><span>${esc(t(l))}</span></label>`;
  return `<div class="fs"><h4>${esc(t('sp_set'))}</h4>
    <div class="u"><span>${esc(t('sp_data'))}</span><span>${esc(t('sp_down'))}<b id="spUd">0 B</b></span><span>${esc(t('sp_upl'))}<b id="spUu">0 B</b></span></div>
    <div class="g"><span>${esc(t('sp_par'))}</span><label>${esc(t('sp_min'))} ${num('min', d.min)}</label><label>${esc(t('sp_max'))} ${num('max', d.max)}</label></div>
    <div class="g"><span>${esc(t('sp_dur'))}</span><label>${esc(t('sp_min'))} ${num('dmin', d.dmin)}</label><label>${esc(t('sp_max'))} ${num('dmax', d.dmax)}</label></div>
    ${ck('lul', 'sp_lul')}${ck('all', 'sp_all')}${ck('save', 'sp_save_cfg')}
    <div class="ba"><button class="btn sm ghost" onclick="spReset()">${esc(t('sp_reset'))}</button><button class="btn sm ghost" onclick="spSet(false)">${esc(t('dlg_cancel'))}</button><button class="btn sm pri" onclick="spSave()">${esc(t('sp_save'))}</button></div></div>`;
}
function spView() { return `<div class="fast" id="fast"><div id="spTop"></div><div id="spSet"></div></div>`; }
function spDraw() { if ($('fast')) { $('spTop').innerHTML = spTopHtml(); $('spSet').innerHTML = SP.set ? spSettingsHtml() : ''; spUi(); } }
function spTopHtml() {
  return `<div class="fl" id="spLbl"></div><div class="fn" id="spFn"><b id="spNum">0</b><span class="fu" id="spUnit">Mbps</span></div><div class="fmsg" id="spMsg"></div>
  <div class="fact"><button class="fbtn" id="spMoreB" onclick="spMore()"></button><button class="fcirc" id="spRe" onclick="spRun()" title="${esc(t('sp_refresh'))}" aria-label="${esc(t('sp_refresh'))}">${spIcon}</button></div>
  <div class="fm" id="spBox"><div class="fc"><h5>${esc(t('sp_lat'))}</h5><div class="fr"><em>${esc(t('sp_unl'))}</em><b id="spLU">-</b></div><div class="fr"><em>${esc(t('sp_ld'))}</em><b id="spLL">-</b></div></div>
  <div class="fc"><h5>${esc(t('sp_up'))}</h5><div class="fr"><b id="spUL">-</b></div></div>
  <div class="fc"><h5>${esc(t('sp_cl'))}</h5><div class="fr"><span id="spCl" class="ltr">-</span></div></div><div class="fc"><h5>${esc(t('sp_sv'))}</h5><div class="fr"><span id="spSv" class="ltr">-</span></div></div></div>
  <div class="fft"><button class="flink" onclick="spSet(${!SP.set})">${spGear}<span>${esc(t('sp_set'))}</span></button></div>`;
}
function spUi() {
  if (!$('fast')) return;
  if (!$('spNum')) { $('spTop').innerHTML = spTopHtml(); }
  const ph = SP.phase, done = ph === 'done' || ph === 'up', fail = ph === 'fail', [n, u] = spFmt(SP.dl);
  $('spLbl').textContent = t('sp_title'); $('spNum').textContent = n; $('spNum').className = n.replace('.', '').length >= 4 ? 'd4' : n.replace('.', '').length === 3 ? 'd3' : ''; $('spUnit').textContent = u;
  $('spFn').className = 'fn' + (done ? ' ok' : '');
  const m = $('spMsg'); m.textContent = SP.msg ? t(SP.msg) : ''; m.className = 'fmsg' + (SP.msg === 'sp_unstable' ? ' w' : '');
  const mb = $('spMoreB'); mb.style.display = done ? '' : 'none'; mb.textContent = t(SP.more ? 'sp_less' : 'sp_more');
  const re = $('spRe'); re.style.display = (done || fail) ? '' : 'none'; re.className = 'fcirc' + (ph === 'up' ? ' busy' : '');
  $('spBox').className = 'fm' + (done && SP.more ? ' on' : '');
  $('spLU').innerHTML = spMs(SP.latU); $('spLL').innerHTML = spMs(SP.latL != null ? SP.latL : null);
  const ul = SP.ul, [un, uu] = spFmt(ul > 0 ? ul : 0);
  $('spUL').innerHTML = ul == null ? (ph === 'up' ? '&hellip;' : '-') : ul < 0 ? '-' : `${esc(un)}<i>${uu}</i>`;
  const c = SP.client; $('spCl').textContent = c ? [[c.city, c.country].filter(Boolean).join(', '), c.isp, c.ip].filter(Boolean).join(' • ') || '-' : '-';
  $('spSv').textContent = SP.servers.length ? SP.servers.join(' | ') : '-';
  if ($('spUd')) { $('spUd').textContent = fmtB(SP.used.d); $('spUu').textContent = fmtB(SP.used.u); }
}

/* ================= REPORT TOOLS (generic framework) ================= */
const TS = {};
const ts = k => TS[k] || (TS[k] = { phase: 'idle', job: null, st: null, res: null, timer: null, o: {} });
const vlabel = s => t('v_' + (s || 'info'));
async function toolStart(tool, opts, next) {
  const T = ts(tool); const r = await api('/api/tool/run', { tool, opts }); if (!r.ok) return toast(r.message || 'Error', 'bad');
  T.job = r.id; T.phase = 'run'; T.st = null; T.res = null; T.next = next || 'end'; T.opts = opts; render();
  clearInterval(T.timer); T.timer = setInterval(() => toolPoll(tool), 700); toolPoll(tool);
}
async function toolPoll(tool) {
  const T = ts(tool); const s = await api('/api/tool/status', { id: T.job }); if (!s || !s.state) return; T.st = s;
  if (['done', 'error', 'cancelled'].includes(s.state)) {
    clearInterval(T.timer); T.timer = null;
    if (s.state === 'done') { T.res = await api('/api/tool/result', { id: T.job }); T.phase = T.next; if (TOOLS[tool] && TOOLS[tool].after) TOOLS[tool].after(T); }
    else T.phase = 'fail';
    if (S.view === tool) render();
  } else if (S.view === tool && $('tpPct')) tpUpdate(T);
}
async function toolCancel(tool) { const T = ts(tool); if (await askCancel()) await api('/api/tool/control', { id: T.job, action: 'cancel' }); }
function runPanel(T) {
  return `<div class="panel"><h3>${esc(t('t_phase'))} <button class="btn sm dng" onclick="toolCancel(S.view)">${esc(t('j_cancel'))}</button></h3><div class="pb"><div class="row between" style="align-items:flex-end;margin-bottom:14px"><div class="big"><span id="tpPct">0</span><small>%</small></div><div style="text-align:end"><div id="tpPhase" style="font-weight:600"></div><div id="tpDet" class="hint ltr" style="margin:4px 0 0;max-width:420px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap"></div></div></div><div class="meter run" id="tpBar"><i style="width:0"></i></div><div class="hint">${esc(t('j_el'))}: <span id="tpEl" style="font-family:var(--mono)">0:00</span></div></div></div>`;
}
function tpUpdate(T) { const s = T.st; if (!$('tpPct')) return; $('tpPct').textContent = Math.round(s.percent || 0); $('tpBar').firstChild.style.width = (s.percent || 0) + '%'; $('tpPhase').textContent = s.phase || ''; $('tpDet').textContent = s.detail || ''; $('tpEl').textContent = fmtT(s.elapsed); }
function reportView(r) {
  if (!r || !r.verdicts) return '';
  const v = r.verdicts.map(x => `<div class="vd ${esc(x.status)}"><span class="tag ${esc(x.status)}">${esc(vlabel(x.status))}</span><b>${esc(x.name)}</b><span>${esc(x.detail)}</span></div>`).join('');
  const secs = r.sections.map(s => `<div class="panel"><h3>${esc(s.title)} <span class="tag">${s.rows.length}</span></h3><div class="tw"><table class="tbl"><tr>${s.cols.map(c => `<th>${esc(c)}</th>`).join('')}</tr>${s.rows.map(row => `<tr>${row.map(c => `<td>${esc(c)}</td>`).join('')}</tr>`).join('')}</table></div>${s.note ? `<div class="pb hint">${esc(s.note)}</div>` : ''}</div>`).join('');
  return `${v ? `<div class="panel"><h3>${esc(t('t_summary'))}</h3>${v}</div>` : ''}${secs}`;
}
function dlBar(tool) {
  const T = ts(tool); if (!T.res || !T.res.title) return '';
  return `<div class="row"><span class="lab" style="margin:0">${esc(t('t_dl'))}</span><button class="btn sm" onclick="repDl('${tool}','html')">${esc(t('t_html'))}</button><button class="btn sm" onclick="repDl('${tool}','txt')">${esc(t('t_txt'))}</button><button class="btn sm" onclick="repDl('${tool}','csv')">${esc(t('t_csv'))}</button></div>`;
}
function failView(T) { return `<div class="note bad"><b>${esc(t('t_fail'))}</b><div>${esc((T.st && T.st.message) || (T.st && T.st.state === 'cancelled' ? t('s_cancelled') : ''))}</div></div><button class="btn" onclick="ts(S.view).phase='idle';render()">${esc(t('back'))}</button>`; }
function repDl(tool, fmt) {
  const r = ts(tool).res; const base = (r.title || tool).replace(/\W+/g, '_') + '_' + (r.host || '') + '_' + (r.generated || '').replace(/\W+/g, '').slice(0, 12);
  if (fmt === 'html') dl(base + '.html', 'text/html', repHtml(r)); else if (fmt === 'txt') dl(base + '.txt', 'text/plain', repTxt(r)); else dl(base + '.csv', 'text/csv', repCsv(r));
}
function repTxt(r) {
  const out = [r.title.toUpperCase(), 'Host: ' + r.host + '   Generated: ' + r.generated, '='.repeat(72), ''];
  r.verdicts.forEach(v => out.push('[' + v.status.toUpperCase().padEnd(4) + '] ' + v.name + ': ' + v.detail)); out.push('');
  r.sections.forEach(s => { out.push('== ' + s.title + ' =='); out.push(s.cols.join(' | ')); s.rows.forEach(x => out.push(x.join(' | '))); if (s.note) out.push('Note: ' + s.note); out.push(''); });
  return out.join('\r\n');
}
function repCsv(r) {
  const q = x => '"' + String(x == null ? '' : x).replace(/"/g, '""') + '"', out = [];
  out.push(q(r.title) + ',' + q(r.host) + ',' + q(r.generated)); out.push(''); out.push(['Status', 'Item', 'Detail'].map(q).join(','));
  r.verdicts.forEach(v => out.push([v.status, v.name, v.detail].map(q).join(',')));
  r.sections.forEach(s => { out.push(''); out.push(q(s.title)); out.push(s.cols.map(q).join(',')); s.rows.forEach(x => out.push(x.map(q).join(','))); });
  return out.join('\r\n');
}
function repHtml(r) {
  const c = { ok: '#2E7D4F', warn: '#B7791F', bad: '#C0392B', info: '#4F5D75' };
  const v = r.verdicts.map(x => `<div class="v" style="border-left-color:${c[x.status] || c.info}"><i style="color:${c[x.status] || c.info}">${esc(x.status)}</i><b>${esc(x.name)}</b><span>${esc(x.detail)}</span></div>`).join('');
  const s = r.sections.map(x => `<h2>${esc(x.title)}</h2><table><tr>${x.cols.map(h => `<th>${esc(h)}</th>`).join('')}</tr>${x.rows.map(row => `<tr>${row.map(d => `<td>${esc(d)}</td>`).join('')}</tr>`).join('')}</table>${x.note ? `<p class="n">${esc(x.note)}</p>` : ''}`).join('');
  return `<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><title>${esc(r.title)} - ${esc(r.host)}</title><style>body{font:14px/1.55 'IBM Plex Sans','Segoe UI',Tahoma,sans-serif;background:#EEEBE3;color:#17150F;margin:0;padding:40px}main{max-width:1040px;margin:auto}h1{font-size:30px;letter-spacing:-1px;margin:0 0 4px;border-bottom:2px solid #17150F;padding-bottom:14px}.m{font:12px Consolas,monospace;color:#5B574C;margin:10px 0 26px}h2{font:600 11px Consolas,monospace;letter-spacing:.14em;text-transform:uppercase;color:#5B574C;margin:30px 0 8px}.v{display:grid;grid-template-columns:70px 190px 1fr;gap:14px;padding:11px 14px;background:#F7F5EF;border:1px solid #D3CEBF;border-left:4px solid;margin-bottom:-1px}.v i{font:600 10px Consolas,monospace;text-transform:uppercase;letter-spacing:.1em}table{width:100%;border-collapse:collapse;background:#F7F5EF;border:1px solid #D3CEBF}th{font:500 10px Consolas,monospace;letter-spacing:.12em;text-transform:uppercase;color:#8C877A;text-align:left;padding:8px 12px;border-bottom:1px solid #17150F}td{padding:7px 12px;border-bottom:1px solid #D3CEBF;vertical-align:top;word-break:break-word}.n{color:#8C877A;font-size:12px}footer{margin-top:40px;font:11px Consolas,monospace;color:#8C877A}@media print{body{background:#fff;padding:0}}</style></head><body><main><h1><img src="${PLANET}" width="34" height="34" style="vertical-align:-6px;margin-inline-end:12px" alt="">${esc(r.title)}</h1><div class="m">${esc(r.host)}  /  ${esc(r.generated)}</div>${v}${s}<footer>JupiterOX</footer></main></body></html>`;
}

/* tool definitions: idle form + optional hook */
const PLANET = 'data:image/png;base64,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';
const TOOLS = {
  device: { form: T => simpleForm('dv_run') }, upgrade: { form: T => simpleForm('up_run') },
  forensic: { form: T => `<div class="note ok">${esc(t('fo_note'))}</div>${simpleForm('fo_run')}` },
  netreset: { form: T => { const st = ['winsock', 'ip', 'release', 'flush', 'reg', 'arp', 'proxy', 'ad', 'sites'], on = T.o.steps || ['winsock', 'ip', 'release', 'flush', 'reg', 'arp', 'proxy', 'sites']; T.o.steps = on;
      if (NR.tab === 'speed') return nrTabs() + spView();
      if (NR.tab === 'visits') return nrTabs() + `<div class="note">${esc(t('vs_note'))}</div><button class="btn pri" onclick="toolStart('netreset',{steps:[],mode:'visits'},'end')">${esc(t('vs_run'))}</button>`;
      return nrTabs() + `<div class="note">${esc(t('r_warn'))}</div><div class="panel"><h3>${esc(t('r_steps'))}</h3><div class="pb">${st.map(x => `<div class="tg"><b>${esc(t('r_' + x))}</b><label class="sw"><input type="checkbox" ${on.includes(x) ? 'checked' : ''} onchange="nrTog('${x}',this.checked)"><span></span></label></div>`).join('')}</div></div><button class="btn pri" onclick="nrRun()">${esc(t('r_run'))}</button>`; } },
  cleaner: { after: T => { if (T.opts.action === 'scan' && T.res && T.res.extra) { T.cats = T.res.extra.categories; T.disk = T.res.extra.disk; T.sel = new Set(T.cats.filter(c => c.def).map(c => c.id)); } }, form: T => `<div class="panel"><div class="pb"><label class="field" style="max-width:320px"><span class="lab">${esc(t('c_age'))}</span><select class="sel" onchange="ts('cleaner').o.age=+this.value">${[[0, 'c_a0'], [1, 'c_a1'], [24, 'c_a24'], [168, 'c_a168']].map(a => `<option value="${a[0]}" ${(T.o.age || 0) === a[0] ? 'selected' : ''}>${esc(t(a[1]))}</option>`).join('')}</select></label><button class="btn pri" onclick="clScan()">${esc(t('c_scan'))}</button></div></div>` },
  organizer: { after: T => { if (T.opts.action === 'plan') { T.plan = T.res && T.res.extra; } else ORG.info = null; }, form: T => orgForm(T) },
  license: { form: T => '' },
  eraser: { after: T => { const a = T.opts.action; if (a === 'analyze') { T.plan = T.res && T.res.extra; ER.left = new Set(); ER.confirm = ''; } else if (a === 'programs') { PG.list = pgArr(T.res && T.res.extra && T.res.extra.programs); PG.sel = new Set(); } else if (a === 'pgplan') { T.plan = T.res && T.res.extra; PG.left = new Set(pgArr(T.plan && T.plan.cands).filter(c => c.conf === 'sure').map(c => c.id)); ER.confirm = ''; } else if (a === 'pgerase') { PG.list = null; PG.auto = false; } }, form: T => ER.mode === 'files' ? erForm(T) : (PG.list ? pgList(T) : pgIdle(T)) },
  diskfix: { after: T => { if (T.opts.action === 'scan' && T.res && T.res.extra) { T.plan = T.res.extra; T.pick = {}; (T.plan.items || []).forEach(i => T.pick[i.key] = new Set(i.rec || [])); } }, form: T => dfForm(T) }
};
const simpleForm = k => `<button class="btn pri" onclick="toolStart(S.view,{},'end')">${esc(t(k))}</button>`;
function nrTog(x, on) { const T = ts('netreset'); T.o.steps = T.o.steps.filter(s => s !== x); if (on) T.o.steps.push(x); }
function nrRun() { const T = ts('netreset'); if (!T.o.steps.length) return; spAbort(); const m = { flush: 'flushdns', reg: 'regdns', ad: 'adapters' }; toolStart('netreset', { steps: T.o.steps.map(x => m[x] || x) }, 'end'); }
Object.keys(TOOLS).forEach(k => VIEWS[k] = function () { toolView(k); });
function toolView(k) {
  const T = ts(k); let body = '';
  if (k === 'license') return licView();
  if (T.phase === 'idle') body = TOOLS[k].form(T);
  else if (T.phase === 'run') body = runPanel(T);
  else if (T.phase === 'fail') body = failView(T);
  else if (T.phase === 'cats') body = clCats(T);
  else if (T.phase === 'preview') body = orgPreview(T);
  else if (T.phase === 'erplan') body = erPlan(T);
  else if (T.phase === 'pglist') body = pgList(T);
  else if (T.phase === 'pgplan') body = pgPlan(T);
  else if (T.phase === 'dfplan') body = dfPlan(T);
  else body = `${dlBar(k)}<div style="height:16px"></div>${reportView(T.res)}${endButtons(k, T)}`;
  $('stage').innerHTML = `<div class="page">${head(k)}${body}</div>`;
  if (T.phase === 'run' && T.st) tpUpdate(T);
  if (k === 'netreset' && T.phase === 'idle' && NR.tab === 'speed') spUi();
}
function endButtons(k, T) {
  let b = `<button class="btn" onclick="ts('${k}').phase='idle';render()">${esc(t('again'))}</button>`;
  if (k === 'offline' && T.res && T.res.extra && T.res.extra.dest) b = `<button class="btn pri" onclick="api('/api/open-folder',{path:'${T.res.extra.dest.replace(/\\/g, '\\\\')}'})">${esc(t('of_open'))}</button> ` + b;
  if (k === 'diskfix') b = `<button class="btn pri" onclick="dfScan()">${esc(t('df_scan'))}</button> ` + b;
  if (k === 'organizer' && T.res && T.res.extra && T.res.extra.logId) b = `<button class="btn dng" onclick="orgUndo('${T.res.extra.logId}')">${esc(t('o_undo'))}</button> ` + b;
  if (k === 'organizer' && T.res && T.res.extra && T.res.extra.csv) b = `<button class="btn" onclick="orgCsv()">CSV (undo log)</button> ` + b;
  return `<div class="row" style="margin-top:6px">${b}</div>`;
}

/* ---- cleaner ---- */
function clScan() { toolStart('cleaner', { action: 'scan', minAgeHours: ts('cleaner').o.age || 0 }, 'cats'); }
function clCats(T) {
  const tot = T.cats.filter(c => T.sel.has(c.id)).reduce((a, c) => a + c.bytes, 0);
  return `<div class="stats"><div class="stat"><small>${esc(t('c_total'))}</small><b>${fmtBH(tot)}</b></div><div class="stat"><small>${esc(t('c_free'))}</small><b>${fmtBH(T.disk.free)}</b></div></div>
  <div class="panel">${T.cats.map(c => `<div class="cat ${T.sel.has(c.id) ? 'sel' : ''}" onclick="clTog('${c.id}')"><div class="cb">&#10003;</div><div class="n">${esc(c.label)}${c.note ? `<small>${esc(c.note)}</small>` : ''}</div><div class="sz">${c.nosize ? '-' : fmtB(c.bytes)}</div><span class="tag ${c.risk === 'caution' ? 'bad' : c.risk === 'low' ? 'warn' : 'ok'}">${esc(t('c_' + c.risk))}</span></div>`).join('')}</div>
  <div class="panel"><div class="pb">${tog2('exp', t('c_exp'))}</div></div>
  <div class="row"><button class="btn pri" onclick="clRun()" ${tot || T.cats.some(c => c.nosize && T.sel.has(c.id)) ? '' : 'disabled'}>${esc(t('c_clean'))}</button><button class="btn" onclick="ts('cleaner').phase='idle';render()">${esc(t('back'))}</button></div>`;
}
function tog2(key, label) { const T = ts(S.view); return `<div class="tg"><b>${esc(label)}</b><label class="sw"><input type="checkbox" ${T.o[key] ? 'checked' : ''} onchange="ts(S.view).o.${key}=this.checked"><span></span></label></div>`; }
function clTog(id) { const T = ts('cleaner'); T.sel.has(id) ? T.sel.delete(id) : T.sel.add(id); render(); }
function clRun() { const T = ts('cleaner'); toolStart('cleaner', { action: 'clean', categories: [...T.sel], minAgeHours: T.o.age || 0, restartExplorer: !!T.o.exp }, 'end'); }

/* ---- organizer ---- */
const ORG = { info: null };
function orgForm(T) {
  if (!ORG.info) { api('/api/tool/info', {}).then(d => { ORG.info = d; if (S.view === 'organizer') render(); }); return `<div class="empty"><span class="spin"></span>${esc(t('loading'))}</div>`; }
  const f = ORG.info.folders || {}, names = [['downloads', 'f_dl'], ['desktop', 'f_dt'], ['documents', 'f_doc'], ['pictures', 'f_pic'], ['videos', 'f_vid'], ['music', 'f_mus']];
  const logs = (ORG.info.logs || []);
  return `<div class="panel"><h3>${esc(t('o_folder'))}</h3><div class="pb"><div class="row" style="margin-bottom:12px">${names.map(n => f[n[0]] ? `<button class="btn sm ${T.o.folder === f[n[0]] ? 'solid' : 'ghost'}" onclick="ts('organizer').o.folder=ORG.info.folders['${n[0]}'];render()">${esc(t(n[1]))}</button>` : '').join('')}</div>
   <div class="row"><input class="inp ltr" style="flex:1" value="${esc(T.o.folder || '')}" oninput="ts('organizer').o.folder=this.value"><button class="btn" onclick="orgBrowse()">${esc(t('browse'))}</button></div></div></div>
   <div class="panel"><div class="pb grid2"><label class="field" style="margin:0"><span class="lab">${esc(t('o_style'))}</span><select class="sel" onchange="ts('organizer').o.style=this.value">${[['category', 'o_s1'], ['year', 'o_s2'], ['month', 'o_s3']].map(s => `<option value="${s[0]}" ${(T.o.style || 'category') === s[0] ? 'selected' : ''}>${esc(t(s[1]))}</option>`).join('')}</select></label>
   <label class="field" style="margin:0"><span class="lab">${esc(t('o_age'))}</span><input class="inp" type="number" min="0" value="${T.o.age == null ? 10 : T.o.age}" oninput="ts('organizer').o.age=+this.value"></label></div><div class="pb" style="padding-top:0">${tog2('recurse', t('o_rec'))}</div></div>
   <button class="btn pri" onclick="orgPlan()">${esc(t('o_plan'))}</button>
   ${logs.length ? `<div class="panel" style="margin-top:22px"><h3>${esc(t('o_hist'))} <span class="tag">${logs.length}</span></h3>${logs.map(l => `<div class="up"><div><b>${esc(l.created)}</b> <span class="tag">${l.count}</span><div class="hint ltr" style="margin:2px 0 0">${esc(l.folder)}</div></div><button class="btn sm dng" onclick="orgUndo('${esc(l.id)}')">${esc(t('o_undo'))}</button></div>`).join('')}</div>` : ''}`;
}
async function orgBrowse() { const r = await api('/api/browse', { kind: 'folder' }); if (r.path) { ts('organizer').o.folder = r.path; render(); } }
function orgOpts(action) { const o = ts('organizer').o; return { action, folder: o.folder, style: o.style || 'category', recurse: !!o.recurse, minAgeMinutes: o.age == null ? 10 : o.age }; }
function orgPlan() { if (!(ts('organizer').o.folder || '').trim()) return toast(t('o_pick')); toolStart('organizer', orgOpts('plan'), 'preview'); }
function orgPreview(T) {
  if (!T.plan || !T.plan.total) return `<div class="note">${esc(t('o_none'))}</div><button class="btn" onclick="ts('organizer').phase='idle';render()">${esc(t('back'))}</button>`;
  return `<div class="stats"><div class="stat"><small>${esc(t('j_files'))}</small><b>${T.plan.total}</b></div><div class="stat"><small>Size</small><b>${fmtBH(T.plan.bytes)}</b></div></div>${reportView(T.res)}<div class="row"><button class="btn pri" onclick="toolStart('organizer',orgOpts('run'),'end')">${esc(t('o_go'))}</button><button class="btn" onclick="ts('organizer').phase='idle';render()">${esc(t('back'))}</button></div>`;
}
function orgUndo(id) { ORG.info = null; toolStart('organizer', { action: 'undo', logId: id }, 'end'); S.view !== 'organizer' && go('organizer'); }
function orgCsv() { const c = ts('organizer').res.extra.csv; const q = x => '"' + String(x).replace(/"/g, '""') + '"'; dl('organizer_move_log.csv', 'text/csv', [c.cols.map(q).join(',')].concat(c.rows.map(r => r.map(q).join(','))).join('\r\n')); }
const orgAfterEnd = () => { ORG.info = null; };

/* ---- licensing ---- */
function licView() {
  const T = ts('license');
  if (T.phase === 'idle') { T.o = {}; toolStart('license', { action: 'status' }, 'end'); return; }
  let body = '';
  if (T.phase === 'run') body = runPanel(T); else if (T.phase === 'fail') body = failView(T);
  else body = `<div class="note">${esc(t('l_note'))}</div>${dlBar('license')}<div style="height:14px"></div>${reportView(T.res)}
   <div class="grid2"><div class="panel"><h3>${esc(t('l_win'))}</h3><div class="pb"><label class="field"><span class="lab">${esc(t('l_key'))}</span><input id="lk" class="inp ltr" placeholder="XXXXX-XXXXX-XXXXX-XXXXX-XXXXX"></label><div class="row"><button class="btn pri" onclick="licGo('install_key','lk')">${esc(t('l_ik'))}</button><button class="btn" onclick="licGo('activate')">${esc(t('l_act'))}</button></div>
    <label class="field" style="margin-top:18px"><span class="lab">${esc(t('l_kms'))}</span><input id="lh" class="inp ltr" placeholder="kms.company.local:1688"></label><div class="row"><button class="btn" onclick="licGo('set_kms',null,'lh')">${esc(t('l_kset'))}</button><button class="btn ghost" onclick="licGo('clear_kms')">${esc(t('l_kclr'))}</button></div></div></div>
   <div class="panel"><h3>${esc(t('l_off'))}</h3><div class="pb"><label class="field"><span class="lab">${esc(t('l_key'))}</span><input id="lok" class="inp ltr" placeholder="XXXXX-XXXXX-XXXXX-XXXXX-XXXXX"></label><div class="row"><button class="btn pri" onclick="licGo('office_key','lok')">${esc(t('l_okey'))}</button><button class="btn" onclick="licGo('office_activate')">${esc(t('l_oact'))}</button></div></div></div></div>
   <div class="row"><button class="btn ghost" onclick="ts('license').phase='idle';render()">${esc(t('refresh'))}</button></div>`;
  $('stage').innerHTML = `<div class="page">${head('license')}${body}</div>`;
  if (T.phase === 'run' && T.st) tpUpdate(T);
}
function licGo(action, keyId, hostId) { const o = { action }; if (keyId) o.key = $(keyId).value; if (hostId) o.host = $(hostId).value; toolStart('license', o, 'end'); }


/* ================= FORCE DELETE & TRACE WIPE ================= */
const ER = { mode: 'prog', paths: '', o: { kill: true, shred: '0', traces: true, startup: true, reg: true, thumbs: false, wipe: false }, left: new Set(), confirm: '' };
function erPaths() { return ER.paths.split(/\r?\n/).map(x => x.trim().replace(/^"|"$/g, '')).filter(Boolean); }
function erForm(T) {
  return `${erTabs()}<div class="note bad">${esc(t('er_warn'))}</div>
  <div class="panel"><h3>${esc(t('er_targets'))}</h3><div class="pb"><textarea class="inp ltr" style="width:100%;min-height:110px" placeholder="${esc(t('er_ph'))}" oninput="ER.paths=this.value">${esc(ER.paths)}</textarea>
  <div class="row" style="margin-top:10px"><button class="btn" onclick="erBrowse('file')">${esc(t('b_file'))}</button><button class="btn" onclick="erBrowse('folder')">${esc(t('b_folder'))}</button></div></div></div>
  <button class="btn pri" onclick="erAnalyze()">${esc(t('er_analyze'))}</button>`;
}
async function erBrowse(kind) { const r = await api('/api/browse', { kind }); if (r.path) { ER.paths = (ER.paths.trim() ? ER.paths.trim() + '\n' : '') + r.path; render(); } }
function erAnalyze() { if (!erPaths().length) return toast(t('er_need')); toolStart('eraser', { action: 'analyze', paths: erPaths() }, 'erplan'); }
function erLeft(id) { ER.left.has(id) ? ER.left.delete(id) : ER.left.add(id); render(); }
function erChk() { ER.confirm = $('erc').value; $('erGo').disabled = ER.confirm.trim().toUpperCase() !== 'DELETE'; }
function erRun() {
  const p = ts('eraser').plan || {}; if (!(p.targets || []).length) return;
  const o = ER.o; toolStart('eraser', { action: 'erase', paths: p.targets, kill: o.kill, shred: +o.shred, traces: o.traces, startup: o.startup, reg: o.reg, thumbs: o.thumbs, wipe: o.wipe, leftIds: [...ER.left] }, 'end');
}
function erPlan(T) {
  const p = T.plan || {}, ok = (p.targets || []).length, lo = p.leftovers || [];
  const tg = (k, l, d) => `<div class="tg"><div><b>${esc(t(l))}</b>${d ? `<small>${esc(t(d))}</small>` : ''}</div><label class="sw"><input type="checkbox" ${ER.o[k] ? 'checked' : ''} onchange="ER.o.${k}=this.checked"><span></span></label></div>`;
  const back = `<button class="btn" onclick="ts('eraser').phase='idle';render()">${esc(t('back'))}</button>`;
  if (!ok) return `${reportView(T.res)}<div class="row">${back}</div>`;
  return `${reportView(T.res)}
  <div class="panel"><h3>${esc(t('er_opts'))}</h3><div class="pb">${tg('kill', 'er_kill', 'er_kill_d')}
  <label class="field"><span class="lab">${esc(t('er_shred'))}</span><select class="sel" onchange="ER.o.shred=this.value">${[['0', 'er_sh0'], ['1', 'er_sh1'], ['3', 'er_sh3']].map(x => `<option value="${x[0]}" ${ER.o.shred === x[0] ? 'selected' : ''}>${esc(t(x[1]))}</option>`).join('')}</select></label>
  ${tg('traces', 'er_traces', 'er_traces_d')}${tg('startup', 'er_startup', 'er_startup_d')}${tg('reg', 'er_reg', 'er_reg_d')}${tg('thumbs', 'er_thumbs', 'er_thumbs_d')}${tg('wipe', 'er_wipe', 'er_wipe_d')}</div></div>
  ${lo.length ? `<div class="panel"><h3>${esc(t('er_left'))} <span class="tag">${lo.length}</span></h3>${lo.map(x => `<div class="cat ${ER.left.has(x.id) ? 'sel' : ''}" onclick="erLeft('${esc(x.id)}')"><div class="cb">&#10003;</div><div class="n ltr">${esc(x.path)}<small>${esc(x.kind)}</small></div><div class="sz">${x.bytes ? fmtB(x.bytes) : '-'}</div></div>`).join('')}</div>` : ''}
  <div class="panel"><div class="pb"><label class="field" style="margin:0"><span class="lab">${esc(t('er_type'))}</span><input class="inp ltr" id="erc" autocomplete="off" value="${esc(ER.confirm)}" oninput="erChk()"></label></div></div>
  <div class="row"><button class="btn dng" id="erGo" ${ER.confirm.trim().toUpperCase() === 'DELETE' ? '' : 'disabled'} onclick="erRun()">${esc(t('er_run'))}</button>${back}</div>`;
}

/* ================= INSTALLED PROGRAMS (uninstall + wipe) ================= */
const PG = { list: null, q: '', f: 'all', sort: 'name', sel: new Set(), left: new Set(), auto: false, o: { silent: true, restore: true } };
const pgArr = v => v == null ? [] : Array.isArray(v) ? v : [v];
const pgHue = s => { let h = 0; for (const c of String(s || '?')) h = (h * 31 + c.charCodeAt(0)) % 360; return h; };
function erTabs() {
  const b = (m, k) => `<button class="${ER.mode === m ? 'on' : ''}" onclick="erMode('${m}')">${esc(t(k))}</button>`;
  return `<div class="seg">${b('prog', 'pg_tab_prog')}${b('files', 'pg_tab_files')}</div>`;
}
function erMode(m) { ER.mode = m; if (m === 'prog' && !PG.list) PG.auto = false; ts('eraser').phase = 'idle'; render(); }
function pgScan() { PG.auto = true; PG.sel = new Set(); toolStart('eraser', { action: 'programs' }, 'pglist'); }
function pgIdle(T) {
  if (!PG.auto) { PG.auto = true; setTimeout(() => { if (S.view === 'eraser' && ts('eraser').phase === 'idle' && !PG.list) pgScan(); }, 40); }
  return `${erTabs()}<div class="panel"><div class="pgempty"><div class="pgring"></div><h2>${esc(t('pg_scan_t'))}</h2><p>${esc(t('pg_scan_d'))}</p><div class="row" style="justify-content:center"><button class="btn pri" onclick="pgScan()">${esc(t('pg_scan'))}</button></div></div></div>`;
}
function pgFiltered() {
  const q = PG.q.trim().toLowerCase(), s = PG.sort;
  const a = (PG.list || []).filter(x => (PG.f === 'all' || (PG.f === 'apps' && (x.type === 'exe' || x.type === 'msi')) || PG.f === x.type) && (!q || (x.name + ' ' + x.publisher + ' ' + x.location).toLowerCase().includes(q)));
  a.sort((p, r) => s === 'size' ? (r.size - p.size) || p.name.localeCompare(r.name) : s === 'date' ? String(r.date).localeCompare(String(p.date)) || p.name.localeCompare(r.name) : s === 'pub' ? String(p.publisher).localeCompare(String(r.publisher)) || p.name.localeCompare(r.name) : p.name.localeCompare(r.name, undefined, { sensitivity: 'base' }));
  return a;
}
const pgBadge = x => x.type === 'orphan' ? `<span class="tag warn">${esc(t('pg_b_orphan'))}</span>` : x.type === 'store' ? '<span class="tag info">STORE</span>' : `<span class="tag">${x.type === 'msi' ? 'MSI' : 'EXE'}</span>${x.scope === 'user' ? ' <span class="tag">USER</span>' : ''}`;
function pgRow(x) {
  const sub = [x.publisher, x.version ? 'v' + x.version : ''].filter(Boolean).join(' \u00b7 ');
  return `<div class="pgr ${PG.sel.has(x.id) ? 'sel' : ''}" data-pg="${esc(x.id)}" onclick="pgTog('${esc(x.id)}')"><div class="cb">&#10003;</div><div class="pgav" style="--h:${pgHue(x.name)}">${esc(String(x.name).trim().charAt(0).toUpperCase() || '?')}</div>
  <div class="pgn"><b title="${esc(x.name)}">${esc(x.name)}</b><small>${esc(sub || '-')}${x.shared ? ' \u00b7 ' + esc(t('pg_b_shared')) : ''}</small>${x.location ? `<small class="ltr pgloc" title="${esc(x.location)}">${esc(x.location)}</small>` : ''}</div>
  <div class="pgbdg">${pgBadge(x)}</div><div class="pgd">${esc(x.date || '-')}</div><div class="pgs">${x.size ? fmtB(x.size) : '-'}</div></div>`;
}
function pgRowsHtml() { const a = pgFiltered(); return a.length ? a.map(pgRow).join('') : `<div class="pgnone">${esc(t('pg_none'))}</div>`; }
function pgBarHtml() {
  const n = PG.sel.size, sz = [...PG.sel].reduce((a, id) => a + ((PG.list.find(x => x.id === id) || {}).size || 0), 0);
  return `<div class="cnt">${n}</div><div class="lst">${esc(t('pg_sel'))}${sz ? ' \u00b7 ' + fmtB(sz) : ''}</div><button class="btn" ${n ? '' : 'disabled'} onclick="pgClear()">${esc(t('pg_clear'))}</button><button class="btn pri" ${n ? '' : 'disabled'} onclick="pgAnalyze()">${esc(t('pg_go'))}</button>`;
}
function pgBar() { const e = $('pgbar'); if (e) e.innerHTML = pgBarHtml(); }
function pgRefresh() { const e = $('pgRows'); if (e) e.innerHTML = pgRowsHtml(); const c = $('pgShown'); if (c) c.textContent = pgFiltered().length + ' ' + t('pg_shown'); }
function pgTog(id) { PG.sel.has(id) ? PG.sel.delete(id) : PG.sel.add(id); const e = document.querySelector(`[data-pg="${id}"]`); if (e) e.classList.toggle('sel', PG.sel.has(id)); pgBar(); }
function pgClear() { PG.sel = new Set(); pgRefresh(); pgBar(); }
function pgSelAll() { pgFiltered().forEach(x => PG.sel.add(x.id)); pgRefresh(); pgBar(); }
function pgList(T) {
  const L0 = PG.list || [], cnt = f => f === 'all' ? L0.length : f === 'apps' ? L0.filter(x => x.type === 'exe' || x.type === 'msi').length : L0.filter(x => x.type === f).length;
  const chip = (f, k) => `<button class="chip ${PG.f === f ? 'on' : ''}" onclick="PG.f='${f}';render()">${esc(t(k))}<b>${cnt(f)}</b></button>`;
  const so = [['name', 'pg_s_name'], ['size', 'pg_s_size'], ['date', 'pg_s_date'], ['pub', 'pg_s_pub']].map(x => `<option value="${x[0]}" ${PG.sort === x[0] ? 'selected' : ''}>${esc(t(x[1]))}</option>`).join('');
  return `${erTabs()}<div class="note bad">${esc(t('pg_warn'))}</div>
  <div class="panel"><div class="pgtools"><div class="pgsearch"><svg viewBox="0 0 20 20" width="16" height="16" fill="none" stroke="currentColor" stroke-width="2"><circle cx="8.5" cy="8.5" r="5.5"/><path d="M13 13l5 5"/></svg><input class="inp" id="pgq" placeholder="${esc(t('pg_search'))}" value="${esc(PG.q)}" oninput="PG.q=this.value;pgRefresh()"></div>
  <select class="sel" onchange="PG.sort=this.value;pgRefresh()">${so}</select><button class="btn sm" onclick="pgScan()">${esc(t('pg_rescan'))}</button></div>
  <div class="pgtools" style="padding-top:0"><div class="chips">${chip('all', 'pg_f_all')}${chip('apps', 'pg_f_apps')}${chip('store', 'pg_f_store')}${chip('orphan', 'pg_f_orphan')}</div><span class="lab" id="pgShown" style="margin:0;margin-inline-start:auto">${pgFiltered().length} ${esc(t('pg_shown'))}</span><button class="btn sm ghost" onclick="pgSelAll()">${esc(t('pg_selall'))}</button></div>
  <div class="pgh"><span></span><span></span><span>${esc(t('pg_col_name'))}</span><span>${esc(t('pg_col_type'))}</span><span>${esc(t('pg_col_date'))}</span><span style="text-align:end">${esc(t('pg_col_size'))}</span></div>
  <div class="pgrows" id="pgRows">${pgRowsHtml()}</div></div>
  <div class="pgbar" id="pgbar">${pgBarHtml()}</div>`;
}
function pgAnalyze() {
  const progs = [...PG.sel].map(id => (PG.list || []).find(x => x.id === id)).filter(Boolean).map(x => ({ id: x.id, type: x.type, key: x.key, pkg: x.pkg, path: x.path, name: x.name }));
  if (!progs.length) return toast(t('pg_need'));
  toolStart('eraser', { action: 'pgplan', progs }, 'pgplan');
}
/* ---- plan screen */
const pgKindKey = { 'Install folder': 'pg_k_install', 'Program Files folder': 'pg_k_pf', 'Program data': 'pg_k_data', 'Start menu folder': 'pg_k_start', 'Store app data': 'pg_k_store', 'Leftover folder': 'pg_k_left', 'Programs and Features entry': 'pg_k_arp', 'Windows Installer record': 'pg_k_msi', 'Application settings': 'pg_k_reg' };
const pgTypeKey = { 'Folder': 'pg_t_folder', 'Registry key': 'pg_t_reg', 'Service': 'pg_t_svc', 'Scheduled task': 'pg_t_task' };
const pgKindName = c => pgKindKey[c.label] ? t(pgKindKey[c.label]) : c.label;
const pgMethodKey = { 'Store app removal': 'pg_m_store', 'No uninstaller - folder cleanup': 'pg_m_none', 'Windows Installer (silent)': 'pg_m_msi', 'Uninstaller (quiet command)': 'pg_m_quiet', 'Uninstaller (its own window may appear)': 'pg_m_win', 'No uninstaller - forced removal': 'pg_m_force' };
function pgStatsHtml() {
  const p = ts('eraser').plan || {}, cs = pgArr(p.cands), on = cs.filter(c => PG.left.has(c.id));
  const tile = (k, v) => `<div class="stat"><span class="lab">${esc(t(k))}</span><b>${v}</b></div>`;
  return tile('pg_st_prog', pgArr(p.programs).length) + tile('pg_st_items', on.length) + tile('pg_st_size', fmtBH(on.reduce((a, c) => a + (+c.bytes || 0), 0)));
}
function pgStats() { const e = $('pgStats'); if (e) e.innerHTML = pgStatsHtml(); }
function pgCand(id) { PG.left.has(id) ? PG.left.delete(id) : PG.left.add(id); const e = document.querySelector(`[data-pc="${id}"]`); if (e) e.classList.toggle('sel', PG.left.has(id)); pgStats(); }
function pgCandAll(pid, on) { pgArr((ts('eraser').plan || {}).cands).filter(c => c.prog === pid).forEach(c => on ? PG.left.add(c.id) : PG.left.delete(c.id)); render(); }
function pgCard(p, cands) {
  const mine = cands.filter(c => c.prog === p.id), locs = pgArr(p.locs);
  const meta = (k, v) => v ? `<div><span class="lab">${esc(t(k))}</span><div class="pgv ltr">${esc(v)}</div></div>` : '';
  const rows = mine.map(c => `<div class="cat pgc ${PG.left.has(c.id) ? 'sel' : ''}" data-pc="${esc(c.id)}" onclick="pgCand('${esc(c.id)}')"><div class="cb">&#10003;</div><div class="n ltr">${esc(pgKindName(c))}<small>${esc(c.path)}</small></div><div><span class="tag ${c.conf === 'maybe' ? 'warn' : 'ok'}">${esc(t(pgTypeKey[c.kind] || 'pg_t_folder'))}</span>${c.conf === 'maybe' ? `<span class="tag warn" style="margin-inline-start:4px">${esc(t('pg_c_maybe'))}</span>` : ''}</div><div class="sz">${c.bytes ? fmtB(c.bytes) : '-'}</div></div>`).join('');
  return `<div class="panel"><h3><span>${esc(p.name)} ${pgBadge(p)} ${p.shared ? `<span class="tag warn">${esc(t('pg_b_shared'))}</span>` : ''}</span><span class="row" style="gap:6px"><button class="btn sm ghost" onclick="pgCandAll('${esc(p.id)}',true)">${esc(t('pg_all'))}</button><button class="btn sm ghost" onclick="pgCandAll('${esc(p.id)}',false)">${esc(t('pg_nonee'))}</button></span></h3>
  <div class="pb pgmeta">${meta('pg_pub', p.publisher)}${meta('pg_ver', p.version)}${meta('pg_method', pgMethodKey[p.method] ? t(pgMethodKey[p.method]) : p.method)}${meta('pg_loc', locs.join(' ; '))}</div>
  ${p.shared ? `<div class="note" style="margin:0 18px 14px">${esc(t('pg_shared_note'))}</div>` : ''}
  ${rows || `<div class="pb hint" style="margin:0">${esc(t('pg_nothing'))}</div>`}</div>`;
}
function pgPlan(T) {
  const p = T.plan || {}, progs = pgArr(p.programs), cands = pgArr(p.cands);
  const back = `<button class="btn" onclick="ts('eraser').phase='pglist';render()">${esc(t('pg_back_list'))}</button>`;
  if (!progs.length) return `${reportView(T.res)}<div class="row">${back}</div>`;
  const tg = (o, k, l, d) => `<div class="tg"><div><b>${esc(t(l))}</b>${d ? `<small>${esc(t(d))}</small>` : ''}</div><label class="sw"><input type="checkbox" ${o[k] ? 'checked' : ''} onchange="${o === PG.o ? 'PG.o' : 'ER.o'}.${k}=this.checked"><span></span></label></div>`;
  return `<div class="stats" id="pgStats">${pgStatsHtml()}</div>
  ${progs.map(x => pgCard(x, cands)).join('')}
  <div class="panel"><h3>${esc(t('pg_opts'))}</h3><div class="pb">${tg(PG.o, 'silent', 'pg_o_silent', 'pg_o_silent_d')}${tg(PG.o, 'restore', 'pg_o_restore', 'pg_o_restore_d')}${tg(ER.o, 'kill', 'er_kill', 'er_kill_d')}
  <label class="field" style="margin:12px 0 0"><span class="lab">${esc(t('er_shred'))}</span><select class="sel" onchange="ER.o.shred=this.value">${[['0', 'er_sh0'], ['1', 'er_sh1'], ['3', 'er_sh3']].map(x => `<option value="${x[0]}" ${ER.o.shred === x[0] ? 'selected' : ''}>${esc(t(x[1]))}</option>`).join('')}</select></label>
  ${tg(ER.o, 'traces', 'er_traces', 'er_traces_d')}${tg(ER.o, 'startup', 'er_startup', 'er_startup_d')}${tg(ER.o, 'reg', 'er_reg', 'er_reg_d')}${tg(ER.o, 'thumbs', 'er_thumbs', 'er_thumbs_d')}${tg(ER.o, 'wipe', 'er_wipe', 'er_wipe_d')}</div></div>
  ${reportView(T.res)}
  <div class="panel"><div class="pb"><label class="field" style="margin:0"><span class="lab">${esc(t('er_type'))}</span><input class="inp ltr" id="erc" autocomplete="off" value="${esc(ER.confirm)}" oninput="erChk()"></label></div></div>
  <div class="row"><button class="btn dng" id="erGo" ${ER.confirm.trim().toUpperCase() === 'DELETE' ? '' : 'disabled'} onclick="pgRun()">${esc(t('pg_run'))}</button>${back}</div>`;
}
function pgRun() {
  const p = ts('eraser').plan || {}, progs = pgArr(p.programs); if (!progs.length) return;
  const o = ER.o;
  toolStart('eraser', { action: 'pgerase', progs: progs.map(x => ({ id: x.id, type: x.type, key: x.key, pkg: x.pkg, path: x.path, name: x.name })), leftIds: [...PG.left], silent: PG.o.silent, restore: PG.o.restore, kill: o.kill, shred: +o.shred, traces: o.traces, startup: o.startup, reg: o.reg, thumbs: o.thumbs, wipe: o.wipe }, 'end');
}

/* ================= DISK REPAIR ================= */
const DF = { force: false };
function dfForm(T) { return `<div class="note ok">${esc(t('df_safe'))}</div><button class="btn pri" onclick="dfScan()">${esc(t('df_scan'))}</button>`; }
function dfScan() { toolStart('diskfix', { action: 'scan' }, 'dfplan'); }
function dfTog(ix, s, on) { const T = ts('diskfix'), it = T.plan.items[ix]; on ? T.pick[it.key].add(s) : T.pick[it.key].delete(s); }
async function dfRepair(ix) {
  const T = ts('diskfix'), it = T.plan.items[ix]; if (!(await ask({ kind: 'danger', title: t('df_confirm_t'), msg: t('df_confirm'), ok: t('df_confirm_ok') }))) return;
  toolStart('diskfix', { action: 'repair', kind: it.kind, letter: it.letter || '', disk: it.disk, steps: [...T.pick[it.key]], force: DF.force }, 'end');
}
function dfSurface(ix) { const it = ts('diskfix').plan.items[ix]; toolStart('diskfix', { action: 'surface', kind: it.kind, letter: it.letter || '', disk: it.disk }, 'end'); }
function dfRescue(letter) { BK.kind = 'partition'; BK.drive = letter; BK.op = 'copy'; BK.dst = ''; go('backup'); }
function dfInstall(id) { api('/api/driver-action', { action: 'winget', id }).then(() => toast(t('started'), 'ok')); }
function dfPlan(T) {
  const items = (T.plan && T.plan.items) || [];
  const cards = items.map((it, ix) => `<div class="panel"><h3><span class="ltr">${esc(it.title)}</span> <span class="tag ${esc(it.status)}">${esc(vlabel(it.status))}</span></h3><div class="pb"><div class="hint ltr" style="margin:0 0 10px">${esc(it.sub)}</div>
    ${(it.issues || []).map(c => `<div class="note ${c === 'ok' ? 'ok' : (c === 'hw' || c === 'raw' || c === 'rawdisk' ? 'bad' : '')}">${esc(t('df_i_' + c))}</div>`).join('')}
    ${(it.steps || []).length ? `<span class="lab" style="margin-top:12px">${esc(t('df_steps'))}</span>${it.steps.map(s => `<div class="tg"><div><b>${esc(t('df_s_' + s))}</b><small>${esc(t('df_s_' + s + '_d'))}</small></div><label class="sw"><input type="checkbox" ${T.pick[it.key].has(s) ? 'checked' : ''} onchange="dfTog(${ix},'${s}',this.checked)"><span></span></label></div>`).join('')}` : ''}
    <div class="row" style="margin-top:12px">${(it.steps || []).length ? `<button class="btn pri" onclick="dfRepair(${ix})">${esc(t('df_repair'))}</button>` : ''}<button class="btn" onclick="dfSurface(${ix})">${esc(t('df_surface'))}</button>${it.letter ? `<button class="btn" onclick="dfRescue('${esc(it.letter)}')">${esc(t('df_rescue'))}</button>` : ''}</div></div></div>`).join('');
  return `${reportView(T.res)}${cards}<div class="panel"><h3>${esc(t('df_more'))}</h3><div class="pb"><div class="tg"><b>${esc(t('df_force'))}</b><label class="sw"><input type="checkbox" ${DF.force ? 'checked' : ''} onchange="DF.force=this.checked"><span></span></label></div>
    <div class="row"><button class="btn" onclick="dfInstall('CGSecurity.TestDisk')">TestDisk</button><button class="btn" onclick="dfInstall('Eassos.DiskGenius')">DiskGenius</button><button class="btn" onclick="api('/api/driver-action',{action:'diskmgmt'})">${esc(t('df_dm'))}</button></div><div class="hint">${esc(t('df_raw_note'))}</div></div></div>
    <button class="btn" onclick="ts('diskfix').phase='idle';render()">${esc(t('back'))}</button>`;
}

/* ================= SETTINGS: security, updates, log ================= */
Object.assign(L, {
  g_sys: ['System', 'النظام'], n_settings: ['Security & updates', 'الأمان والتحديثات'],
  d_settings: ['Change the password, check for a new version and read the activity log.', 'تغيير كلمة المرور وفحص النسخة الجديدة وقراءة سجل النشاط.'],
  st_legacy: ['You are still using the default password. Change it now from Security & updates.', 'ما زلت تستخدم كلمة المرور الافتراضية. غيّرها الآن من الأمان والتحديثات.'],
  st_ver: ['Version', 'النسخة'], st_sess: ['Session ends after', 'تنتهي الجلسة بعد'], st_min: ['minutes idle', 'دقيقة خمول'],
  st_pw: ['Change password', 'تغيير كلمة المرور'], st_cur: ['Current password', 'كلمة المرور الحالية'], st_new: ['New password (8+ characters)', 'كلمة المرور الجديدة (8 أحرف فأكثر)'], st_new2: ['Repeat the new password', 'أعد كتابة كلمة المرور الجديدة'],
  st_save: ['Save password', 'حفظ كلمة المرور'], st_mis: ['The two new passwords do not match.', 'كلمتا المرور الجديدتان غير متطابقتين.'], st_done: ['Password changed.', 'تم تغيير كلمة المرور.'],
  st_upd: ['Updates', 'التحديثات'], st_url: ['Update manifest address (https)', 'عنوان ملف التحديث (https)'], st_urlh: ['A JSON file with: version, url, sha256, notes. The download is refused if the SHA-256 does not match.', 'ملف JSON فيه: version وurl وsha256 وnotes. يُرفض التنزيل إذا لم يتطابق SHA-256.'],
  st_saveu: ['Save address', 'حفظ العنوان'], st_chk: ['Check for updates', 'فحص التحديثات'], st_dl: ['Download and verify', 'تنزيل وتحقق'], st_latest: ['Latest version', 'آخر نسخة'], st_uptodate: ['You have the latest version.', 'أنت على آخر نسخة.'],
  st_dled: ['Downloaded and verified. Replace the current file with it after closing the tool.', 'تم التنزيل والتحقق. استبدل الملف الحالي به بعد إغلاق الأداة.'],
  st_log: ['Activity log', 'سجل النشاط'], st_showlog: ['Show last entries', 'عرض آخر الأحداث'], st_openlog: ['Open log folder', 'فتح مجلد السجل'], st_saved: ['Saved.', 'تم الحفظ.']
});
const ST = { d: null, upd: null, log: null };
async function stLoad() { ST.d = await api('/api/settings/get'); render(); }
VIEWS.settings = function () {
  if (!ST.d) { stLoad(); $('stage').innerHTML = `<div class="page">${head('settings')}</div>`; return; }
  const d = ST.d, u = ST.upd;
  let um = '';
  if (u) um = u.ok ? `<div class="note ${u.newer ? '' : 'ok'}" style="margin-top:12px">${esc(t('st_latest'))}: <b>${esc(u.latest)}</b>${u.newer ? '' : ' - ' + esc(t('st_uptodate'))}${u.notes ? '<br>' + esc(u.notes) : ''}${u.path ? '<br><span class="ltr">' + esc(u.path) + '</span><br>' + esc(t('st_dled')) : ''}</div>` : `<div class="note bad" style="margin-top:12px">${esc(u.message || '')}</div>`;
  $('stage').innerHTML = `<div class="page">${head('settings')}
   <div class="note">${esc(t('st_ver'))}: <b class="ltr">${esc(d.version)}</b> &nbsp;|&nbsp; ${esc(t('st_sess'))} <b>${esc(d.sessionMin)}</b> ${esc(t('st_min'))}</div>
   <div class="grid2" style="margin-top:14px">
    <div class="panel"><h3>${esc(t('st_pw'))}</h3><div class="pb">
      <label class="field"><span class="lab">${esc(t('st_cur'))}</span><input id="sp0" type="password" class="inp ltr" autocomplete="off"></label>
      <label class="field"><span class="lab">${esc(t('st_new'))}</span><input id="sp1" type="password" class="inp ltr" autocomplete="off"></label>
      <label class="field"><span class="lab">${esc(t('st_new2'))}</span><input id="sp2" type="password" class="inp ltr" autocomplete="off"></label>
      <div class="row"><button class="btn pri" onclick="stPass()">${esc(t('st_save'))}</button></div></div></div>
    <div class="panel"><h3>${esc(t('st_upd'))}</h3><div class="pb">
      <label class="field"><span class="lab">${esc(t('st_url'))}</span><input id="su" class="inp ltr" value="${esc(d.updateUrl)}" placeholder="https://example.com/jupiterox/latest.json"></label>
      <p style="opacity:.7;font-size:12px;margin:6px 0 10px">${esc(t('st_urlh'))}</p>
      <div class="row"><button class="btn ghost" onclick="stUrl()">${esc(t('st_saveu'))}</button><button class="btn pri" onclick="stCheck()">${esc(t('st_chk'))}</button>${u && u.ok && u.newer && !u.path ? `<button class="btn pri" onclick="stDl()">${esc(t('st_dl'))}</button>` : ''}</div>${um}</div></div>
   </div>
   <div class="panel" style="margin-top:14px"><h3>${esc(t('st_log'))}</h3><div class="pb">
     <div class="ltr" style="font-family:var(--mono);font-size:12px;opacity:.7;margin-bottom:10px">${esc(d.log)}</div>
     <div class="row"><button class="btn ghost" onclick="stLog()">${esc(t('st_showlog'))}</button><button class="btn ghost" onclick="api('/api/open-folder',{})">${esc(t('st_openlog'))}</button></div>
     ${ST.log != null ? `<pre class="ltr" style="margin-top:12px;max-height:320px;overflow:auto;font-family:var(--mono);font-size:12px;white-space:pre-wrap">${esc(ST.log)}</pre>` : ''}</div></div></div>`;
};
async function stPass() {
  const a = $('sp0').value, b = $('sp1').value, c = $('sp2').value;
  if (b !== c) return toast(t('st_mis'), 'bad');
  const r = await api('/api/auth/change', { current: a, new: b });
  if (r && r.ok) { toast(t('st_done'), 'ok'); ST.d = null; render(); } else toast((r && r.message) || 'Error', 'bad');
}
async function stUrl() { const r = await api('/api/settings/set', { updateUrl: $('su').value }); if (r && r.ok) { toast(t('st_saved'), 'ok'); ST.d.updateUrl = $('su').value.trim(); } else toast((r && r.message) || 'Error', 'bad'); }
async function stCheck() { await stUrl(); ST.upd = await api('/api/update/check'); render(); }
async function stDl() { ST.upd = await api('/api/update/download'); render(); if (ST.upd && ST.upd.dir) api('/api/open-folder', { path: ST.upd.dir }); }
async function stLog() { const r = await api('/api/log/tail'); ST.log = (r && r.text) || '(empty)'; render(); }

/* ================= PROFILES (saved app sets) ================= */
Object.assign(L, {
  pf_my: ['My profiles', 'قوالبي'], pf_save: ['Save selection as profile', 'حفظ المحدد كقالب'], pf_name: ['Profile name', 'اسم القالب'], pf_exp: ['Export', 'تصدير'], pf_imp: ['Import', 'استيراد'],
  pf_none: ['No saved profiles yet', 'لا توجد قوالب محفوظة'], pf_need: ['Select at least one program first.', 'حدد برنامجاً واحداً على الأقل أولاً.'], pf_del: ['Delete this profile?', 'حذف هذا القالب؟'], pf_saved: ['Profile saved.', 'تم حفظ القالب.'], pf_ok: ['Save', 'حفظ'],
  n_security: ['Security check', 'فحص الأمان'], d_security: ['Scores the PC from 0 to 100 (encryption, firewall, antivirus, SMBv1, UAC, updates...) and can apply safe fixes.', 'يقيّم الجهاز من 0 إلى 100 (التشفير والجدار الناري ومضاد الفيروسات وSMBv1 وUAC والتحديثات...) ويطبّق إصلاحات آمنة.'],
  sc_run: ['Check only (no changes)', 'فحص فقط (بدون تغيير)'], sc_fix: ['Check and fix safe items', 'فحص وإصلاح البنود الآمنة'], sc_note: ['Safe fixes: turn the firewall on, disable SMBv1 and the Guest account, enable UAC, enable Defender real-time protection, require NLA for Remote Desktop. Nothing is deleted.', 'الإصلاحات الآمنة: تشغيل الجدار الناري، تعطيل SMBv1 وحساب الضيف، تفعيل UAC وحماية Defender، وطلب NLA لسطح المكتب البعيد. لا يُحذف شيء.'],
  n_handover: ['Handover report', 'تقرير التسليم'], d_handover: ['One report for the customer or manager: device, disks, network, license, security score and installed programs.', 'تقرير واحد للعميل أو المدير: الجهاز والأقراص والشبكة والترخيص ودرجة الأمان والبرامج المثبتة.'],
  hv_client: ['Client / owner', 'العميل / المالك'], hv_tech: ['Technician', 'الفني'], hv_notes: ['Notes', 'ملاحظات'], hv_run: ['Create handover report', 'إنشاء تقرير التسليم']
});
const PF = { list: [] };
async function profLoad() { const r = await api('/api/profiles/list'); PF.list = (r && r.profiles) || []; profDraw(); }
function profDraw() {
  const e = $('myprof'); if (!e) return;
  e.innerHTML = `<span class="lab" style="margin:0 8px">${esc(t('pf_my'))}</span>` + (PF.list.length ? PF.list.map((p, i) => `<span class="btn sm ghost" style="display:inline-flex;gap:8px;align-items:center"><span onclick="profApply(${i})">${esc(p.name)} <small>${p.apps.length}</small></span><span onclick="profDel(${i})" title="${esc(t('clear'))}">&times;</span></span>`).join('') : `<span style="opacity:.6">${esc(t('pf_none'))}</span>`)
    + `<button class="btn sm" onclick="profSaveDlg()">${esc(t('pf_save'))}</button><button class="btn sm ghost" onclick="profExport()">${esc(t('pf_exp'))}</button><button class="btn sm ghost" onclick="$('pfimp').click()">${esc(t('pf_imp'))}</button><input id="pfimp" type="file" accept=".json,application/json" style="display:none" onchange="profImport(this)">`;
}
function profApply(i) { S.sel = new Set(PF.list[i].apps); drawApps(); }
function profSaveDlg() {
  if (!S.sel.size) return toast(t('pf_need'), 'warn');
  modal(`<div class="mh">${esc(t('pf_save'))}</div><div class="mb"><label class="field"><span class="lab">${esc(t('pf_name'))}</span><input id="pfn" class="inp" maxlength="60"></label></div><div class="mf"><button class="btn ghost" onclick="closeModal()">${esc(t('close'))}</button><button class="btn pri" onclick="profSave()">${esc(t('pf_ok'))}</button></div>`);
  setTimeout(() => { const x = $('pfn'); if (x) x.focus(); }, 50);
}
async function profSave() { const r = await api('/api/profiles/save', { name: $('pfn').value, apps: [...S.sel] }); if (r && r.ok) { PF.list = r.profiles; closeModal(); profDraw(); toast(t('pf_saved'), 'ok'); } else toast((r && r.message) || 'Error', 'bad'); }
async function profDel(i) { if (!confirm(t('pf_del'))) return; const r = await api('/api/profiles/delete', { name: PF.list[i].name }); if (r && r.ok) { PF.list = r.profiles; profDraw(); } }
function profExport() { dl('JupiterOX-profiles.json', 'application/json', JSON.stringify(PF.list, null, 2)); }
function profImport(inp) {
  const f = inp.files && inp.files[0]; if (!f) return; const rd = new FileReader();
  rd.onload = async () => { try { let a = JSON.parse(String(rd.result).replace(/^﻿/, '')); if (!Array.isArray(a)) a = [a]; for (const p of a) { if (p && p.name && Array.isArray(p.apps)) await api('/api/profiles/save', { name: p.name, apps: p.apps }); } await profLoad(); toast(t('pf_saved'), 'ok'); } catch (e) { toast(e.message, 'bad'); } inp.value = ''; };
  rd.readAsText(f);
}

/* ---- Security check + Handover report tools ---- */
TOOLS.security = { form: T => `<div class="note">${esc(t('sc_note'))}</div><div class="row"><button class="btn" onclick="toolStart('security',{fix:false},'end')">${esc(t('sc_run'))}</button><button class="btn pri" onclick="toolStart('security',{fix:true},'end')">${esc(t('sc_fix'))}</button></div>` };
TOOLS.handover = { form: T => { T.o = T.o || {}; return `<div class="panel"><div class="pb grid2">
  <label class="field"><span class="lab">${esc(t('hv_client'))}</span><input class="inp" value="${esc(T.o.client || '')}" oninput="ts('handover').o.client=this.value"></label>
  <label class="field"><span class="lab">${esc(t('hv_tech'))}</span><input class="inp" value="${esc(T.o.tech || '')}" oninput="ts('handover').o.tech=this.value"></label></div>
  <div class="pb"><label class="field"><span class="lab">${esc(t('hv_notes'))}</span><input class="inp" value="${esc(T.o.notes || '')}" oninput="ts('handover').o.notes=this.value"></label></div></div>
  <button class="btn pri" onclick="const o=ts('handover').o;toolStart('handover',{client:o.client||'',tech:o.tech||'',notes:o.notes||''},'end')">${esc(t('hv_run'))}</button>`; } };
['security', 'handover'].forEach(k => VIEWS[k] = function () { toolView(k); });

/* ---- Offline Pack ---- */
Object.assign(L, {
  n_offline: ['Offline pack', 'الحزمة بدون إنترنت'], d_offline: ['Downloads the installers of the selected programs into one folder with an install script, so another PC can install them without internet.', 'ينزّل مثبّتات البرامج المحددة في مجلد واحد مع سكربت تثبيت، ليثبّتها جهاز آخر بدون إنترنت.'],
  of_sel: ['Selected programs', 'البرامج المحددة'], of_none: ['Nothing is selected. Go to Programs, select programs (or a profile), then come back.', 'لم تحدد شيئاً. اذهب إلى البرامج وحدد برامج (أو قالباً) ثم عد إلى هنا.'],
  of_dest: ['Save to folder (optional)', 'احفظ في مجلد (اختياري)'], of_run: ['Download the pack', 'تنزيل الحزمة'], of_btn: ['Offline pack', 'حزمة بدون نت'],
  of_note: ['Needs an internet connection now and enough free disk space. Downloads can be large.', 'يحتاج إنترنت الآن ومساحة كافية على القرص. قد تكون التنزيلات كبيرة.'], of_open: ['Open the pack folder', 'فتح مجلد الحزمة']
});
TOOLS.offline = { form: T => { T.o = T.o || {}; const n = S.sel.size; const names = [...S.sel].slice(0, 40).join('  ·  ');
  return `<div class="note">${esc(t('of_note'))}</div><div class="panel"><div class="pb"><div class="kv"><b>${n}</b><span>${esc(t('of_sel'))}</span></div>${n ? `<div class="ltr" style="font-family:var(--mono);font-size:12px;opacity:.75;margin-top:8px;word-break:break-all">${esc(names)}${n > 40 ? ' ...' : ''}</div>` : `<div style="opacity:.7;margin-top:8px">${esc(t('of_none'))}</div>`}
   <label class="field" style="margin-top:14px"><span class="lab">${esc(t('of_dest'))}</span><input class="inp ltr" placeholder="D:\\Packs" value="${esc(T.o.dest || '')}" oninput="ts('offline').o.dest=this.value"></label></div></div>
   <button class="btn pri" ${n ? '' : 'disabled'} onclick="toolStart('offline',{packages:[...S.sel],dest:ts('offline').o.dest||''},'end')">${esc(t('of_run'))}</button>`; } };
VIEWS.offline = function () { toolView('offline'); };

/* ================= FLEET (multi-PC dashboard + agent) ================= */
Object.assign(L, {
  n_fleet: ['Fleet dashboard', 'لوحة الأجهزة'], d_fleet: ['See many PCs in one table: disk space, security score, uptime and last report. Each PC runs a small daily agent that drops a status file in a shared folder.', 'شاهد عدة أجهزة في جدول واحد: المساحة ودرجة الأمان ومدة التشغيل وآخر تقرير. كل جهاز يشغّل وكيلاً صغيراً يومياً يضع ملف حالة في مجلد مشترك.'],
  fl_agent: ['Agent on this PC', 'الوكيل على هذا الجهاز'], fl_share: ['Shared folder for status files', 'المجلد المشترك لملفات الحالة'], fl_time: ['Daily at', 'يومياً الساعة'],
  fl_inst: ['Install / update agent', 'تثبيت / تحديث الوكيل'], fl_now: ['Run now', 'تشغيل الآن'], fl_rm: ['Remove agent', 'إزالة الوكيل'], fl_state: ['Agent status', 'حالة الوكيل'], fl_not: ['Not installed', 'غير مثبّت'],
  fl_last: ['Last run', 'آخر تشغيل'], fl_next: ['Next run', 'التشغيل القادم'], fl_ok: ['OK', 'ناجح'], fl_err: ['Failed (check the folder permissions)', 'فشل (راجع صلاحيات المجلد)'],
  fl_perm: ['The agent runs as SYSTEM. On a domain, give "Domain Computers" write access to the folder. On a workgroup, SYSTEM cannot sign in to a share, so use the dashboard PC itself or a domain.', 'الوكيل يعمل بحساب SYSTEM. في الدومين أعطِ "Domain Computers" صلاحية الكتابة على المجلد. في مجموعة العمل لا يستطيع SYSTEM الدخول على مشاركة، فاستخدم جهاز اللوحة نفسه أو دومين.'],
  fl_privacy: ['Each status file holds: computer name, user name, IP, model, serial, Windows version, disk space, security score and last boot. No passwords, files or browsing data.', 'كل ملف حالة يحتوي: اسم الجهاز والمستخدم وIP والموديل والسيريال ونسخة ويندوز والمساحة ودرجة الأمان وآخر إقلاع. لا كلمات مرور ولا ملفات ولا بيانات تصفح.'],
  fl_dash: ['Fleet folder (read here)', 'مجلد الأجهزة (للقراءة هنا)'], fl_save: ['Save and refresh', 'حفظ وتحديث'], fl_csv: ['Export CSV', 'تصدير CSV'], fl_empty: ['No status files yet. Install the agent on the PCs, then refresh.', 'لا توجد ملفات حالة بعد. ثبّت الوكيل على الأجهزة ثم حدّث.'],
  fl_pc: ['Computer', 'الجهاز'], fl_user: ['User', 'المستخدم'], fl_os: ['Windows', 'ويندوز'], fl_disk: ['Disk free', 'المساحة الحرة'], fl_sec: ['Security', 'الأمان'], fl_up: ['Uptime (days)', 'التشغيل (يوم)'], fl_rep: ['Last report', 'آخر تقرير'], fl_al: ['Alerts', 'تنبيهات'],
  al_stale: ['No report for 3+ days', 'لا تقرير منذ 3 أيام'], al_disk: ['Low disk space', 'مساحة قليلة'], al_sec: ['Weak security', 'أمان ضعيف'], al_uptime: ['Not restarted for 30+ days', 'لم يُعد تشغيله منذ 30 يوماً'], fl_all: ['PCs', 'أجهزة'], fl_with: ['with alerts', 'بها تنبيهات']
});
const FL = { a: null, d: null, share: null, time: '12:00', err: '' };
async function flLoad(path) { FL.a = await api('/api/agent/status'); const r = await api('/api/fleet/list', path == null ? {} : { path }); FL.err = r && !r.ok ? (r.message || 'Error') : ''; FL.d = r && r.ok ? r : (FL.d || { computers: [] }); if (FL.share == null) FL.share = FL.a.share || FL.a.fleet || ''; render(); }
VIEWS.fleet = function () {
  if (!FL.a) { flLoad(); $('stage').innerHTML = `<div class="page">${head('fleet')}</div>`; return; }
  const a = FL.a, d = FL.d || { computers: [] };
  const st = a.installed ? `${esc(a.state || '')}${a.last ? ' | ' + esc(t('fl_last')) + ': ' + esc(a.last) + ' (' + esc(a.lastResult === 0 ? t('fl_ok') : t('fl_err')) + ')' : ''}${a.next ? ' | ' + esc(t('fl_next')) + ': ' + esc(a.next) : ''}` : esc(t('fl_not'));
  const cs = d.computers || [], bad = cs.filter(c => c.alerts.length).length;
  const rows = cs.map(c => `<tr><td><b class="ltr">${esc(c.computer)}</b><div style="opacity:.6;font-size:12px" class="ltr">${esc(c.ip)}</div></td><td class="ltr">${esc(c.user)}</td><td>${esc(c.os)}</td><td class="${c.alerts.includes('disk') ? 'bad' : ''}">${c.diskFreePct == null ? '-' : esc(c.diskFreePct) + ' %'}</td><td class="${c.alerts.includes('sec') ? 'bad' : ''}">${c.score == null ? '-' : esc(c.score) + ' / 100'}</td><td class="${c.alerts.includes('uptime') ? 'bad' : ''}">${c.uptimeDays == null ? '-' : esc(c.uptimeDays)}</td><td class="ltr ${c.alerts.includes('stale') ? 'bad' : ''}">${esc(c.time)}</td><td>${c.alerts.map(x => `<span class="tag">${esc(t('al_' + x))}</span>`).join(' ')}</td></tr>`).join('');
  $('stage').innerHTML = `<div class="page">${head('fleet')}
   <div class="note">${esc(t('fl_privacy'))}</div>
   ${FL.err ? `<div class="note bad" style="margin-top:10px">${esc(FL.err)}</div>` : ''}
   <div class="grid2" style="margin-top:14px">
    <div class="panel"><h3>${esc(t('fl_agent'))}</h3><div class="pb">
      <div style="margin-bottom:10px">${esc(t('fl_state'))}: <b>${st}</b></div>
      <label class="field"><span class="lab">${esc(t('fl_share'))}</span><input class="inp ltr" placeholder="\\\\server\\JupiterOX-Fleet" value="${esc(FL.share)}" oninput="FL.share=this.value"></label>
      <label class="field"><span class="lab">${esc(t('fl_time'))}</span><input class="inp ltr" style="max-width:120px" value="${esc(FL.time)}" oninput="FL.time=this.value"></label>
      <div class="row"><button class="btn pri" onclick="flInstall()">${esc(t('fl_inst'))}</button>${a.installed ? `<button class="btn ghost" onclick="flRun()">${esc(t('fl_now'))}</button><button class="btn dng" onclick="flRemove()">${esc(t('fl_rm'))}</button>` : ''}</div>
      <p style="opacity:.7;font-size:12px;margin-top:10px">${esc(t('fl_perm'))}</p></div></div>
    <div class="panel"><h3>${esc(t('fl_dash'))}</h3><div class="pb">
      <label class="field"><span class="lab">${esc(t('fl_dash'))}</span><input class="inp ltr" value="${esc(FL.share)}" oninput="FL.share=this.value"></label>
      <div class="row"><button class="btn pri" onclick="flLoad(FL.share)">${esc(t('fl_save'))}</button><button class="btn ghost" onclick="flCsv()">${esc(t('fl_csv'))}</button></div>
      <div class="kv" style="margin-top:12px"><b>${cs.length}</b><span>${esc(t('fl_all'))}</span> &nbsp; <b>${bad}</b><span>${esc(t('fl_with'))}</span></div></div></div></div>
   <div class="panel" style="margin-top:14px;overflow:auto"><div class="pb">${cs.length ? `<table class="tbl" style="width:100%"><thead><tr><th>${esc(t('fl_pc'))}</th><th>${esc(t('fl_user'))}</th><th>${esc(t('fl_os'))}</th><th>${esc(t('fl_disk'))}</th><th>${esc(t('fl_sec'))}</th><th>${esc(t('fl_up'))}</th><th>${esc(t('fl_rep'))}</th><th>${esc(t('fl_al'))}</th></tr></thead><tbody>${rows}</tbody></table>` : `<div style="opacity:.7">${esc(t('fl_empty'))}</div>`}</div></div></div>`;
};
async function flInstall() { const r = await api('/api/agent/install', { share: FL.share, time: FL.time }); if (r && r.ok) { FL.a = r; toast(t('pf_saved'), 'ok'); render(); } else toast((r && r.message) || 'Error', 'bad'); }
async function flRun() { const r = await api('/api/agent/run'); if (r && r.ok) { toast(t('fl_now'), 'ok'); setTimeout(() => flLoad(), 8000); } else toast((r && r.message) || 'Error', 'bad'); }
async function flRemove() { const r = await api('/api/agent/remove'); if (r && r.ok) { FL.a = r; render(); } else toast((r && r.message) || 'Error', 'bad'); }
function flCsv() { const q = v => '"' + String(v == null ? '' : v).replace(/"/g, '""') + '"'; const rows = [['Computer', 'User', 'IP', 'Windows', 'Model', 'DiskFreePct', 'Security', 'UptimeDays', 'LastReport', 'Alerts']].concat(((FL.d && FL.d.computers) || []).map(c => [c.computer, c.user, c.ip, c.os, c.model, c.diskFreePct, c.score, c.uptimeDays, c.time, c.alerts.join(' ')])); dl('JupiterOX-fleet.csv', 'text/csv', rows.map(r => r.map(q).join(',')).join('\r\n')); }

/* ================= SMART DIAGNOSIS ================= */
Object.assign(L, {
  n_diagnose: ['Smart diagnosis', 'التشخيص الذكي'], d_diagnose: ['Tell the tool what is wrong. It runs only the checks that matter and explains the likely cause and what to do.', 'اكتب المشكلة بكلماتك. تشغّل الأداة الفحوصات المناسبة فقط وتشرح السبب الأرجح والمطلوب.'],
  dg_ph: ['Example: the internet is slow / the printer does not print / the PC is slow', 'مثال: النت بطيء / الطابعة مش بتطبع / الجهاز بطيء'], dg_run: ['Diagnose', 'شخّص'], dg_or: ['or pick a problem', 'أو اختر مشكلة'],
  dg_slow: ['PC is slow / freezing', 'الجهاز بطيء / بيهنج'], dg_net: ['Internet / network problem', 'مشكلة نت / شبكة'], dg_printer: ['Printer does not print', 'الطابعة لا تطبع'], dg_disk: ['Disk is full', 'القرص ممتلئ'], dg_crash: ['Restarts / blue screen / crashes', 'ريستارت / شاشة زرقاء / تعطّل'], dg_update: ['Windows Update problem', 'مشكلة تحديث ويندوز'], dg_general: ['General health check', 'فحص شامل'],
  dg_note: ['This is rule-based: it checks the known causes of each problem. It never changes anything on the PC.', 'تشخيص قائم على قواعد: يفحص الأسباب المعروفة لكل مشكلة، ولا يغيّر أي شيء في الجهاز.'], dg_guess: ['Understood as', 'فُهمت على أنها']
});
const DG = { text: '', pick: '' };
function dgMap(x) {
  x = (x || '').toLowerCase();
  const R = [['printer', /طابع|طباع|print/], ['net', /(^|\s)(ال)?نت($|\s)|انترنت|إنترنت|شبك|واي ?فاي|wi-?fi|internet|network|dns|router|راوتر|بطيء النت/], ['crash', /شاشة زرقاء|blue|crash|ريستارت|restart|بيفصل|بيقفل لوحده|تعطل|تعطّل|مش بيشتغل|boot|اقلاع|إقلاع/], ['update', /تحديث|update|ويندوز اب/], ['disk', /مساحة|ممتلئ|امتلا|full|هارد|قرص|disk|storage/], ['slow', /بطيء|بطئ|بطي|هنج|هنك|تهنيج|تقيل|slow|lag|freez|hang/]];
  for (const r of R) if (r[1].test(x)) return r[0]; return 'general';
}
TOOLS.diagnose = { form: T => `<div class="note">${esc(t('dg_note'))}</div>
  <div class="panel"><div class="pb"><div class="row"><input id="dgt" class="inp" style="flex:1" placeholder="${esc(t('dg_ph'))}" value="${esc(DG.text)}" oninput="DG.text=this.value;DG.pick=''" onkeydown="if(event.key==='Enter')dgGo()"><button class="btn pri" onclick="dgGo()">${esc(t('dg_run'))}</button></div>
  <div class="lab" style="margin:16px 0 8px">${esc(t('dg_or'))}</div>
  <div class="row" style="flex-wrap:wrap">${['slow', 'net', 'printer', 'disk', 'crash', 'update', 'general'].map(k => `<button class="btn sm ghost" onclick="dgGo('${k}')">${esc(t('dg_' + k))}</button>`).join('')}</div></div></div>` };
function dgGo(k) { const sym = k || dgMap(DG.text); toolStart('diagnose', { symptom: sym, lang: S.lang, text: '' }, 'end'); }
VIEWS.diagnose = function () { toolView('diagnose'); };

/* ---- boot ---- */
document.addEventListener('DOMContentLoaded', () => { document.documentElement.dataset.theme = S.theme; document.documentElement.lang = S.lang; document.documentElement.dir = S.lang === 'ar' ? 'rtl' : 'ltr'; $('hostn').textContent = HOST; drawRail(); render(); api('/api/settings/get').then(d => { if (d && d.legacy) { toast(t('st_legacy'), 'warn'); } }); });

</script>
</body>
</html>
'@

$htmlContent = $htmlTemplate.Replace('__CATALOG__', $catalogJson).Replace('__CATEGORIES__', $categoryJson).Replace('__PRESETS__', $presetsJson).Replace('__TOKEN__', $token).Replace('__LEGACY__', $legacyJs).Replace('__HOST__', $computerName)

# ---- Browser login (password is checked server-side as a SHA-256 hash)
$passHash  = 'c8ca4631479318c00a7be3bb216a3094c5e9b390573365a019eed4d75dd300b5'
$authed    = $false
$failCount = 0
$lockUntil = [datetime]::MinValue
# ---- Phase 1: logging, hardened password store, session policy, update check
$JX_VERSION = '1.5.0'
$JX_LOG     = Join-Path $outDir 'JupiterOX.log'
$jxDataDir  = Join-Path $env:ProgramData 'JupiterOX'
$authFile   = Join-Path $jxDataDir 'auth.json'
$cfgFile    = Join-Path $jxDataDir 'settings.json'
$sessionMin = 30
$lastAuthAct = Get-Date
function Write-JxLog([string]$lvl, [string]$msg) {
    try {
        if (-not (Test-Path -LiteralPath $outDir)) { return }
        if ((Test-Path -LiteralPath $JX_LOG) -and ((Get-Item -LiteralPath $JX_LOG).Length -gt 1MB)) { Move-Item -LiteralPath $JX_LOG -Destination ($JX_LOG + '.old') -Force }
        Add-Content -LiteralPath $JX_LOG -Value ('{0:yyyy-MM-dd HH:mm:ss} [{1}] {2}' -f (Get-Date), $lvl, $msg) -Encoding UTF8
    } catch {}
}
function Get-JxLogTail { try { if (Test-Path -LiteralPath $JX_LOG) { return ((Get-Content -LiteralPath $JX_LOG -Tail 200 -Encoding UTF8) -join "`n") } } catch {}; return '' }
function Protect-JxDir { try { & icacls.exe $jxDataDir /inheritance:r /grant:r '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-544:(OI)(CI)F' 2>&1 | Out-Null } catch { Write-JxLog 'WARN' ('ACL: ' + $_.Exception.Message) } }
function Test-BytesEqual([byte[]]$a, [byte[]]$b) { if ($a.Length -ne $b.Length) { return $false }; $d = 0; for ($i = 0; $i -lt $a.Length; $i++) { $d = $d -bor ($a[$i] -bxor $b[$i]) }; return ($d -eq 0) }
function New-Pbkdf2([string]$pw, [byte[]]$salt, [int]$iter) { $k = New-Object Security.Cryptography.Rfc2898DeriveBytes($pw, $salt, $iter); try { return $k.GetBytes(32) } finally { $k.Dispose() } }
function Set-JxPassword([string]$pw) {
    [void](New-Item -ItemType Directory -Path $jxDataDir -Force)
    $salt = New-Object byte[] 16; $rng = New-Object Security.Cryptography.RNGCryptoServiceProvider; $rng.GetBytes($salt); $rng.Dispose()
    $iter = 120000
    $o = @{ v = 1; iter = $iter; salt = [Convert]::ToBase64String($salt); hash = [Convert]::ToBase64String((New-Pbkdf2 $pw $salt $iter)) }
    [IO.File]::WriteAllText($authFile, (ConvertTo-Json -InputObject $o -Compress), (New-Object Text.UTF8Encoding($false)))
    Protect-JxDir
}
function Test-JxPassword([string]$pw) {
    if (Test-Path -LiteralPath $authFile) {
        try {
            $a = Get-Content -LiteralPath $authFile -Raw -Encoding UTF8 | ConvertFrom-Json
            return (Test-BytesEqual (New-Pbkdf2 $pw ([Convert]::FromBase64String([string]$a.salt)) ([int]$a.iter)) ([Convert]::FromBase64String([string]$a.hash)))
        } catch { Write-JxLog 'ERROR' ('Password store unreadable: ' + $_.Exception.Message); return $false }
    }
    $sha = [Security.Cryptography.SHA256]::Create()
    $hh = ([BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($pw)))).Replace('-', '').ToLower()
    if (Test-BytesEqual ([Text.Encoding]::ASCII.GetBytes($hh)) ([Text.Encoding]::ASCII.GetBytes($passHash))) {
        try { Set-JxPassword $pw; Write-JxLog 'INFO' 'Legacy password upgraded to a salted PBKDF2 store.' } catch { Write-JxLog 'WARN' ('Could not upgrade password store: ' + $_.Exception.Message) }
        return $true
    }
    return $false
}
function Invoke-JxPwChange($b) {
    $cur = [string]$b.current; $new = [string]$b.new
    if (-not (Test-JxPassword $cur)) { Write-JxLog 'WARN' 'Password change refused: wrong current password.'; return @{ ok = $false; message = 'Current password is wrong.' } }
    if ($new.Length -lt 8) { return @{ ok = $false; message = 'The new password must be at least 8 characters.' } }
    if ($new -eq $cur) { return @{ ok = $false; message = 'The new password must be different.' } }
    try { Set-JxPassword $new; Write-JxLog 'INFO' 'Password changed.'; return @{ ok = $true } } catch { Write-JxLog 'ERROR' ('Password change failed: ' + $_.Exception.Message); return @{ ok = $false; message = 'Could not save the password: ' + $_.Exception.Message } }
}
function Get-JxCfg { try { if (Test-Path -LiteralPath $cfgFile) { return (Get-Content -LiteralPath $cfgFile -Raw -Encoding UTF8 | ConvertFrom-Json) } } catch {}; return $null }
function Get-JxSettings {
    $c = Get-JxCfg; $u = ''; if ($c -and $c.updateUrl) { $u = [string]$c.updateUrl }
    return @{ ok = $true; version = $JX_VERSION; updateUrl = $u; log = $JX_LOG; sessionMin = $sessionMin; legacy = (-not (Test-Path -LiteralPath $authFile)) }
}
function Set-JxSettings($b) {
    $u = ([string]$b.updateUrl).Trim()
    if ($u -and ($u -notmatch '^https://[^\s]{4,300}$')) { return @{ ok = $false; message = 'The update address must start with https://' } }
    try { Save-JxCfgKey 'updateUrl' $u; Write-JxLog 'INFO' "Update address set: $u"; return @{ ok = $true } }
    catch { Write-JxLog 'ERROR' ('Settings save failed: ' + $_.Exception.Message); return @{ ok = $false; message = $_.Exception.Message } }
}
function Invoke-JxUpdate([bool]$download) {
    $c = Get-JxCfg; if (-not $c -or -not $c.updateUrl) { return @{ ok = $false; message = 'No update address is configured.' } }
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]3072 } catch {}
    try { $m = Invoke-RestMethod -Uri ([string]$c.updateUrl) -TimeoutSec 12 -ErrorAction Stop } catch { Write-JxLog 'WARN' ('Update check failed: ' + $_.Exception.Message); return @{ ok = $false; message = 'Could not reach the update address: ' + $_.Exception.Message } }
    try { $latest = [version][string]$m.version; $cur = [version]$JX_VERSION } catch { return @{ ok = $false; message = 'The update manifest has no valid version.' } }
    $newer = ($latest -gt $cur)
    $r = @{ ok = $true; current = $JX_VERSION; latest = [string]$latest; newer = $newer; notes = [string]$m.notes }
    if (-not $download) { Write-JxLog 'INFO' "Update check: current $JX_VERSION, latest $latest"; return $r }
    if (-not $newer) { $r.ok = $false; $r.message = 'You already have the latest version.'; return $r }
    $durl = [string]$m.url; $want = ([string]$m.sha256).Trim().ToLower()
    if ($durl -notmatch '^https://[^\s]{4,500}$') { $r.ok = $false; $r.message = 'The manifest download address must be https.'; return $r }
    if ($want -notmatch '^[0-9a-f]{64}$') { $r.ok = $false; $r.message = 'The manifest has no SHA-256, so the download was refused.'; return $r }
    $dir = Join-Path $outDir 'update'; [void](New-Item -ItemType Directory -Path $dir -Force)
    $f = Join-Path $dir ('JupiterOX_' + ([string]$latest -replace '[^0-9.]', '') + '.bat')
    try { Invoke-WebRequest -Uri $durl -OutFile $f -UseBasicParsing -TimeoutSec 120 -ErrorAction Stop } catch { Write-JxLog 'ERROR' ('Update download failed: ' + $_.Exception.Message); $r.ok = $false; $r.message = 'Download failed: ' + $_.Exception.Message; return $r }
    $got = (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower()
    if ($got -ne $want) { Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue; Write-JxLog 'ERROR' "Update hash mismatch (got $got, wanted $want). File deleted."; $r.ok = $false; $r.message = 'The downloaded file failed the SHA-256 check and was deleted.'; return $r }
    Write-JxLog 'INFO' "Update $latest downloaded and verified: $f"
    $r.path = $f; $r.dir = $dir; return $r
}
# ---- Phase 2: saved profiles (app sets) stored next to the password store
$profFile = Join-Path $jxDataDir 'profiles.json'
function Get-JxProfiles { try { if (Test-Path -LiteralPath $profFile) { $j = Get-Content -LiteralPath $profFile -Raw -Encoding UTF8 | ConvertFrom-Json; return @($j | Where-Object { $_.name }) } } catch { Write-JxLog 'WARN' ('Profiles unreadable: ' + $_.Exception.Message) }; return @() }
function Save-JxProfileList($list) { [void](New-Item -ItemType Directory -Path $jxDataDir -Force); [IO.File]::WriteAllText($profFile, (ConvertTo-Json -InputObject @($list) -Depth 4 -Compress), (New-Object Text.UTF8Encoding($false))); Protect-JxDir }
function Invoke-JxProfile([string]$act, $b) {
    $list = @(Get-JxProfiles | ForEach-Object { @{ name = [string]$_.name; apps = @($_.apps | ForEach-Object { [string]$_ }) } })
    if ($act -eq 'list') { return @{ ok = $true; profiles = $list } }
    $name = ([string]$b.name).Trim()
    if (-not $name -or $name.Length -gt 60) { return @{ ok = $false; message = 'Enter a profile name (up to 60 characters).' } }
    if ($act -eq 'delete') { $list = @($list | Where-Object { $_.name -ne $name }); Save-JxProfileList $list; Write-JxLog 'INFO' "Profile deleted: $name"; return @{ ok = $true; profiles = $list } }
    $apps = @($b.apps | ForEach-Object { [string]$_ } | Where-Object { $_ -match '^[A-Za-z0-9._+-]{2,120}$' } | Select-Object -Unique)
    if ($apps.Count -eq 0 -or $apps.Count -gt 400) { return @{ ok = $false; message = 'A profile needs between 1 and 400 programs.' } }
    $list = @($list | Where-Object { $_.name -ne $name }) + @(@{ name = $name; apps = $apps })
    Save-JxProfileList $list; Write-JxLog 'INFO' "Profile saved: $name ($($apps.Count) programs)"
    return @{ ok = $true; profiles = $list }
}
# ---- Phase 3: fleet dashboard + agent (scheduled task that drops a status file in a shared folder)
$JX_TASK = 'JupiterOX Agent'
function Save-JxCfgKey([string]$k, [string]$v) {
    $h = @{}; $c = Get-JxCfg; if ($c) { foreach ($pp in $c.PSObject.Properties) { $h[$pp.Name] = $pp.Value } }
    $h[$k] = $v; [void](New-Item -ItemType Directory -Path $jxDataDir -Force)
    [IO.File]::WriteAllText($cfgFile, (ConvertTo-Json -InputObject $h -Compress), (New-Object Text.UTF8Encoding($false))); Protect-JxDir
}
function Test-JxSharePath([string]$x) { return ($x -and $x.Length -le 240 -and $x -notmatch '["<>|*?]' -and ($x -match '^\\\\[^\\]+\\[^\\].*$' -or $x -match '^[A-Za-z]:\\.+')) }
function Get-JxAgent {
    $r = @{ ok = $true; installed = $false; share = ''; fleet = ''; self = [string]$env:JX_SELF }
    $c = Get-JxCfg; if ($c -and $c.fleetPath) { $r.fleet = [string]$c.fleetPath }
    try {
        $t = Get-ScheduledTask -TaskName $JX_TASK -ErrorAction Stop; $i = Get-ScheduledTaskInfo -TaskName $JX_TASK -ErrorAction Stop
        $r.installed = $true; $r.state = [string]$t.State
        if ($t.Actions -and $t.Actions[0].Arguments -match '--agent\s+"([^"]+)"') { $r.share = $Matches[1] }
        if ($i.LastRunTime -and $i.LastRunTime.Year -gt 2000) { $r.last = $i.LastRunTime.ToString('yyyy-MM-dd HH:mm'); $r.lastResult = [int]$i.LastTaskResult }
        if ($i.NextRunTime -and $i.NextRunTime.Year -gt 2000) { $r.next = $i.NextRunTime.ToString('yyyy-MM-dd HH:mm') }
    } catch {}
    return $r
}
function Install-JxAgent($b) {
    $share = ([string]$b.share).Trim().TrimEnd('\'); $time = ([string]$b.time).Trim(); if ($time -notmatch '^([01]\d|2[0-3]):[0-5]\d$') { $time = '12:00' }
    if (-not (Test-JxSharePath $share)) { return @{ ok = $false; message = 'Enter a shared folder like \\server\JupiterOX-Fleet (or a local folder like D:\Fleet).' } }
    $self = [string]$env:JX_SELF; if (-not $self -or -not (Test-Path -LiteralPath $self)) { return @{ ok = $false; message = 'The tool file could not be located.' } }
    try {
        $ad = Join-Path $jxDataDir 'agent'; [void](New-Item -ItemType Directory -Path $ad -Force)
        $bat = Join-Path $ad 'JupiterOX_1.bat'; Copy-Item -LiteralPath $self -Destination $bat -Force
        Protect-JxDir
        $act = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument ('/c ""' + $bat + '" --agent "' + $share + '""')
        $trg = New-ScheduledTaskTrigger -Daily -At $time
        $pri = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
        $set = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Minutes 20)
        [void](Register-ScheduledTask -TaskName $JX_TASK -Action $act -Trigger $trg -Principal $pri -Settings $set -Description 'JupiterOX: writes this PC status file to the shared fleet folder.' -Force -ErrorAction Stop)
        Write-JxLog 'INFO' "Agent installed: share=$share time=$time"
        return (Get-JxAgent)
    } catch { Write-JxLog 'ERROR' ('Agent install failed: ' + $_.Exception.Message); return @{ ok = $false; message = 'Could not create the scheduled task: ' + $_.Exception.Message } }
}
function Remove-JxAgent { try { Unregister-ScheduledTask -TaskName $JX_TASK -Confirm:$false -ErrorAction Stop; Write-JxLog 'INFO' 'Agent removed.'; return (Get-JxAgent) } catch { return @{ ok = $false; message = $_.Exception.Message } } }
function Start-JxAgent { try { Start-ScheduledTask -TaskName $JX_TASK -ErrorAction Stop; Write-JxLog 'INFO' 'Agent started manually.'; return @{ ok = $true } } catch { return @{ ok = $false; message = $_.Exception.Message } } }
function Get-JxFleet($b) {
    if ($b -and $null -ne $b.path) { $np = ([string]$b.path).Trim().TrimEnd('\'); if ($np -and -not (Test-JxSharePath $np)) { return @{ ok = $false; message = 'Enter a valid folder path.' } }; Save-JxCfgKey 'fleetPath' $np; Write-JxLog 'INFO' "Fleet folder set: $np" }
    $c = Get-JxCfg; $fp = ''; if ($c -and $c.fleetPath) { $fp = [string]$c.fleetPath }
    if (-not $fp) { return @{ ok = $true; configured = $false; computers = @() } }
    $job = Start-Job -ScriptBlock { param($d) try { @(Get-ChildItem -LiteralPath $d -Filter '*.json' -File -ErrorAction Stop | Select-Object -First 2000 | ForEach-Object { [IO.File]::ReadAllText($_.FullName) }) } catch { , @('__ERR__' + $_.Exception.Message) } } -ArgumentList $fp
    if (-not (Wait-Job $job -Timeout 10)) { Stop-Job $job; Remove-Job $job -Force; Write-JxLog 'WARN' "Fleet folder timed out: $fp"; return @{ ok = $false; message = 'The fleet folder did not answer within 10 seconds. Check the network path and permissions.' } }
    $raw = @(Receive-Job $job); Remove-Job $job -Force
    if ($raw.Count -eq 1 -and ([string]$raw[0]).StartsWith('__ERR__')) { return @{ ok = $false; message = ([string]$raw[0]).Substring(7) } }
    $list = @(); $now = Get-Date
    foreach ($t in $raw) {
        try {
            $o = $t | ConvertFrom-Json; if (-not $o.computer) { continue }
            $age = 9999; try { $age = [int]($now - [datetime]$o.time).TotalHours } catch {}
            $up = $null; try { $up = [int]($now - [datetime]$o.lastBoot).TotalDays } catch {}
            $al = @(); if ($age -gt 72) { $al += 'stale' }; if ($null -ne $o.diskFreePct -and [int]$o.diskFreePct -lt 15) { $al += 'disk' }; if ($null -ne $o.score -and [int]$o.score -lt 60) { $al += 'sec' }; if ($null -ne $up -and $up -gt 30) { $al += 'uptime' }
            $list += @{ computer = [string]$o.computer; user = [string]$o.user; os = [string]$o.os; model = [string]$o.model; ip = [string]$o.ip; diskFreePct = $o.diskFreePct; score = $o.score; uptimeDays = $up; time = [string]$o.time; ageHours = $age; version = [string]$o.version; fails = @($o.fails); alerts = $al }
        } catch { Write-JxLog 'WARN' ('Bad fleet file skipped: ' + $_.Exception.Message) }
    }
    $list = @($list | Sort-Object @{ Expression = { $_.alerts.Count }; Descending = $true }, @{ Expression = { $_.computer } })
    return @{ ok = $true; configured = $true; path = $fp; computers = $list }
}
$loginHtml = @'
<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>JupiterOX</title>
<link rel="icon" type="image/png" href="data:image/png;base64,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">
<link href="https://fonts.googleapis.com/css2?family=IBM+Plex+Mono:wght@400;500&family=IBM+Plex+Sans+Arabic:wght@400;600;700&display=swap" rel="stylesheet">
<style>
*{box-sizing:border-box;margin:0;padding:0}
body{min-height:100vh;display:grid;grid-template-columns:1.15fr 1fr;background:#EEEBE3;color:#17150F;font-family:'IBM Plex Sans Arabic','Segoe UI',Tahoma,sans-serif}
.l{background:#17150F;color:#EEEBE3;padding:56px;display:flex;flex-direction:column;justify-content:space-between}
.l svg.logo{display:block;width:100%;max-width:640px;height:auto;color:#EEEBE3}.l .logo .sig{filter:url(#sfInv)}
.l p{font:12px 'IBM Plex Mono',Consolas,monospace;letter-spacing:.14em;text-transform:uppercase;color:#8C877A;line-height:2}
.r{display:flex;align-items:center;justify-content:center;padding:40px}
.f{width:100%;max-width:340px}
.f span{font:11px 'IBM Plex Mono',Consolas,monospace;letter-spacing:.14em;text-transform:uppercase;color:#E8501A}
.f h1{font-size:26px;margin:10px 0 28px;letter-spacing:-.6px}
label{font:10.5px 'IBM Plex Mono',Consolas,monospace;letter-spacing:.12em;text-transform:uppercase;color:#8C877A;display:block;margin-bottom:8px}
input{width:100%;padding:12px 2px;border:0;border-bottom:2px solid #17150F;background:transparent;font-size:22px;letter-spacing:6px;outline:none;color:#17150F}
input:focus{border-bottom-color:#E8501A}
button{margin-top:26px;width:100%;padding:14px;border:0;background:#E8501A;color:#fff;font:600 14px inherit;cursor:pointer;border-radius:2px}
button:hover{background:#17150F}button:disabled{opacity:.5}
#m{min-height:22px;margin-top:14px;font-size:13px;color:#C0392B}
@media(max-width:800px){body{grid-template-columns:1fr}.l{padding:30px}.l b{font-size:44px}}
</style></head><body>
<div class="l"><svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" class="logo" viewBox="0 0 1500 262.5" role="img" aria-label="JUPITEROX"><defs><filter id="sfInv" x="0" y="0" width="100%" height="100%"><feColorMatrix type="matrix" values="-1 0 0 0 1  0 -1 0 0 1  0 0 -1 0 1  0 0 0 1 0" color-interpolation-filters="sRGB"/></filter><filter x="0%" y="0%" width="100%" height="100%" id="814545b15b"><feColorMatrix values="0 0 0 0 1 0 0 0 0 1 0 0 0 0 1 0 0 0 1 0" color-interpolation-filters="sRGB"/></filter><filter x="0%" y="0%" width="100%" height="100%" id="e3749ad00f"><feColorMatrix values="0 0 0 0 1 0 0 0 0 1 0 0 0 0 1 0.2126 0.7152 0.0722 0 0" color-interpolation-filters="sRGB"/></filter><clipPath id="7683c0de67"><path d="M 1.4 0 L 1498.6 0 L 1498.6 262 L 1.4 262 Z M 1.4 0 " clip-rule="nonzero"/></clipPath><clipPath id="afd6c10b0c"><rect x="0" width="1232" y="0" height="178"/></clipPath><clipPath id="eaa4790449"><path d="M 929.3 144 L 1364 144 L 1364 258 L 929.3 258 Z M 929.3 144 " clip-rule="nonzero"/></clipPath><mask maskUnits="userSpaceOnUse" id="cdb153ba74"><g filter="url(#814545b15b)"><g filter="url(#e3749ad00f)" transform="matrix(0.4672, 0, 0, 0.4675, 929.307, 143.8781)"><image x="0" y="0" width="931" xlink:href="data:image/png;base64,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" height="245" preserveAspectRatio="xMidYMid meet"/></g></g></mask><clipPath id="366bc19911"><path d="M 1057.6 3.6 L 1208.8 3.6 L 1208.8 154.1 L 1057.6 154.1 Z M 1057.6 3.6 " clip-rule="nonzero"/></clipPath><clipPath id="5c76a5e8b2"><path d="M 1106 63 L 1208.8 63 L 1208.8 92 L 1106 92 Z M 1106 63 " clip-rule="nonzero"/></clipPath><clipPath id="929c62ca32"><path d="M 1094 133 L 1143 133 L 1143 154.1 L 1094 154.1 Z M 1094 133 " clip-rule="nonzero"/></clipPath><clipPath id="00e7a6bfd3"><path d="M 1113 3.6 L 1154 3.6 L 1154 26 L 1113 26 Z M 1113 3.6 " clip-rule="nonzero"/></clipPath><clipPath id="f3fc72ecf8"><path d="M 1057.6 78 L 1062 78 L 1062 86 L 1057.6 86 Z M 1057.6 78 " clip-rule="nonzero"/></clipPath></defs><g clip-path="url(#7683c0de67)"></g><g transform="matrix(1, 0, 0, 1, 134, 4)"><g clip-path="url(#afd6c10b0c)"><g fill="currentColor" fill-opacity="1"><g transform="translate(0.929019, 124.728349)"><g><path d="M 33.4 -79.1 L 33.4 -96.9 L 127.4 -96.9 L 127.4 -40.4 C 127.4 -26.8 122.2 -16.6 111.9 -10.0 C 101.6 -3.3 85.9 0 64.8 0 C 42.7 0 26.9 -5.5 17.3 -16.5 C 14.5 -19.6 12.5 -22.8 11.2 -26.0 C 9.9 -29.1 9.1 -32.0 8.8 -34.6 C 8.5 -37.2 8.3 -39.3 8.3 -40.8 L 26.2 -40.8 C 26.2 -40.6 26.2 -39.7 26.3 -38.3 C 26.4 -37.0 26.8 -35.4 27.4 -33.5 C 28.1 -31.7 29.2 -29.8 30.9 -28.0 C 37.1 -21.2 48.4 -17.9 64.8 -17.9 C 73.7 -17.9 81.1 -18.4 86.7 -19.5 C 92.4 -20.5 96.8 -21.9 100.0 -23.7 C 103.1 -25.4 105.3 -27.3 106.7 -29.3 C 108.0 -31.3 108.8 -33.3 109.1 -35.2 C 109.4 -37.2 109.5 -39.0 109.5 -40.4 L 109.5 -79.1 Z M 33.4 -79.1 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(136.745467, 124.728349)"><g><path d="M 139 -96.9 L 139 -57.9 C 139.1 -55.6 139.0 -52.7 138.9 -49.4 C 138.7 -46.0 138.2 -42.4 137.4 -38.5 C 136.6 -34.6 135.3 -30.7 133.3 -26.7 C 131.4 -22.75 128.7 -19.0 125.3 -15.5 C 115.1 -5.2 99.7 0 79.3 0 L 68.0 0 C 47.7 0 32.4 -5.2 22.2 -15.5 C 18.6 -19.0 15.9 -22.75 14.0 -26.7 C 12.2 -30.7 10.8 -34.6 10.0 -38.5 C 9.1 -42.4 8.6 -46.0 8.5 -49.4 C 8.4 -52.7 8.3 -55.6 8.3 -57.9 L 8.3 -96.9 L 26.2 -96.9 L 26.2 -57.9 C 26.2 -55.2 26.3 -52.1 26.5 -48.6 C 26.7 -45.1 27.5 -41.5 28.7 -37.9 C 29.9 -34.3 31.9 -31.1 34.75 -28.1 C 41.5 -21.3 52.6 -17.9 68.0 -17.9 L 79.3 -17.9 C 94.7 -17.9 105.8 -21.3 112.6 -28.1 C 115.5 -31.1 117.6 -34.3 118.8 -37.9 C 120.0 -41.5 120.7 -45.1 120.9 -48.6 C 121.2 -52.1 121.3 -55.2 121.3 -57.9 L 121.3 -96.9 Z M 139 -96.9 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(284.19146, 124.728349)"><g><path d="M 75.6 -96.9 C 79.7 -96.9 84.4 -96.8 89.7 -96.6 C 95.1 -96.5 100.5 -95.9 106.0 -95.0 C 111.6 -94.1 116.7 -92.5 121.4 -90.4 C 126.1 -88.3 129.9 -85.3 132.8 -81.5 C 135.6 -77.6 137.1 -72.7 137.1 -66.6 C 137.1 -59.4 135.5 -53.6 132.4 -49.2 C 129.2 -44.8 124.9 -41.5 119.3 -39.25 C 113.7 -37.0 107.3 -35.5 100.0 -34.7 C 92.7 -33.9 84.9 -33.5 76.7 -33.4 L 26.2 -33.4 L 26.2 0 L 8.3 0 L 8.3 -96.9 Z M 71.2 -51.2 C 81.0 -51.2 89.1 -51.5 95.2 -52.1 C 101.3 -52.7 106.1 -53.5 109.4 -54.5 C 112.8 -55.6 115.2 -56.7 116.5 -58.1 C 117.8 -59.4 118.6 -60.8 118.9 -62.3 C 119.1 -63.8 119.2 -65.2 119.2 -66.6 C 119.2 -69.1 118.1 -71.1 116.0 -72.7 C 113.8 -74.3 110.9 -75.5 107.4 -76.4 C 103.9 -77.2 100.2 -77.9 96.2 -78.2 C 92.25 -78.6 88.4 -78.8 84.8 -78.9 C 81.1 -79.0 78.1 -79.1 75.6 -79.1 L 26.2 -79.1 L 26.2 -51.2 Z M 71.2 -51.2 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(429.699199, 124.728349)"><g><path d="M 26.2 0 L 8.3 0 L 8.3 -96.9 L 26.2 -96.9 Z M 26.2 0 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(464.172489, 124.728349)"><g><path d="M 8.3 -79.1 L 8.3 -96.9 L 148.1 -96.9 L 148.1 -79.1 L 87.2 -79.1 L 87.2 0 L 69.4 0 L 69.4 -79.1 Z M 8.3 -79.1 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(620.617524, 124.728349)"><g><path d="M 8.3 0 L 8.3 -96.8 L 141.1 -96.8 L 141.1 -78.9 L 26.2 -78.9 L 26.2 -62.4 L 113.0 -62.4 L 113.0 -44.6 L 26.2 -44.6 L 26.2 -17.9 L 141.1 -17.9 L 141.1 0 Z M 8.3 0 "/></g></g></g><g fill="currentColor" fill-opacity="1"><g transform="translate(770.001751, 124.728349)"><g><path d="M 141.1 -66.6 C 141.1 -59.1 139.3 -53.2 135.8 -48.7 C 132.3 -44.3 127.5 -41.0 121.4 -38.8 C 115.3 -36.7 108.3 -35.2 100.4 -34.3 L 143.9 0 L 114.9 0 L 72.7 -33.4 L 26.2 -33.4 L 26.2 0 L 8.3 0 L 8.3 -96.9 L 77.0 -96.9 C 80.4 -96.9 84.3 -96.8 88.8 -96.7 C 93.3 -96.6 97.9 -96.2 102.7 -95.7 C 107.5 -95.2 112.2 -94.4 116.8 -93.1 C 121.4 -91.9 125.5 -90.1 129.1 -87.9 C 132.8 -85.7 135.7 -82.9 137.8 -79.4 C 140.0 -75.9 141.1 -71.7 141.1 -66.6 Z M 71.2 -51.2 C 81.0 -51.2 89.1 -51.5 95.2 -52.1 C 101.3 -52.7 106.1 -53.5 109.4 -54.5 C 112.8 -55.6 115.2 -56.7 116.5 -58.1 C 117.8 -59.4 118.6 -60.8 118.9 -62.3 C 119.1 -63.8 119.2 -65.2 119.2 -66.6 C 119.2 -69.1 118.1 -71.1 116.0 -72.7 C 113.8 -74.3 110.9 -75.5 107.4 -76.4 C 103.9 -77.2 100.2 -77.9 96.2 -78.2 C 92.25 -78.6 88.4 -78.8 84.8 -78.9 C 81.1 -79.0 78.1 -79.1 75.6 -79.1 L 26.2 -79.1 L 26.2 -51.2 Z M 71.2 -51.2 "/></g></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(922.164059, 124.728349)"></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(961.067652, 124.728349)"></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(999.971244, 124.728349)"></g></g><g fill="#532f24" fill-opacity="1"><g transform="translate(1038.874837, 124.728349)"></g></g><g fill="#f5873a" fill-opacity="1"><g transform="translate(1077.785495, 124.728349)"><g><path d="M 142.2 -96.9 L 89.9 -49.7 L 144.8 0 L 118.2 0 L 76.6 -37.7 L 34.9 0 L 8.3 0 L 63.3 -49.7 L 11.1 -96.9 L 37.7 -96.9 L 76.6 -61.75 L 115.5 -96.9 Z M 142.2 -96.9 "/></g></g></g></g></g><g clip-path="url(#eaa4790449)"><g mask="url(#cdb153ba74)"><g class="sig" transform="matrix(0.4672, 0, 0, 0.4675, 929.307, 143.8781)"><image x="0" y="0" width="931" xlink:href="data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAA6MAAAD1CAIAAAAqO7Q8AAAABmJLR0QA/wD/AP+gvaeTAAACrklEQVR4nO3BMQEAAADCoPVPbQdvoAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAPgMcogAAbqQ1mcAAAAASUVORK5CYII=" height="245" preserveAspectRatio="xMidYMid meet"/></g></g></g><g clip-path="url(#366bc19911)"><path fill="#252f33" d="M 1207.5 67.1 C 1207.6 65.9 1207.6 64.7 1207.0 63.7 C 1206.8 63.3 1206.7 62.9 1206.5 62.5 C 1206.2 57.1 1203.8 52.3 1201.8 47.4 C 1200.6 45.4 1200.2 43.1 1198.3 41.5 C 1198.3 41.3 1198.3 41.2 1198.3 41.0 C 1196.3 36.2 1192.8 32.6 1189.6 28.7 C 1187.5 26.7 1185.7 24.5 1183.1 23.0 C 1181.0 20.25 1178.1 18.5 1175.3 16.6 C 1165.0 9.6 1153.8 5.1 1141.2 4.3 C 1135.1 3.4 1129.0 3.4 1122.9 4.6 C 1122.5 4.6 1122.2 4.7 1121.8 4.8 C 1121.0 4.8 1120.3 4.8 1119.5 4.9 C 1107.2 7.3 1096.1 12.3 1086.5 20.3 C 1080.2 25.6 1074.4 31.5 1070.2 38.6 C 1069.2 39.3 1069.0 40.5 1068.4 41.5 C 1067.4 42.9 1066.6 44.4 1066.0 46.1 C 1062.9 52.0 1060.5 58.1 1059.6 64.8 C 1059.0 65.9 1059.1 67.1 1059.1 68.3 C 1058.2 71.6 1058.5 75.0 1058.0 78.3 C 1057.8 80.6 1057.5 82.9 1058.6 85.2 C 1058.5 87.4 1058.2 89.6 1059.0 91.7 C 1059.3 92.8 1059.5 94.0 1059.8 95.1 C 1060.0 95.7 1060.2 96.3 1060.4 96.9 C 1060.5 98.1 1060.75 99.4 1061.4 100.5 C 1062.5 104.5 1063.9 108.5 1066.0 112.1 C 1066.4 112.9 1066.8 113.6 1067.2 114.4 C 1068.2 116.4 1069.2 118.5 1070.8 120.2 C 1077.2 130.2 1085.4 138.3 1095.9 144.0 C 1098.6 145.4 1101.25 146.8 1103.9 148.2 C 1104.8 148.5 1105.6 148.7 1106.4 149.0 C 1116.9 153.2 1127.7 154.8 1138.9 153.8 C 1141.9 154.0 1144.7 152.9 1147.7 152.9 C 1150.6 152.7 1153.3 151.5 1156.1 150.6 C 1165.5 147.6 1174.1 143.2 1181.5 136.6 C 1185.1 134.0 1188.2 130.8 1190.9 127.3 C 1192.4 126.2 1193.1 124.4 1194.3 123.1 C 1194.8 122.3 1195.3 121.5 1195.9 120.7 C 1197.3 118.7 1198.8 116.8 1199.5 114.3 C 1201.9 110.8 1203.7 106.9 1204.7 102.7 C 1204.8 102.6 1204.9 102.4 1204.8 102.2 C 1206.0 99.8 1206.6 97.2 1206.9 94.6 C 1207.2 93.6 1206.9 92.5 1207.6 91.6 C 1207.8 91.4 1208.1 91.1 1208.1 90.9 C 1208.5 83.0 1209.2 75.0 1207.5 67.1 Z M 1104.1 63.6 C 1104.1 63.6 1104.0 63.6 1104.0 63.6 C 1104.0 63.6 1104.0 63.6 1104.0 63.6 C 1104.1 63.6 1104.1 63.6 1104.1 63.6 Z M 1140.1 48.0 C 1140.1 48.0 1140.0 48.1 1140.0 48.1 C 1140.0 48.1 1140.0 48.0 1140.0 48.0 C 1140.0 48.0 1140.1 48.0 1140.1 48.0 C 1140.1 48.0 1140.1 48.0 1140.1 48.0 C 1140.1 48.0 1140.1 48.0 1140.1 48.0 Z M 1106.9 81.1 C 1106.9 81.1 1106.9 81.1 1106.9 81.1 C 1106.9 81.1 1106.9 81.1 1106.9 81.1 C 1106.9 81.1 1106.9 81.1 1106.9 81.1 Z M 1110.2 46.6 C 1110.3 46.7 1110.3 46.7 1110.4 46.8 C 1110.3 46.8 1110.3 46.8 1110.2 46.8 C 1110.2 46.7 1110.2 46.7 1110.2 46.6 Z M 1157.4 92.5 C 1157.3 92.4 1157.3 92.3 1157.3 92.2 C 1157.4 92.2 1157.5 92.2 1157.7 92.2 C 1157.6 92.3 1157.5 92.4 1157.4 92.5 Z M 1151.9 41.5 C 1151.8 41.5 1151.8 41.5 1151.7 41.5 C 1151.8 41.5 1151.8 41.5 1151.9 41.4 C 1151.9 41.5 1151.9 41.5 1151.9 41.5 Z M 1136.7 32 C 1136.6 32.0 1136.5 32.0 1136.4 32.0 C 1136.5 32.0 1136.7 31.9 1136.8 31.9 C 1136.8 31.9 1136.7 32.0 1136.7 32 Z M 1095.7 41.4 C 1095.75 41.4 1095.8 41.5 1095.8 41.6 C 1095.7 41.6 1095.7 41.6 1095.6 41.6 C 1095.6 41.5 1095.7 41.4 1095.7 41.4 Z M 1072.0 91.1 C 1072.0 91.2 1072.0 91.2 1072.0 91.2 C 1072.0 91.2 1072.0 91.2 1071.9 91.1 C 1072.0 91.1 1072.0 91.1 1072.0 91.1 Z M 1100.5 120.8 C 1100.5 120.8 1100.5 120.8 1100.5 120.8 C 1100.5 120.8 1100.5 120.8 1100.4 120.8 C 1100.5 120.8 1100.5 120.8 1100.5 120.8 Z M 1100.5 120.8 " fill-opacity="1" fill-rule="nonzero"/></g><g clip-path="url(#5c76a5e8b2)"><path fill="#fceeab" d="M 1207.5 67.1 C 1209.2 75.0 1208.5 83.0 1208.1 90.9 C 1208.1 91.1 1207.8 91.4 1207.6 91.6 C 1207.3 91.5 1207.1 91.3 1206.9 91.0 C 1205.5 89.5 1203.6 89.6 1201.8 89.6 C 1196.4 89.4 1191.1 90.0 1185.8 89.2 C 1181.7 88.6 1177.4 88.6 1173.7 86.6 C 1170.6 84.9 1167.5 86.1 1164.3 85.6 C 1160.4 85.0 1156.5 84.3 1152.6 83.75 C 1149.7 83.3 1147.1 82.2 1144.5 80.8 C 1137.5 77.2 1130.0 76.9 1122.4 77.5 C 1119.0 77.8 1115.7 78.6 1112.4 79.0 C 1111.9 79.0 1111.4 79.0 1110.9 79.0 C 1107.0 78.8 1106.4 77.9 1108.3 74.5 C 1109.4 72.5 1110.0 70.7 1108.1 69.0 C 1107.7 68.7 1107.5 68.2 1107.3 67.8 C 1105.8 64.8 1106.4 63.7 1109.6 63.5 C 1110.2 63.4 1110.8 63.4 1111.4 63.4 C 1117.6 63.9 1123.7 65.2 1129.7 66.6 C 1135.7 68.0 1141.6 68.9 1147.8 67.6 C 1152.5 66.5 1157.4 66.8 1162.3 66.8 C 1171.5 66.8 1180.7 67.1 1189.9 66.7 C 1190.6 66.6 1191.2 66.8 1191.9 66.9 C 1195.9 66.8 1200.0 67.0 1204.0 66.4 C 1205.2 66.2 1206.5 66.2 1207.5 67.1 Z M 1207.5 67.1 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#f36612" d="M 1204.8 102.2 C 1204.9 102.4 1204.8 102.6 1204.7 102.7 C 1203.9 103.4 1202.9 103.5 1202.0 103.6 C 1190.8 103.9 1179.7 104.9 1168.6 104.8 C 1157.6 104.7 1146.7 104.8 1135.7 104.8 C 1133.6 104.8 1131.5 105.1 1129.4 105.4 C 1126.4 105.9 1124.4 107.3 1123.4 110.1 C 1118.4 115.0 1112.4 116.6 1105.7 115.4 C 1102.0 114.7 1098.3 113.8 1094.7 112.7 C 1094.4 112.6 1094.1 112.5 1093.9 112.3 C 1092.1 110.4 1089.9 108.8 1088.5 106.4 C 1087.9 105.2 1087.3 103.9 1089.3 103.3 C 1091.1 102.8 1089.4 101.2 1090.3 100.4 C 1088.3 97.7 1085.4 97.0 1082.5 97.0 C 1076.4 97.0 1070.3 97.3 1064.2 98.1 C 1062.8 98.3 1061.3 98.5 1060.4 96.9 C 1060.2 96.3 1060.0 95.7 1059.8 95.1 C 1062.2 93.7 1065.0 93.8 1067.6 93.7 C 1071.6 93.6 1075.5 93.8 1079.4 93.3 C 1078.0 92.2 1076.3 92.7 1074.7 92.4 C 1073.7 92.2 1072.0 92.9 1072.0 90.8 C 1074.1 89.7 1076.4 90.3 1078.6 90.2 C 1084.1 90.0 1089.7 90.0 1094.7 87.4 C 1097.7 86.4 1100.2 84.3 1103.4 83.4 C 1111.9 81.0 1119.4 82.0 1125.7 88.7 C 1126.5 89.5 1127.5 90.2 1128.5 90.8 C 1129.8 91.6 1131.3 91.3 1132.7 91.3 C 1139.7 91.4 1146.7 91.3 1153.7 91.4 C 1155.0 91.4 1157.2 90.9 1157.4 92.6 C 1157.6 94.1 1155.5 94.2 1154.1 94.2 C 1153.4 94.3 1153.0 94.8 1152.5 95.3 C 1151.8 95.8 1151.0 95.9 1150.2 95.9 C 1144.3 95.8 1138.3 96.2 1132.4 95.7 C 1128.2 95.3 1124.8 93.5 1121.7 90.5 C 1115.7 84.6 1106.3 84.1 1100.0 89.3 C 1104.6 86.7 1109.5 86.0 1114.6 87.1 C 1119.9 88.2 1123.5 91.7 1125.4 96.6 C 1126.0 98.2 1126.4 98.8 1128.1 98.5 C 1130.3 98.2 1132.6 98.3 1134.8 98.7 C 1141.0 99.4 1147.1 99.5 1153.4 99.1 C 1160.0 98.6 1166.7 98.3 1173.4 99.7 C 1178.2 100.8 1183.0 99.7 1187.8 99.2 C 1190.4 98.9 1192.8 98.8 1195.3 99.7 C 1197.5 100.4 1199.9 99.8 1202.2 100.1 C 1203.5 100.3 1205.2 100.0 1204.8 102.2 Z M 1204.8 102.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#ee914e" d="M 1141.2 4.3 C 1153.8 5.1 1165.0 9.6 1175.3 16.6 C 1178.1 18.5 1181.0 20.2 1183.1 23.0 C 1182.9 24.7 1181.5 24.8 1180.3 24.9 C 1173.25 25.2 1166.3 27.1 1159.2 26.3 C 1156.9 26.1 1155.4 27.5 1153.7 28.5 C 1150.8 28.2 1148.2 28.9 1145.6 30.2 C 1143.9 31.0 1142.1 31.3 1140.0 31.2 C 1137.9 31.2 1135.8 32.3 1133.9 33.0 C 1128.9 34.8 1124.1 33.75 1119.3 33.3 C 1117.4 33.2 1115.6 32.9 1114.0 34.0 C 1113.4 34.4 1112.7 34.4 1112.0 34.4 C 1106.6 34.3 1101.2 33.6 1095.9 35.6 C 1095.3 35.8 1094.6 35.7 1094.0 35.4 C 1091.6 32.6 1091.8 29.1 1091.3 25.9 C 1091.0 24.3 1092.7 23.8 1093.9 24.0 C 1097.8 24.8 1101.8 23.4 1105.7 24.8 C 1107.5 25.4 1109.5 25.2 1111.3 24.1 C 1112.7 23.2 1114.1 24.0 1115.5 24.3 C 1120.9 23.9 1126.4 24.5 1131.8 24.4 C 1132.6 24.4 1133.4 24.5 1134.1 24.2 C 1139.4 22.1 1145.0 21.6 1150.5 20.5 C 1151.2 20.4 1152.3 20.5 1152.4 19.6 C 1152.6 18.8 1151.7 18.3 1151.0 17.9 C 1147.3 15.5 1144.7 12.0 1141.7 8.8 C 1140.6 7.6 1139.3 6.1 1141.2 4.3 Z M 1141.2 4.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#c96127" d="M 1190.9 127.3 C 1188.2 130.8 1185.1 134.0 1181.5 136.6 C 1177.0 135.7 1172.6 135.0 1168.3 137.6 C 1165.8 139.1 1163.3 138.9 1160.9 137.4 C 1156.0 134.3 1150.8 134.0 1145.1 135.2 C 1140.2 136.2 1135.2 136.8 1130.2 137.2 C 1127 137.5 1124.0 136.7 1121.1 135.5 C 1115.8 133.8 1111.8 130.1 1107.3 127.0 C 1106.8 126.6 1106.5 126.1 1107.2 125.6 C 1114.4 123.8 1121.8 123.0 1129.1 122.0 C 1130.2 121.8 1131.2 122.3 1132.1 122.8 C 1132.4 122.9 1132.7 123.0 1133.0 123.1 C 1138.8 125.6 1144.5 124.1 1150.2 122.4 C 1153.0 121.6 1155.9 120.9 1158.9 120.4 C 1162.1 121.4 1165.4 121.0 1168.7 121.1 C 1169.9 121.1 1171.2 121.1 1172.4 121.1 C 1173.2 121.1 1174.1 121.0 1174.6 121.6 C 1178.5 125.2 1183.5 124.9 1188.25 125.7 C 1189.3 125.9 1190.7 125.6 1190.9 127.3 Z M 1190.9 127.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#cc662d" d="M 1115.6 25.2 C 1114.0 25.2 1112.5 23.5 1110.6 25.6 C 1109.6 26.6 1106.7 26.2 1104.7 25.5 C 1102.7 24.9 1100.9 24.5 1098.8 25.2 C 1097.2 25.7 1095.6 25.0 1094.0 24.7 C 1092.7 24.5 1091.5 24.7 1091.9 26.5 C 1092.6 29.4 1093.3 32.2 1094.1 35.1 C 1092.9 37.4 1090.5 37.1 1088.4 37.7 C 1085.8 37.9 1083.2 37.8 1080.6 37.8 C 1078.1 37.7 1075.6 37.9 1073.2 38.8 C 1072.2 39.2 1071.1 39.5 1070.2 38.6 C 1074.4 31.5 1080.2 25.6 1086.5 20.3 C 1096.1 12.3 1107.2 7.3 1119.5 4.9 C 1120.3 4.8 1121.0 4.8 1121.8 4.8 C 1122.2 4.7 1122.6 4.5 1122.9 4.6 C 1123.7 4.7 1124.9 4.2 1125.1 5.4 C 1125.4 6.4 1124.8 7.2 1124.0 7.8 C 1123.4 8.2 1122.7 8.2 1121.9 8.5 C 1122.5 10.3 1123.5 11.8 1124.6 13.2 C 1125.3 14.1 1126.4 15.0 1125.7 16.3 C 1125.0 17.5 1123.7 17.3 1122.6 17.25 C 1120.4 17.2 1118.3 17.5 1116.3 18.2 C 1115.1 18.7 1114.8 19.2 1115.4 20.4 C 1116.2 21.9 1116.9 23.5 1115.6 25.2 Z M 1115.6 25.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#dbb580" d="M 1095.3 88.2 C 1090.1 90.8 1084.5 90.9 1079.0 91.0 C 1075.5 88.6 1071.7 89.2 1068.1 90.3 C 1066.7 90.8 1065.4 91.3 1064.0 91.3 C 1062.3 91.2 1060.6 91.4 1059.0 91.7 C 1058.2 89.6 1058.5 87.3 1058.6 85.2 C 1061.8 82.6 1059.5 80.5 1058.0 78.3 C 1058.5 75.0 1058.2 71.6 1059.1 68.3 C 1059.6 67.9 1060.1 67.6 1060.7 67.7 C 1065.3 68.6 1069.0 66.2 1073.0 64.6 C 1075.4 63.6 1077.6 62.1 1080.4 62.7 C 1081.3 63.2 1081.5 64.1 1081.7 64.9 C 1083.5 72.3 1088.2 78.2 1092.3 84.4 C 1093.1 85.5 1094.3 86.2 1095.4 87.0 C 1095.6 87.4 1095.6 87.8 1095.3 88.2 Z M 1095.3 88.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#a63a0f" d="M 1120.9 134.7 C 1126.1 136.8 1131.3 136.6 1136.7 135.5 C 1141.3 134.5 1146.0 134.3 1150.7 133.5 C 1154.4 132.9 1157.6 134.4 1160.5 136.3 C 1164.0 138.7 1167.2 137.7 1170.3 135.9 C 1173.9 133.7 1177.4 135.5 1181.0 135.6 C 1181.2 135.7 1181.3 136.3 1181.5 136.6 C 1174.1 143.2 1165.5 147.6 1156.1 150.6 C 1153.3 151.5 1150.6 152.7 1147.6 152.9 C 1144.7 152.9 1141.9 154.0 1138.9 153.8 C 1138.1 153.3 1136.5 154.3 1136.2 152.7 C 1136.0 151.3 1137.0 150.6 1137.9 149.9 C 1139.0 149.0 1141.1 148.6 1140.6 146.9 C 1140.1 145.3 1137.9 146.4 1136.8 145.9 C 1133.3 144.4 1128.8 145.3 1126.1 141.4 C 1125.0 139.8 1122.7 139.4 1121.4 137.7 C 1120.6 136.8 1119.6 136.1 1120.1 134.7 C 1120.4 134.5 1120.6 134.5 1120.9 134.7 Z M 1120.9 134.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa7c1b" d="M 1080.6 63.0 C 1077.5 63.3 1074.7 64.6 1071.9 66.0 C 1067.8 67.9 1063.75 69.6 1059.1 68.3 C 1059.1 67.1 1059.0 65.9 1059.6 64.8 C 1062.1 63.6 1065.0 63.7 1067.4 62.7 C 1067.3 62.7 1066.9 62.8 1066.5 62.8 C 1065.6 62.9 1064.5 62.9 1064.5 61.8 C 1064.4 60.7 1065.6 60.6 1066.4 60.6 C 1070.0 60.6 1073.5 60.5 1077.0 59.4 C 1077.6 59.2 1078.8 59.3 1078.6 58.6 C 1078.0 55.6 1081.2 52.8 1079.0 49.7 C 1078.3 48.7 1078.6 47.4 1079.6 46.5 C 1085.3 45.8 1091.1 45.3 1096.9 45.3 C 1100.3 45.3 1103.6 45.4 1107.0 45.4 C 1108.2 45.4 1109.4 45.3 1110.3 46.2 C 1110.2 48.0 1108.7 47.4 1107.8 47.6 C 1104.8 47.9 1101.9 47.2 1099.0 47.0 C 1099.9 47.2 1101.0 46.8 1101.8 47.4 C 1104.2 48.9 1107.0 48.8 1109.7 48.9 C 1110.9 49.0 1112.3 49.0 1112.9 50.4 C 1113.4 51.9 1112.4 52.9 1111.5 54.0 C 1110.7 55.0 1108.6 55.4 1109.1 56.9 C 1109.6 58.2 1111.5 57.6 1112.8 57.9 C 1116.8 58.8 1120.9 58.6 1124.9 59.4 C 1126.1 59.6 1127.4 59.8 1128.3 60.7 C 1129.5 61.9 1130.3 63.2 1128.6 64.6 C 1126.7 65.2 1125.0 64.5 1123.2 64.1 C 1116.4 62.6 1109.6 63.0 1102.8 63.5 C 1102.5 63.5 1102.2 63.5 1101.8 63.4 C 1096.8 62.2 1091.7 62.7 1086.6 63.1 C 1084.6 63.4 1082.6 63.6 1080.6 63.0 Z M 1080.6 63.0 " fill-opacity="1" fill-rule="nonzero"/><g clip-path="url(#929c62ca32)"><path fill="#8b2a08" d="M 1120.2 134.7 C 1120.3 135.8 1121.1 136.4 1121.8 137.1 C 1123.9 139.5 1127.0 140.5 1129.0 143.0 C 1129.8 144.1 1131.5 143.8 1132.8 144.1 C 1135.4 144.7 1138.2 144.6 1140.8 145.7 C 1142.5 146.5 1142.4 147.4 1141.1 148.5 C 1140.4 149.1 1139.6 149.7 1138.8 150.2 C 1137.9 150.8 1136.7 151.2 1136.7 152.4 C 1136.7 153.9 1138.4 153.0 1138.9 153.8 C 1127.7 154.8 1116.9 153.2 1106.4 149.0 C 1105.6 148.7 1104.8 148.5 1103.9 148.2 C 1101.25 146.8 1098.6 145.4 1095.9 144.0 C 1096.0 143.1 1096.8 142.5 1095.6 141.4 C 1093.2 139.1 1094.9 135.3 1098.2 134.6 C 1100.1 134.2 1102.0 134.2 1103.9 134.4 C 1106.2 134.7 1108.5 134.6 1110.8 134.2 C 1114.0 133.7 1117.2 133.75 1120.2 134.7 Z M 1120.2 134.7 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#faa125" d="M 1122.6 110.25 C 1123.8 104.1 1128.9 104.1 1133.4 104.0 C 1148.5 103.7 1163.6 104.0 1178.7 103.8 C 1187.3 103.6 1196.0 102.6 1204.7 102.7 C 1203.7 106.9 1201.9 110.8 1199.5 114.3 C 1199.1 114.5 1199.6 114.4 1199.2 114.5 C 1194.0 116.5 1188.6 115.9 1183.25 115.2 C 1182.9 115.2 1182.7 114.8 1182.5 114.4 C 1182.6 113.0 1183.7 113.0 1184.6 113.0 C 1188.5 112.8 1192.3 112.0 1194.7 112.2 C 1180.9 111.9 1165.6 110.3 1150.3 110.6 C 1144.9 110.7 1139.5 111.6 1134.6 114.1 C 1134.5 114.2 1134.3 114.3 1134.2 114.4 C 1134.0 114.5 1133.7 114.6 1133.4 114.6 C 1131.4 113.7 1130.1 112.1 1128.8 110.4 C 1127.6 108.8 1126.3 108.4 1124.8 109.9 C 1124.5 110.2 1124.1 110.4 1123.7 110.6 C 1123.3 110.7 1122.9 110.6 1122.6 110.25 Z M 1122.6 110.25 " fill-opacity="1" fill-rule="nonzero"/><g clip-path="url(#00e7a6bfd3)"><path fill="#d97033" d="M 1115.6 25.2 C 1115.8 23.2 1115.5 21.4 1114.1 19.8 C 1113.2 18.7 1113.5 18.0 1115.1 17.6 C 1117.9 17.0 1120.6 16.2 1123.6 16.5 C 1124.2 16.6 1125.0 16.7 1125.3 15.8 C 1125.6 15.2 1124.9 14.9 1124.6 14.4 C 1123.7 13.2 1122.7 12.1 1122.2 10.8 C 1121.8 9.7 1118.2 6.9 1123.3 7.5 C 1124.2 7.6 1124.9 6.2 1124.6 5.5 C 1124.2 4.2 1122.7 5.2 1121.8 4.8 C 1128.2 3.4 1134.7 3.3 1141.2 4.3 C 1140.3 6.5 1141.7 7.8 1142.9 9.1 C 1146.0 12.3 1148.8 15.8 1152.6 18.1 C 1153.4 18.6 1154.2 19.0 1153.9 20.1 C 1153.5 21.2 1152.6 21.0 1151.7 21.2 C 1146.0 22.3 1140.1 22.7 1134.6 24.9 C 1133.2 25.5 1131.5 25.2 1130.0 25.2 C 1125.2 25.3 1120.4 25.2 1115.6 25.2 Z M 1115.6 25.2 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#ac4f20" d="M 1120.2 134.7 C 1115.4 134.3 1110.6 135.5 1105.8 135.3 C 1102.9 135.1 1100.0 135.1 1097.1 135.4 C 1096.7 135.5 1096.25 135.5 1096.0 135.75 C 1094.5 137.1 1095.9 138.0 1096.7 138.9 C 1095.7 139.8 1093.9 140.7 1096.9 141.2 C 1097.7 141.4 1098.5 141.9 1098.4 142.7 C 1098.2 144.2 1096.4 142.9 1095.8 144.0 C 1085.4 138.25 1077.2 130.2 1070.8 120.2 C 1072.1 119.0 1073.7 119.3 1075.2 119.5 C 1077.3 119.7 1079.4 120.1 1081.4 120.6 C 1083.5 121.1 1085.7 121.3 1087.7 120.7 C 1091.7 119.5 1095.7 119.8 1099.7 120.1 C 1101.9 122.3 1105.0 123.5 1106.8 126.0 C 1109.8 127.1 1111.7 129.6 1114.4 131.1 C 1116.5 132.3 1118.5 133.8 1120.9 134.7 C 1120.7 134.7 1120.5 134.7 1120.2 134.7 Z M 1120.2 134.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fce095" d="M 1133.1 114.3 C 1133.3 114.4 1133.5 114.4 1133.6 114.4 C 1136.2 116.4 1139.0 116.7 1142.1 116.0 C 1149.5 114.1 1156.7 115.4 1164.0 116.6 C 1166.1 116.9 1168.3 117.2 1170.4 116.9 C 1176.1 116.2 1181.5 116.9 1186.8 119.1 C 1188.6 119.8 1190.6 119.9 1192.6 119.9 C 1193.7 119.9 1194.9 119.8 1195.9 120.7 C 1195.3 121.5 1194.8 122.3 1194.3 123.1 C 1192.1 122.8 1189.9 122.6 1187.7 122.8 C 1182.2 123.4 1176.8 121.7 1171.4 121.6 C 1170.5 121.6 1169.5 121.4 1168.6 121.9 C 1165.3 121.5 1161.7 123.2 1158.6 120.8 C 1157.4 120.5 1156.3 120.0 1155.3 119.1 C 1153.4 117.2 1151.7 117.1 1149.8 119.0 C 1144.9 123.8 1138.9 124.5 1132.5 123.6 L 1132.5 123.6 C 1131.1 122.1 1129.5 121.7 1127.3 122.1 C 1125.7 122.4 1123.8 122.3 1122.2 121.7 C 1118.2 120.0 1114.0 120.3 1109.9 120.7 C 1106.9 121.1 1103.9 121.25 1100.9 120.7 C 1098.4 120 1096.6 118.6 1096.3 115.8 C 1097.4 114.5 1098.7 114.9 1100.1 115.0 C 1103.1 115.2 1106.2 115.7 1109.2 115.9 C 1115.0 116.2 1119.9 114.7 1123.7 110.2 C 1123.9 110.0 1124.1 109.8 1124.3 109.6 C 1125.9 108.9 1126.9 110.1 1127.8 110.9 C 1129.5 112.2 1131.2 113.4 1133.1 114.3 Z M 1133.1 114.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcf0c9" d="M 1189.6 28.7 C 1192.8 32.6 1196.3 36.2 1198.3 41.0 C 1196.9 42.1 1195.3 42.0 1193.8 41.7 C 1189.7 40.9 1185.7 41.2 1181.8 42.4 C 1180.7 42.8 1179.5 42.9 1178.3 42.9 C 1177.2 43.0 1176.1 43.1 1175.0 43.4 C 1172.7 43.5 1170.5 43.6 1168.3 43.8 C 1167.9 43.7 1167.5 43.5 1167.2 43.1 C 1166.9 41.2 1166.5 40.0 1164.2 41.5 C 1162.5 42.7 1160.4 42.1 1158.4 42.4 C 1156.1 42.9 1153.9 42.9 1151.8 41.75 C 1152.4 38.9 1154.8 39.4 1156.7 39.2 C 1157.8 39.0 1159.0 39.6 1160.2 39.4 C 1160.7 39.4 1161.4 39.3 1161.6 38.7 C 1161.9 38.0 1161.3 37.7 1160.9 37.3 C 1159.0 35.3 1158.1 33.0 1159.3 30.2 C 1160.4 29.6 1161.7 29.4 1162.6 30.1 C 1165.3 32.4 1168.4 31.7 1171.4 31.3 C 1177.5 30.5 1183.6 30.2 1189.6 28.7 Z M 1189.6 28.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d95913" d="M 1090.6 100.4 C 1090.4 101.5 1090.8 102.6 1091.3 103.6 C 1087.8 104.1 1087.9 104.1 1089.8 107.0 C 1091.0 108.9 1093.2 109.8 1094.1 111.9 C 1093.1 113.0 1091.8 112.9 1090.6 112.9 C 1086.8 112.8 1083.1 113.3 1079.3 113.8 C 1074.7 114.4 1070.2 114.1 1066.0 112.1 C 1063.9 108.5 1062.5 104.5 1061.4 100.5 C 1060.9 99.4 1061.5 98.9 1062.5 98.7 C 1063.2 98.6 1063.9 98.6 1064.5 98.9 C 1070.3 101.7 1076.2 99.9 1082.1 99.7 C 1084.9 99.6 1087.9 98.8 1090.6 100.4 Z M 1090.6 100.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fc871f" d="M 1152.3 95.1 C 1151.6 93.9 1152.0 93.4 1153.4 93.4 C 1154.6 93.3 1156.0 93.8 1157.7 92.2 C 1154.6 92.2 1152.1 92.2 1149.6 92.2 C 1143.4 92.2 1137.1 92.2 1130.8 92.2 C 1129.7 92.2 1128.5 92.4 1127.8 91.0 C 1128.3 89.2 1129.9 89.4 1131.25 89.0 C 1139.2 89.2 1147.1 88.5 1155.0 88.4 C 1156.8 88.3 1158.5 88.3 1160.2 89.0 C 1164.3 90.7 1168.6 90.6 1173 90.7 C 1183.1 91.0 1193.1 89.8 1203.2 90.1 C 1204.7 90.2 1206.3 89.8 1207.5 91.2 C 1207.5 91.3 1207.5 91.5 1207.6 91.6 C 1206.9 92.5 1207.2 93.6 1206.9 94.6 C 1206.2 96.1 1204.7 96.0 1203.4 96.0 C 1197.4 96.2 1191.5 96.6 1185.5 97.1 C 1180.1 97.6 1174.7 96.2 1169.3 96.6 C 1164.4 97.1 1159.5 96.5 1154.7 96.0 C 1153.8 95.9 1152.9 95.8 1152.3 95.1 Z M 1152.3 95.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#faa324" d="M 1152.3 95.1 C 1155.6 95.2 1159.0 95.9 1162.2 96.0 C 1166.4 96.1 1170.8 95.3 1174.9 95.8 C 1181.2 96.6 1187.3 96.0 1193.4 95.6 C 1197.9 95.3 1202.5 95.6 1206.9 94.6 C 1206.6 97.2 1206.0 99.8 1204.8 102.2 C 1204.5 100.7 1203.3 101.0 1202.3 100.9 C 1199.2 100.7 1196.1 100.9 1192.9 100.0 C 1189.8 99.25 1186.2 100.2 1182.9 100.6 C 1179.1 101.1 1175.4 101.1 1171.7 100.4 C 1165.0 99.2 1158.4 99.7 1151.7 100.1 C 1145.8 100.5 1140.0 100.6 1134.2 99.2 C 1134.25 97.2 1135.8 97.3 1137.1 97.3 C 1140.0 97.2 1142.8 97.0 1145.7 96.7 C 1147.3 96.5 1148.7 96.1 1150.0 95.1 C 1150.7 95.1 1151.5 95.1 1152.3 95.1 Z M 1152.3 95.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fab248" d="M 1195.9 120.7 C 1191.7 120.8 1187.9 120.5 1183.8 118.8 C 1180.7 117.5 1176.8 116.9 1173.1 117.6 C 1168.0 118.5 1163.0 117.5 1158.1 116.6 C 1152.3 115.5 1146.7 115.9 1141.0 117.0 C 1136.6 117.9 1135.4 117.4 1133.6 114.4 C 1133.6 114.4 1133.7 114.2 1133.7 114.2 C 1140.9 111.4 1148.4 110.7 1155.9 111.3 C 1162.8 111.8 1169.6 112.25 1176.4 112.3 C 1178.7 112.3 1180.9 112.5 1182.6 114.3 C 1183.6 115.0 1184.7 115.0 1185.9 114.9 C 1190.4 114.8 1195.0 115.0 1199.5 114.3 C 1198.8 116.8 1197.3 118.7 1195.9 120.7 Z M 1195.9 120.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#de5c14" d="M 1079.5 47.4 C 1079.4 47.5 1079.25 47.8 1079.3 47.9 C 1082.5 51.5 1078.6 55.3 1079.7 58.9 C 1080.2 60.4 1078.9 60.0 1078.1 60.2 C 1073.8 61.6 1069.3 61.3 1064.9 61.7 C 1066.6 62.7 1068.6 61.2 1070.7 62.6 C 1066.8 63.5 1063.5 65.2 1059.6 64.8 C 1060.5 58.1 1062.9 52.0 1066.0 46.1 C 1067.0 45.75 1068.0 45.5 1069.0 46.1 C 1071.5 47.0 1074.2 46.6 1076.8 46.4 C 1077.9 46.3 1078.9 46.1 1079.5 47.4 Z M 1079.5 47.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fdcd5b" d="M 1201.8 47.4 C 1203.8 52.3 1206.2 57.1 1206.5 62.5 C 1201.0 62.2 1195.6 63.4 1190.1 62.5 C 1187.3 61.0 1186.6 58.3 1185.9 55.6 C 1188.6 53.8 1190.2 51.6 1188.9 48.1 C 1188.8 47.9 1189.1 47.7 1189.4 47.5 C 1191.8 46.8 1194.2 47.0 1196.6 47.3 C 1198.3 47.5 1200.0 47.6 1201.8 47.4 Z M 1201.8 47.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f6a863" d="M 1189.6 28.7 C 1189.3 30.3 1188.0 30.4 1186.7 30.5 C 1180.0 30.9 1173.3 31.9 1166.6 33.0 C 1165.4 33.2 1164.7 32.4 1164.1 31.9 C 1162.7 30.5 1161.2 30.1 1159.3 30.6 C 1156.2 32.4 1153.6 31.4 1153.4 28.2 C 1155.3 25.5 1157.7 24.9 1160.8 25.7 C 1162.2 26.1 1164.0 26.1 1165.4 25.7 C 1170.2 24.2 1175.2 25.1 1180.0 24.1 C 1181.1 23.9 1182.3 23.9 1183.1 23.0 C 1185.7 24.5 1187.5 26.7 1189.6 28.7 Z M 1189.6 28.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#dba86e" d="M 1096.4 116.1 C 1097.7 117.6 1098.7 119.3 1100.5 120.2 C 1100.7 120.4 1100.6 120.6 1100.5 120.8 C 1096.0 121.0 1091.5 120.3 1087.0 121.8 C 1084.5 122.7 1081.7 121.6 1079.1 121.0 C 1076.4 120.3 1073.6 120.2 1070.8 120.2 C 1069.2 118.5 1068.2 116.4 1067.2 114.4 C 1071.4 113.6 1075.7 114.3 1079.8 114.8 C 1084.9 115.4 1089.8 114.5 1094.8 114.6 C 1095.8 114.6 1096.3 115.1 1096.4 116.1 Z M 1096.4 116.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#e4761c" d="M 1090.6 100.4 C 1084.5 100.3 1078.4 100.7 1072.4 101.5 C 1069.3 101.9 1066.5 100.3 1063.5 99.6 C 1062.4 99.3 1061.6 99.1 1061.4 100.5 C 1060.75 99.4 1060.5 98.1 1060.4 96.9 C 1064.1 98.1 1067.7 96.6 1071.4 96.5 C 1078.1 96.5 1084.9 94.6 1090.9 99.1 C 1091.4 99.4 1092.0 99.6 1092.1 100.3 C 1091.6 100.9 1091.1 100.2 1090.6 100.4 Z M 1090.6 100.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fde5a0" d="M 1189.1 47.8 C 1191.3 52.0 1190.5 54.0 1186.1 55.5 C 1185.4 55.8 1184.8 55.5 1184.5 55.1 C 1181.5 51.2 1178.9 47.1 1177.9 42.2 C 1181.6 42.2 1185.1 40.1 1188.8 40.4 C 1192.0 40.6 1195.1 41.3 1198.3 41.0 C 1198.3 41.2 1198.3 41.4 1198.3 41.5 C 1195.9 43.1 1193.1 42.2 1190.5 42.8 C 1187.4 43.4 1187.3 43.2 1188.7 46.2 C 1188.9 46.7 1189.2 47.2 1189.1 47.8 Z M 1189.1 47.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#e9bb7f" d="M 1070.2 38.6 C 1071.9 39.1 1073 37.7 1074.5 37.4 C 1079.3 36.5 1084.1 36.8 1088.8 36.9 C 1090.3 38.1 1092.3 38.1 1093.9 39.0 C 1094.9 39.6 1097.1 40.1 1095.2 42.1 C 1090.1 42.75 1085.0 42.5 1079.9 42.2 C 1078.0 41.7 1076.1 42.4 1074.2 42.6 C 1072.2 43.0 1070.0 43.5 1068.4 41.5 C 1069.0 40.5 1069.2 39.3 1070.2 38.6 Z M 1070.2 38.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fd8135" d="M 1189.1 47.8 C 1188.0 46.3 1185.9 44.5 1186.4 43.0 C 1186.9 41.2 1189.6 42.5 1191.2 42.0 C 1193.5 41.2 1195.9 41.8 1198.3 41.5 C 1200.2 43.1 1200.6 45.4 1201.8 47.4 C 1201.2 49.3 1199.6 48.6 1198.6 48.4 C 1195.4 47.8 1192.2 48.1 1189.1 47.8 Z M 1189.1 47.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d28446" d="M 1095.3 114.9 C 1091.3 115.8 1087.2 116.2 1083.1 116.0 C 1078.7 115.8 1074.3 114.6 1069.9 115.3 C 1068.9 115.5 1068.1 114.6 1067.2 114.4 C 1066.8 113.6 1066.4 112.9 1066.0 112.1 C 1067.0 112.0 1068.1 112.1 1069.1 112.3 C 1072.9 113.2 1076.7 113.6 1080.5 112.7 C 1085.0 111.6 1089.5 112.1 1094.1 111.9 C 1094.1 111.9 1094.1 112.1 1094.1 112.1 C 1095.2 112.7 1096.0 113.5 1095.3 114.9 Z M 1095.3 114.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#eba159" d="M 1168.6 121.9 C 1172.5 121.1 1176.4 121.3 1180.4 121.9 C 1184.0 122.4 1187.8 121.9 1191.5 121.9 C 1192.5 121.9 1194.0 121.3 1194.3 123.1 C 1193.1 124.4 1192.4 126.2 1190.9 127.3 C 1190.2 126.4 1189.1 126.5 1188.2 126.6 C 1184.1 127.1 1180.5 124.2 1176.4 124.8 C 1176.1 124.8 1175.7 124.6 1175.6 124.5 C 1174.5 120.2 1171.0 122.6 1168.6 121.9 Z M 1168.6 121.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#df3805" d="M 1059.0 91.7 C 1060.0 89.0 1062.2 91.2 1063.7 90.5 C 1065.1 90.9 1066.5 90.8 1067.9 90.4 C 1069.3 90.1 1070.8 89.9 1071.9 91.1 C 1073.6 92.1 1075.5 91.4 1077.3 91.6 C 1078.1 91.7 1078.9 91.6 1079.6 91.7 C 1080.7 91.9 1081.4 92.8 1081.4 93.7 C 1081.4 94.7 1080.2 94.5 1079.5 94.5 C 1077.0 94.6 1074.4 94.7 1071.9 94.5 C 1067.8 94.3 1063.8 95.0 1059.8 95.1 C 1059.5 94.0 1059.3 92.8 1059.0 91.7 Z M 1059.0 91.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d52f05" d="M 1068.4 41.5 C 1070.4 42.4 1072.5 42.2 1074.6 41.7 C 1076.2 41.4 1077.9 40.4 1079.6 41.4 C 1080.5 43.4 1082.0 44.3 1084.2 44.2 C 1084.8 44.1 1085.5 44.2 1086.2 44.5 C 1086.7 44.7 1087.3 45 1087.2 45.7 C 1087.1 46.4 1086.5 46.5 1085.9 46.5 C 1080.5 46.3 1075.1 47.0 1069.8 46.7 C 1069.3 46.7 1068.8 46.5 1068.4 46.2 C 1067.6 45.9 1066.8 46.9 1066.0 46.1 C 1066.6 44.4 1067.3 42.9 1068.4 41.5 Z M 1068.4 41.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcdf83" d="M 1207.5 67.1 C 1202.3 67.3 1197.1 68.0 1191.9 67.7 C 1191.2 66.9 1190.8 66.0 1191.5 65.0 C 1191.6 64.8 1191.7 64.6 1191.9 64.6 C 1196.9 63.9 1201.9 63.4 1207.0 63.7 C 1207.6 64.7 1207.6 65.9 1207.5 67.1 Z M 1207.5 67.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcba45" d="M 1207.0 63.7 C 1203.4 64.5 1199.8 64.9 1196.2 64.9 C 1194.6 64.9 1192.9 64.4 1191.4 65.5 C 1191.3 65.4 1191.2 65.4 1191.1 65.3 C 1190.5 64.3 1189.7 63.4 1189.4 62.3 C 1189.5 62.1 1189.6 62.0 1189.6 61.9 C 1194.1 61.7 1198.7 62.4 1203.2 61.4 C 1204.4 61.1 1205.6 61.4 1206.5 62.5 C 1206.7 62.9 1206.8 63.3 1207.0 63.7 Z M 1207.0 63.7 " fill-opacity="1" fill-rule="nonzero"/><g clip-path="url(#f3fc72ecf8)"><path fill="#e14514" d="M 1058.0 78.3 C 1058.5 78.6 1058.9 78.9 1059.4 79.3 C 1062.3 82.0 1062.1 83.3 1058.6 85.2 C 1057.5 82.9 1057.8 80.6 1058.0 78.3 Z M 1058.0 78.3 " fill-opacity="1" fill-rule="nonzero"/></g><path fill="#fbe286" d="M 1207.5 91.2 C 1197.4 90.6 1187.3 91.7 1177.3 91.6 C 1171.1 91.6 1164.9 91.9 1158.9 89.6 C 1155.9 88.5 1152.3 89.1 1149.1 89.4 C 1143.0 90.1 1136.9 89.7 1130.8 89.9 C 1127.9 88.6 1126.2 85.8 1123.1 84.8 C 1118.6 83.2 1114.3 81.6 1109.5 81.9 C 1108.7 82.0 1107.8 81.9 1107 81.4 C 1106.5 79.9 1107.8 79.7 1108.6 79.2 C 1109.7 78.6 1111.0 78.7 1112.1 78.2 C 1117.8 77.25 1123.5 76.2 1129.4 76.5 C 1135.6 76.9 1141.8 77.7 1147.2 81.4 C 1149.6 83.1 1152.8 82.9 1155.6 83.4 C 1158.8 84.0 1162.1 84.3 1165.3 84.8 C 1166.7 85.1 1167.8 85.2 1169.2 84.5 C 1171.3 83.4 1172.9 85.6 1174.7 86.1 C 1179.8 87.8 1185.0 88.4 1190.2 88.7 C 1194.6 88.9 1199.0 88.6 1203.3 88.8 C 1205 88.8 1207.2 88.5 1207.5 91.2 Z M 1207.5 91.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f8dba4" d="M 1112.1 78.2 C 1110.5 79.4 1108.3 79.6 1106.9 81.1 C 1106.6 81.3 1106.4 81.3 1106.2 81.2 C 1105.8 80.9 1105.7 80.1 1105.2 80.4 C 1104.8 80.8 1105.4 81.5 1105.3 82.1 C 1105.0 82.7 1104.5 83.2 1103.9 83.4 C 1100.8 84.1 1098.4 86.5 1095.2 87.0 C 1094.2 87.6 1093.6 87.0 1093.0 86.25 C 1087.7 79.1 1082.2 72.2 1080.6 63.0 C 1082.5 62.2 1084.5 62.7 1086.5 62.4 C 1091.75 62.3 1097.0 62.2 1102.2 63.1 C 1102.4 63.1 1102.6 63.1 1102.8 63.1 C 1103.3 62.7 1103.8 62.8 1104.1 63.4 C 1104.0 63.9 1103.4 64.0 1103.4 64.2 C 1103.3 64.8 1103.9 64.5 1104.1 64.5 C 1105.4 64.8 1105.8 63.3 1106.9 63.2 C 1108.3 63.4 1110.1 62.2 1111.0 64.2 C 1109.75 64.5 1107.9 63.5 1107.3 64.8 C 1106.8 66.0 1107.6 67.8 1108.7 68.6 C 1111.5 70.7 1110.2 72.8 1109.1 74.8 C 1107.3 78.3 1107.2 78.2 1111.3 78.2 C 1111.6 78.2 1111.8 78.2 1112.1 78.2 Z M 1112.1 78.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcba45" d="M 1104.1 63.6 C 1103.7 63.4 1103.2 63.3 1102.8 63.1 C 1105.8 61.7 1109.1 62.4 1112.3 62.2 C 1117.7 61.9 1123.1 63.1 1128.4 64.25 C 1129.9 64.3 1131.4 64.1 1132.6 64.8 C 1136.9 67.1 1141.2 66.1 1145.4 64.7 C 1154.5 65.1 1163.5 64.4 1172.6 64.5 C 1177.5 64.5 1182.4 64.5 1187.4 64.5 C 1188.7 64.5 1190.1 64.3 1191.2 65.3 C 1191.2 65.3 1191.4 65.5 1191.4 65.5 C 1191.7 66.2 1192.1 66.9 1191.9 67.7 C 1190.1 67.1 1188.25 67.8 1186.4 67.8 C 1176.2 67.6 1166.0 68.0 1155.7 67.5 C 1151.7 67.3 1147.6 68.1 1143.7 69.0 C 1140.5 69.8 1137.6 69.1 1134.6 68.5 C 1127.5 67.1 1120.4 65.7 1113.3 64.3 C 1112.6 64.1 1111.8 64.2 1111.0 64.2 C 1109.5 63.25 1107.9 63.8 1106.3 63.7 C 1105.5 64.2 1104.8 64.4 1104.1 63.6 Z M 1104.1 63.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa9345" d="M 1149.4 76.4 C 1150.8 76.4 1152.4 76.6 1152.6 78.2 C 1152.7 79.7 1151.2 80.0 1149.8 80.0 C 1148.6 79.9 1147.1 80.2 1147.1 78.3 C 1147 76.7 1148.1 76.4 1149.4 76.4 Z M 1149.4 76.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#d10709" d="M 1107.4 111.5 C 1103.1 110.3 1099.5 108.5 1098.7 103.5 C 1097.8 98.2 1099.3 95.8 1104.6 94.0 C 1106.3 93.2 1107.8 93.9 1109.1 95.0 C 1112.7 98.0 1114.5 101.9 1114.0 106.7 C 1113.6 110.0 1110.9 111.9 1107.4 111.5 Z M 1107.4 111.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa871b" d="M 1150.0 95.1 C 1149.4 96.9 1148.2 97.4 1146.3 97.5 C 1143.0 97.7 1139.7 98.2 1136.3 98.0 C 1135.4 98.0 1134.7 98.3 1134.2 99.2 C 1131.5 99.5 1128.6 98.5 1126.0 100.0 C 1125.2 100.4 1125.1 99.7 1125.0 99.1 C 1123.1 91.1 1117.5 87.0 1109.4 87.4 C 1106.0 87.6 1103.0 88.6 1100.2 90.3 C 1099.6 90.6 1098.8 91.4 1098.1 90.6 C 1097.4 89.6 1098.5 89.2 1099.0 88.75 C 1100.8 87.2 1102.7 85.9 1105.1 85.6 C 1111.7 84.5 1118.0 84.9 1122.9 90.5 C 1126.2 94.2 1130.6 95.0 1135.2 95.1 C 1140.1 95.2 1145.0 95.1 1150.0 95.1 Z M 1150.0 95.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#e42706" d="M 1107.4 111.5 C 1111.4 111.1 1113.1 109.0 1113.3 105.1 C 1113.6 100.3 1108.6 93.4 1104.6 94.0 C 1106.5 92.7 1108.6 93.2 1110.4 94.1 C 1117.3 97.5 1120.2 104.9 1114.5 111.1 C 1112.2 113.7 1109.8 112.1 1107.4 111.5 Z M 1107.4 111.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#faa943" d="M 1106.3 81.2 C 1106.5 81.2 1106.7 81.2 1106.9 81.1 C 1113.4 80.4 1119.4 82.3 1125.3 84.8 C 1127.7 85.9 1129.1 88.0 1130.8 89.9 C 1129.8 90.2 1128.6 90.2 1127.8 91.0 C 1126.4 91.1 1125.9 89.9 1125.1 89.1 C 1119.4 83.1 1112.5 82.0 1104.6 83.9 C 1101.2 84.7 1098.4 86.7 1095.3 88.2 C 1095.2 87.8 1095.2 87.4 1095.2 87.0 C 1098.4 84.9 1102.1 84.0 1105.2 81.8 C 1105.4 81.3 1105.8 81.2 1106.3 81.2 Z M 1106.3 81.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f6b75d" d="M 1095.3 114.9 C 1094.9 114.0 1094.5 113.0 1094.1 112.1 C 1097.3 112.0 1100.2 113.1 1103.1 114.0 C 1110.4 116.2 1116.7 114.5 1122.6 110.25 C 1123.0 110.2 1123.3 110.2 1123.7 110.2 C 1121.7 115.2 1117.4 116.3 1112.7 116.7 C 1108.3 117.0 1103.9 116.3 1099.5 115.7 C 1098.4 115.5 1097.4 115.6 1096.4 116.1 C 1096.0 115.7 1095.7 115.3 1095.3 114.9 Z M 1095.3 114.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#dc9150" d="M 1071.9 91.1 C 1069.2 90.7 1066.4 91.5 1063.7 90.5 C 1067.9 89.6 1072.0 88.0 1076.4 88.7 C 1078.0 88.9 1079.0 89.2 1079.0 91.0 C 1076.6 91.0 1074.3 91.1 1071.9 91.1 Z M 1071.9 91.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f4b770" d="M 1092.7 103.7 C 1093.7 103.8 1094.7 103.9 1095.7 104.2 C 1096.2 104.4 1096.6 105.1 1096.3 105.6 C 1095.9 106.4 1095.4 105.9 1094.9 105.6 C 1094.2 105.0 1093.5 104.3 1092.7 103.7 Z M 1092.7 103.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fbe2a8" d="M 1095.8 41.5 C 1095.0 40.0 1093.7 39.5 1092.1 39.1 C 1090.8 38.8 1089.0 39.0 1088.8 36.9 C 1090.6 36.4 1092.5 36.3 1094.1 35.1 C 1100.2 33.2 1106.4 33.0 1112.7 33.6 C 1114.2 33.8 1114.6 31.6 1116.5 32.1 C 1119.1 32.7 1121.9 32.6 1124.6 33.0 C 1127.2 33.5 1129.7 33.6 1132.2 32.5 C 1133.4 31.9 1134.7 31.2 1136.1 31.9 C 1136.3 32.0 1136.6 32.1 1136.7 32 C 1140.0 28.6 1145.3 31.2 1148.8 28.0 C 1149.9 27.0 1151.9 27.2 1153.4 28.2 C 1154.4 31.3 1156.9 31.0 1159.3 30.6 C 1159.6 33.2 1159.3 36.0 1162.5 37.4 C 1164.0 38.1 1163.3 39.1 1162.3 39.7 C 1161.1 40.5 1159.7 40.6 1158.4 40.2 C 1155.9 39.3 1153.7 40.0 1151.7 41.5 C 1150.6 42.7 1149.1 42.8 1147.7 42.8 C 1141.4 42.9 1135.1 43.8 1129.0 42.2 C 1120.2 40.8 1111.5 40.7 1102.7 42.0 C 1100.7 42.3 1098.7 42.5 1096.7 42.1 C 1096.3 42.0 1096.1 41.8 1095.8 41.5 Z M 1095.8 41.5 " fill-opacity="1" fill-rule="nonzero"/><path fill="#da7a3b" d="M 1100.5 120.8 C 1100.5 120.6 1100.5 120.4 1100.5 120.2 C 1105.0 120.3 1109.4 119.9 1113.8 119.6 C 1116.7 119.4 1119.6 119.5 1122.4 120.9 C 1124.0 121.7 1125.8 121.5 1127.5 121.2 C 1129.9 120.8 1131.6 121.3 1132.5 123.6 C 1128.6 121.7 1124.7 123.6 1120.8 124.0 C 1116.1 124.5 1111.5 125.3 1106.9 126.0 C 1104.7 124.3 1101.4 124.0 1100.5 120.8 Z M 1100.5 120.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#db7838" d="M 1132.5 123.6 C 1137.4 124.4 1141.8 121.9 1146.4 121.2 C 1147.5 121.0 1148.0 119.9 1148.6 119.1 C 1150.7 116.1 1153.6 116.0 1156.0 118.6 C 1156.7 119.5 1157.7 120.1 1158.6 120.8 C 1152.7 122.8 1146.6 124.4 1140.4 125.4 C 1137.6 125.8 1135.1 124.2 1132.5 123.6 Z M 1132.5 123.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa9222" d="M 1144.7 65.4 C 1139.0 68.9 1133.8 66.0 1128.4 64.25 C 1129.1 62.0 1128.2 60.6 1125.7 60.2 C 1120.7 59.6 1115.8 59.0 1110.8 58.4 C 1110.7 58.4 1110.6 58.4 1110.5 58.4 C 1109.3 58.4 1107.6 58.4 1107.3 57.3 C 1106.9 56.1 1108.5 55.2 1109.5 54.6 C 1110.5 53.9 1111.4 53.2 1112.0 52.2 C 1112.9 50.7 1112.6 49.8 1110.7 49.7 C 1108.9 49.6 1107.1 49.6 1105.3 49.6 C 1102.4 49.5 1100.8 46.0 1097.7 46.8 C 1101.9 46.8 1106.2 46.8 1110.4 46.8 C 1110.9 46.1 1111.7 45.9 1112.5 46.1 C 1117.9 47.0 1123.4 46.2 1128.8 46.7 C 1131.3 47.5 1133.8 47.0 1136.3 47.1 C 1137.4 47.2 1138.6 47.0 1139.7 47.6 C 1140.8 49.0 1139.5 49.4 1138.6 49.7 C 1136.9 50.2 1135.2 50.2 1133.4 50.1 C 1128.9 49.8 1124.3 50.0 1119.8 50.1 C 1122.5 50.2 1125.2 50.1 1127.9 50.5 C 1130.2 50.9 1132.5 51.1 1134.3 52.7 C 1135.1 53.4 1136.1 53.4 1137.1 53.2 C 1140.1 52.8 1143.3 53.1 1146.3 52.5 C 1147.0 52.3 1147.7 52.4 1148.3 52.5 C 1149.3 52.6 1150.3 52.8 1150.7 53.9 C 1151.1 54.9 1150.3 55.4 1149.8 56.1 C 1148.1 58.3 1145.6 58.9 1143.1 59.1 C 1141.1 59.2 1140.1 60.0 1139.7 61.9 C 1138.4 63.1 1136.6 62.6 1134.9 63.4 C 1137.4 63.6 1139.8 63.3 1142.1 63.9 C 1143.1 64.2 1144.3 64.2 1144.7 65.4 Z M 1144.7 65.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f3480d" d="M 1129.0 47.4 C 1122.8 47.3 1116.6 47.6 1110.4 46.8 C 1109.9 46.2 1109.2 46.2 1108.5 46.2 C 1099.3 45.9 1090.0 46.5 1080.8 46.8 C 1080.3 46.8 1079.9 47.2 1079.5 47.4 C 1076.6 46.7 1073.8 47.8 1071 47.4 C 1070.0 47.2 1068.8 47.8 1068.4 46.2 C 1074.5 46.2 1080.6 46.2 1086.7 46.2 C 1086.7 46.0 1086.7 45.7 1086.7 45.4 C 1085.6 44.75 1084.2 45.0 1083.0 45.1 C 1080.2 45.3 1079.0 44.25 1079.6 41.4 C 1085.0 41.5 1090.4 41.5 1095.8 41.5 C 1096.0 41.6 1096.1 41.7 1096.3 41.6 C 1097.2 42.1 1098.4 41.4 1099.2 42.4 C 1101.1 44.1 1103.5 43.9 1105.7 44.1 C 1123.5 45.8 1141.3 45.2 1159.1 45.3 C 1161.6 45.3 1164.1 45.6 1166.6 46.1 C 1167.1 46.2 1167.8 46.3 1167.9 47.1 C 1167.9 47.8 1167.2 47.8 1166.6 48.0 C 1166.5 48.1 1166.3 48.1 1166.1 48.1 C 1157.4 48.0 1148.7 48.7 1140.0 47.7 C 1136.3 47.3 1132.6 48.0 1129.0 47.4 Z M 1129.0 47.4 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fcba45" d="M 1102.2 63.1 C 1097.0 63.6 1091.7 62.5 1086.5 62.4 C 1091.8 62.0 1097.1 60.9 1102.2 63.1 Z M 1102.2 63.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fa7815" d="M 1182.6 114.3 C 1175.3 112.6 1167.9 113.0 1160.6 112.9 C 1158.0 112.8 1155.5 112.0 1152.9 112.0 C 1147.5 111.9 1142.3 112.6 1137.1 113.9 C 1136.0 114.2 1134.9 114.5 1133.7 114.2 C 1135.6 111.1 1139.1 111.7 1141.9 110.9 C 1149.2 108.8 1156.7 109.7 1164.1 109.8 C 1169.2 109.9 1174.3 111.2 1179.4 110.7 C 1185.4 110.2 1191.2 111.9 1197.2 111.5 C 1197.9 111.4 1199.0 111.3 1199.0 112.3 C 1199.0 113.3 1197.9 113.2 1197.1 113.2 C 1193.0 112.8 1188.9 113.7 1184.7 113.8 C 1184.0 113.8 1183.1 113.6 1182.6 114.3 Z M 1182.6 114.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f6b75d" d="M 1133.1 114.3 C 1131.1 114.7 1129.7 113.3 1128.3 112.2 C 1127.1 111.2 1126.0 110.1 1124.3 109.6 C 1126.3 107.4 1127.5 107.2 1129.0 109.6 C 1130.2 111.4 1132.2 112.4 1133.1 114.3 Z M 1133.1 114.3 " fill-opacity="1" fill-rule="nonzero"/><path fill="#eaf4c1" d="M 1196.1 109.1 C 1195.2 109.1 1194.8 108.8 1194.8 108.0 C 1194.9 107.3 1195.4 107.0 1196.0 107.1 C 1196.7 107.1 1197.1 107.5 1197.1 108.2 C 1197.1 108.9 1196.5 109.0 1196.1 109.1 Z M 1196.1 109.1 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fbab2f" d="M 1139.5 61.9 C 1138.7 59.4 1139.3 58.3 1142.3 58.3 C 1144.9 58.4 1147.7 58.1 1149.4 55.4 C 1149.6 54.9 1150.5 54.8 1150.2 54.0 C 1150.0 53.3 1149.2 53.2 1148.5 53.2 C 1144.8 53.5 1141.1 53.7 1137.3 54.1 C 1135.7 54.2 1134.3 54.9 1133.2 52.8 C 1132.5 51.4 1130.4 51.5 1129.0 51.4 C 1126.1 51.1 1123.2 50.4 1120.2 51.2 C 1119.1 51.5 1117.8 51.4 1117.7 50.2 C 1117.7 48.9 1119.1 49.1 1120.0 49.1 C 1125.9 49.1 1131.8 49.1 1137.6 49.1 C 1138.7 49.1 1139.6 49.0 1140.1 48.0 C 1142.1 47.3 1144.1 47.7 1146.1 47.7 C 1152.5 47.6 1159.0 47.6 1165.5 47.7 C 1167.0 47.7 1168.3 47.5 1169.6 46.7 C 1171.0 46.2 1171.4 47.3 1171.9 48.3 C 1172.5 49.6 1173.6 50.3 1174.9 49.9 C 1176.6 49.3 1175.9 47.8 1175.8 46.6 C 1175.8 45.3 1174.5 44.2 1175.0 42.7 C 1175.9 42.0 1176.9 42.0 1177.9 42.2 C 1179.8 45.6 1181.3 49.3 1183.4 52.6 C 1184.2 53.7 1184.9 54.8 1186.1 55.5 C 1187.3 57.6 1188.4 59.8 1189.6 61.9 C 1189.6 61.9 1189.5 62.0 1189.5 62.0 C 1187.4 64.0 1184.8 63.5 1182.4 63.3 C 1178.8 62.9 1175.2 62.8 1171.6 62.8 C 1170.1 62.8 1168.5 62.7 1167.3 63.9 C 1166.9 64.3 1166.5 64.4 1165.9 64.2 C 1159.0 62.5 1151.9 63.9 1144.9 63.4 C 1143.0 63.3 1141.0 63.6 1139.5 61.9 Z M 1139.5 61.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fb6c1e" d="M 1170.3 46.8 C 1169.3 48.1 1167.8 47.9 1166.3 47.9 C 1157.6 47.9 1148.8 48.0 1140.1 48.0 C 1136.4 47.6 1132.6 48.6 1129.0 47.4 C 1141.8 47.4 1154.6 47.4 1167.4 47.4 C 1167.4 47.2 1167.4 47.1 1167.4 46.9 C 1164.7 46.7 1161.9 46.3 1159.2 46.2 C 1146.0 46.2 1132.8 46.75 1119.7 46.0 C 1113.2 45.6 1106.6 45.5 1100.2 44.4 C 1098.9 44.2 1097.8 43.8 1098.7 42.1 C 1108.8 40.8 1118.9 41.2 1129.0 41.4 C 1136.6 42.9 1144.1 42.3 1151.7 41.5 C 1154.0 41.6 1156.2 42.7 1158.5 41.6 C 1160.2 42.0 1161.9 41.9 1163.5 41.7 C 1165.0 41.4 1166.3 41.6 1167.4 42.7 C 1167.6 42.9 1167.9 43.1 1168.1 43.25 C 1169.1 44.3 1170.6 45.0 1170.3 46.8 Z M 1170.3 46.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fddb81" d="M 1170.3 46.8 C 1169.6 45.6 1168.8 44.4 1168.1 43.3 C 1170.3 42.5 1172.7 42.75 1175.0 42.7 C 1175.7 44.4 1177.0 45.9 1176.8 47.8 C 1176.6 49.0 1177.5 50.6 1175.5 50.9 C 1173.8 51.0 1172.0 51.0 1171.1 48.9 C 1170.8 48.25 1171.1 47.3 1170.3 46.8 Z M 1170.3 46.8 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fbe2a8" d="M 1167.4 42.7 C 1164.7 42.2 1162.0 41.8 1159.3 42.3 C 1158.8 42.4 1158.7 42.0 1158.5 41.7 C 1161.0 41.5 1163.5 41.8 1165.6 39.9 C 1166 39.5 1166.6 39.4 1167.2 39.8 C 1168.4 40.7 1167.5 41.8 1167.4 42.7 Z M 1167.4 42.7 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fc7918" d="M 1139.5 61.9 C 1147.0 63.2 1154.5 62.2 1162.0 62.6 C 1163.4 62.6 1165.0 61.9 1166.0 63.5 C 1166.2 63.9 1166.8 63.9 1166.8 63.5 C 1167.1 61.0 1169.0 62.0 1170.2 62 C 1174.2 62.0 1178.3 61.7 1182.3 62.4 C 1184.7 62.9 1187.1 62.5 1189.5 62.0 C 1190.1 63.1 1191.7 63.7 1191.2 65.3 C 1183.0 65.4 1174.8 65.4 1166.6 65.4 C 1159.3 65.4 1152.0 66.25 1144.7 65.4 C 1142.1 64.4 1139.4 64.2 1136.6 64.3 C 1135.3 64.3 1133.9 64.5 1132.6 63.0 C 1134.9 62.25 1137.2 61.9 1139.5 61.9 Z M 1139.5 61.9 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fceeab" d="M 1104.1 63.6 C 1104.8 63.6 1105.6 63.7 1106.3 63.7 C 1105.2 66.7 1103.6 65.3 1101.9 64.4 C 1102.6 63.3 1103.5 63.9 1104.1 63.6 Z M 1104.1 63.6 " fill-opacity="1" fill-rule="nonzero"/><path fill="#fceeab" d="M 1106.3 81.2 C 1105.9 81.4 1105.6 81.6 1105.2 81.8 C 1104.2 81.3 1103.6 80.6 1104.3 79.5 C 1104.6 79.0 1105.1 78.8 1105.6 79.0 C 1106.7 79.4 1106.1 80.4 1106.3 81.2 Z M 1106.3 81.2 " fill-opacity="1" fill-rule="nonzero"/><path fill="#f3c275" d="M 1129.0 41.4 C 1118.9 42.6 1108.8 42.0 1098.7 42.1 C 1097.9 42.0 1097.0 42.3 1096.3 41.6 C 1104.6 40.8 1113.0 39.9 1121.4 40.4 C 1123.9 40.5 1126.5 40.7 1129.0 41.4 Z M 1129.0 41.4 " fill-opacity="1" fill-rule="nonzero"/></svg><p>JupiterOX<br>IT deployment toolkit<br>Apps / Drivers / Printers<br>Backup / Diagnostics</p></div>
<div class="r"><div class="f"><span>Restricted tool | أداة مقيّدة</span><h1>Launch password<br>كلمة مرور التشغيل</h1>
<label for="pw">Password</label><input id="pw" type="password" autofocus autocomplete="off">
<button id="go" onclick="login()">Unlock | دخول</button><div id="m"></div></div></div>
<script>
const pw=document.getElementById('pw'),m=document.getElementById('m'),b=document.getElementById('go');
pw.addEventListener('keydown',e=>{if(e.key==='Enter')login();});
async function login(){
  if(!pw.value)return;b.disabled=true;m.textContent='';
  try{const r=await fetch('/api/login',{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({password:pw.value})});const d=await r.json();
    if(d.ok){location.reload();return;}
    m.textContent=d.wait?('Too many attempts. Wait '+d.wait+'s | حاول بعد '+d.wait+' ثانية'):'Wrong password | كلمة المرور خاطئة';
  }catch(e){m.textContent='Error: '+e.message;}
  pw.value='';pw.focus();b.disabled=false;
}
</script></body></html>
'@

# =========================================================
# SYSTEM INFO / DRIVERS
# =========================================================
function Get-SysInfo {
    $os  = Get-CimInstance Win32_OperatingSystem
    $cs  = Get-CimInstance Win32_ComputerSystem
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $cv  = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = [int]$os.BuildNumber
    $dispVer = $cv.DisplayVersion; if (-not $dispVer) { $dispVer = $cv.ReleaseId }
    $osKey = 'win7'
    if ($os.ProductType -ne 1) { $osKey = 'server' }
    elseif ($build -ge 22000)  { $osKey = 'win11' }
    elseif ($build -ge 10240)  { $osKey = 'win10' }
    elseif ($build -ge 9200)   { $osKey = 'win8' }
    $arm  = ($cpu.Architecture -eq 12)
    $maker = ("" + $cs.Manufacturer).Trim(); $model = ("" + $cs.Model).Trim()
    $vm = ($model -match 'Virtual|VMware|VirtualBox|KVM|QEMU|HVM')

    $gpus = @(Get-CimInstance Win32_VideoController | ForEach-Object {
        $dt = $null; if ($_.DriverDate) { if ($_.DriverDate -is [datetime]) { $dt = $_.DriverDate.ToString('yyyy-MM-dd') } else { try { $dt = ([Management.ManagementDateTimeConverter]::ToDateTime([string]$_.DriverDate)).ToString('yyyy-MM-dd') } catch {} } }
        @{ name = $_.Name; version = $_.DriverVersion; date = $dt } })

    $problems = @(Get-CimInstance Win32_PnPEntity -Filter "ConfigManagerErrorCode <> 0" | Select-Object -First 40 | ForEach-Object {
        @{ name = $_.Name; id = $_.DeviceID; code = [int]$_.ConfigManagerErrorCode } })

    $vendor = @()
    if ($maker -match 'Dell')       { $vendor += @{ n='Dell Command | Update'; w='Dell.CommandUpdate'; u='https://www.dell.com/support/home' } }
    if ($maker -match 'HP|Hewlett') { $vendor += @{ n='HP Support / Drivers'; w=''; u='https://support.hp.com/drivers' } }
    if ($maker -match 'LENOVO')     { $vendor += @{ n='Lenovo System Update'; w='Lenovo.SystemUpdate'; u='https://support.lenovo.com/' } }
    if ($maker -match 'ASUS')       { $vendor += @{ n='ASUS Download Center'; w=''; u='https://www.asus.com/support/download-center/' } }
    if ($maker -match 'Acer')       { $vendor += @{ n='Acer Drivers'; w=''; u='https://www.acer.com/support' } }
    if ($maker -match 'Micro-Star|MSI') { $vendor += @{ n='MSI Drivers'; w=''; u='https://www.msi.com/support' } }
    if ($maker -match 'Gigabyte')   { $vendor += @{ n='Gigabyte Drivers'; w=''; u='https://www.gigabyte.com/Support' } }
    if ($maker -match 'Microsoft' -and -not $vm) { $vendor += @{ n='Surface Drivers'; w=''; u='https://support.microsoft.com/surface/download-drivers-and-firmware-for-surface' } }
    $gnames = ($gpus | ForEach-Object { $_.name }) -join ' '
    if ($gnames -match 'NVIDIA') { $vendor += @{ n='NVIDIA GeForce Experience'; w=''; u='https://www.nvidia.com/Download/index.aspx' } }
    if ($gnames -match 'AMD|Radeon') { $vendor += @{ n='AMD Drivers'; w=''; u='https://www.amd.com/en/support' } }
    if (($gnames + $cpu.Name) -match 'Intel') { $vendor += @{ n='Intel Driver & Support Assistant'; w='Intel.IntelDriverAndSupportAssistant'; u='https://www.intel.com/content/www/us/en/support/detect.html' } }
    $vendor += @{ n='Microsoft Update Catalog'; w=''; u='https://www.catalog.update.microsoft.com/' }

    return @{ ok=$true; osName=$os.Caption; osVersion=$dispVer; build=$(if ($cv.UBR) { "$($os.BuildNumber).$($cv.UBR)" } else { "$($os.BuildNumber)" }); arch=$os.OSArchitecture; osKey=$osKey; arm=$arm; vm=$vm
        maker=$maker; model=$model; cpu=("" + $cpu.Name).Trim(); ram=[math]::Round($cs.TotalPhysicalMemory/1GB,1)
        gpus=$gpus; problems=$problems; vendor=$vendor }
}

function Start-ToolWindow {
    param([string]$ScriptText, [string]$Tag)
    $f = Join-Path $outDir ("$Tag-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.ps1')
    [IO.File]::WriteAllText($f, $ScriptText, (New-Object Text.UTF8Encoding($true)))
    Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-NoExit','-File',('"{0}"' -f $f))
}

$script_wu = @'
$Host.UI.RawUI.WindowTitle = 'JupiterOX - Windows Update Drivers'
Write-Host 'Searching Windows Update for drivers...' -ForegroundColor Cyan
try {
  $session  = New-Object -ComObject Microsoft.Update.Session
  $searcher = $session.CreateUpdateSearcher()
  $res = $searcher.Search("IsInstalled=0 and Type='Driver' and IsHidden=0")
} catch { Write-Host "Search failed: $($_.Exception.Message)" -ForegroundColor Red; return }
if ($res.Updates.Count -eq 0) { Write-Host 'No pending drivers. Everything is up to date.' -ForegroundColor Green; return }
$i = 0; foreach ($u in $res.Updates) { $i++; Write-Host ("[{0}] {1}" -f $i, $u.Title) }
$ans = Read-Host "Install all $($res.Updates.Count) drivers? (Y/N)"
if ($ans -notmatch '^[Yy]') { return }
$coll = New-Object -ComObject Microsoft.Update.UpdateColl
foreach ($u in $res.Updates) { if (-not $u.EulaAccepted) { $u.AcceptEula() }; [void]$coll.Add($u) }
Write-Host 'Downloading...' -ForegroundColor Cyan
$dl = $session.CreateUpdateDownloader(); $dl.Updates = $coll; [void]$dl.Download()
Write-Host 'Installing...' -ForegroundColor Cyan
$inst = $session.CreateUpdateInstaller(); $inst.Updates = $coll; $r = $inst.Install()
Write-Host ("Result code: {0}  (2 = Succeeded)" -f $r.ResultCode) -ForegroundColor Green
if ($r.RebootRequired) { Write-Host 'A restart is required to finish.' -ForegroundColor Yellow }
'@

$script_backup = @'
$Host.UI.RawUI.WindowTitle = 'JupiterOX - Driver Backup'
$dest = '__DEST__'
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Write-Host "Exporting drivers to $dest ..." -ForegroundColor Cyan
if ([Environment]::OSVersion.Version.Build -ge 9200) { dism /online /export-driver /destination:"$dest" }
else { Write-Host 'Windows 7: copying the DriverStore...' -ForegroundColor Yellow; robocopy "$env:SystemRoot\System32\DriverStore\FileRepository" "$dest" /E /R:0 /W:0 | Out-Null }
Write-Host 'Done.' -ForegroundColor Green
Start-Process explorer.exe -ArgumentList ('"{0}"' -f $dest)
'@

$script_restore = @'
$Host.UI.RawUI.WindowTitle = 'JupiterOX - Driver Restore'
$p = Read-Host 'Path to the drivers folder (e.g. D:\Drivers)'
if (-not (Test-Path -LiteralPath $p)) { Write-Host 'Folder not found.' -ForegroundColor Red; return }
if ([Environment]::OSVersion.Version.Build -ge 10240) { pnputil /add-driver "$p\*.inf" /subdirs /install }
else { Get-ChildItem -LiteralPath $p -Filter *.inf -Recurse | ForEach-Object { pnputil -i -a $_.FullName } }
Write-Host 'Done.' -ForegroundColor Green
'@

$script_winget = @'
$Host.UI.RawUI.WindowTitle = 'JupiterOX - Vendor Tool'
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { Write-Host 'winget not found. Install App Installer from the Microsoft Store.' -ForegroundColor Red; return }
winget install --id '__ID__' -e --accept-package-agreements --accept-source-agreements
'@

# =========================================================
# PRINTERS
# =========================================================
function Get-InstalledPrinters {
    $ports = @{}
    Get-CimInstance Win32_TCPIPPrinterPort | ForEach-Object { if ($_.Name) { $ports[$_.Name] = $_.HostAddress } }
    return @(Get-CimInstance Win32_Printer | ForEach-Object {
        $h = $null; if ($_.PortName) { $h = $ports[$_.PortName] }
        @{ name=$_.Name; driver=$_.DriverName; port=$_.PortName; host=$h; isDefault=[bool]$_.Default
           network=([bool]$_.Network -or [bool]$h); offline=[bool]$_.WorkOffline } })
}
function Get-PrinterDriverNames {
    return @(Get-CimInstance Win32_PrinterDriver | ForEach-Object { ($_.Name -split ',')[0] } | Where-Object { $_ } | Sort-Object -Unique)
}
function ConvertTo-UInt([string]$s) { $b = [Net.IPAddress]::Parse($s).GetAddressBytes(); [Array]::Reverse($b); return [int64][BitConverter]::ToUInt32($b,0) }
function ConvertFrom-UInt([int64]$n) { $b = [BitConverter]::GetBytes([uint32]$n); [Array]::Reverse($b); return (New-Object Net.IPAddress (,$b)).ToString() }

function Get-LocalNets {
    $res = @()
    Get-CimInstance Win32_NetworkAdapterConfiguration -Filter "IPEnabled=True" | ForEach-Object {
        for ($i = 0; $i -lt $_.IPAddress.Count; $i++) {
            $ip = $_.IPAddress[$i]; $mask = $_.IPSubnet[$i]
            if ($ip -match '^\d+\.\d+\.\d+\.\d+$' -and $ip -notlike '169.254.*' -and $ip -notlike '127.*' -and $mask -match '^\d+\.\d+\.\d+\.\d+$') {
                $res += @{ ip = $ip; mask = $mask } } } }
    return $res
}

# Minimal SNMPv1 GET (community "public") to read the printer model name. Returns $null if unreachable.
function Get-SnmpString([string]$ip, [string]$oid, [int]$timeout = 700) {
    $u = $null
    try {
        $p = $oid.Split('.') | ForEach-Object { [int]$_ }
        $o = @([byte](40 * $p[0] + $p[1])); for ($i = 2; $i -lt $p.Count; $i++) { $o += [byte]$p[$i] }
        $comm = [Text.Encoding]::ASCII.GetBytes('public')
        $vb  = @(0x30, ($o.Count + 4), 0x06, $o.Count) + $o + @(0x05, 0x00)
        $vbl = @(0x30, $vb.Count) + $vb
        $pdu = @(0x02,0x04,0x12,0x34,0x56,0x78,0x02,0x01,0x00,0x02,0x01,0x00) + $vbl
        $pdu = @(0xA0, $pdu.Count) + $pdu
        $msg = @(0x02,0x01,0x00,0x04,$comm.Count) + $comm + $pdu
        $msg = [byte[]](@(0x30, $msg.Count) + $msg)
        $u = New-Object Net.Sockets.UdpClient
        $u.Client.ReceiveTimeout = $timeout
        $u.Connect($ip, 161); [void]$u.Send($msg, $msg.Length)
        $ep = New-Object Net.IPEndPoint ([Net.IPAddress]::Any, 0)
        $r = $u.Receive([ref]$ep); $u.Close()
        for ($i = 0; $i -lt $r.Length - $o.Count - 4; $i++) {
            if ($r[$i] -eq 0x06 -and $r[$i+1] -eq $o.Count) {
                $ok = $true; for ($k = 0; $k -lt $o.Count; $k++) { if ($r[$i+2+$k] -ne $o[$k]) { $ok = $false; break } }
                if (-not $ok) { continue }
                $pos = $i + 2 + $o.Count
                if ($r[$pos] -ne 0x04) { return $null }
                $len = $r[$pos+1]; $start = $pos + 2
                if ($len -ge 0x80) { $n = $len -band 0x7F; $len = 0; for ($k = 0; $k -lt $n; $k++) { $len = $len * 256 + $r[$pos+2+$k] }; $start = $pos + 2 + $n }
                return ([Text.Encoding]::UTF8.GetString($r, $start, $len)).Trim()
            }
        }
    } catch { if ($u) { try { $u.Close() } catch {} } }
    return $null
}

function Scan-Printers {
    $subs = @(); $hosts = New-Object 'System.Collections.Generic.List[string]'
    foreach ($n in @(Get-LocalNets)) {
        $ip = ConvertTo-UInt $n.ip; $mask = ConvertTo-UInt $n.mask
        $net = $ip -band $mask; $bc = $net + (4294967295 - $mask)
        $start = $net + 1; $end = $bc - 1
        if (($end - $start) -gt 1021) { $start = [math]::Max($start, $ip - 510); $end = $start + 1021 }
        $cidr = ([Convert]::ToString([int64]$mask, 2) -replace '0','').Length
        $subs += ('{0}/{1}' -f (ConvertFrom-UInt $net), $cidr)
        for ($x = $start; $x -le $end; $x++) { $s = ConvertFrom-UInt $x; if ($s -ne $n.ip -and -not $hosts.Contains($s)) { $hosts.Add($s) } }
    }
    if ($hosts.Count -eq 0) { return @{ ok = $false; message = 'No active IPv4 network adapter found.' } }

    $ports = 9100, 515, 631
    $open = @{}
    for ($b = 0; $b -lt $hosts.Count; $b += 120) {
        $batch = $hosts[$b..([math]::Min($b + 119, $hosts.Count - 1))]
        $conns = @()
        foreach ($h in $batch) { foreach ($p in $ports) {
            $c = New-Object Net.Sockets.TcpClient; $ar = $null
            try { $ar = $c.BeginConnect($h, $p, $null, $null) } catch {}
            $conns += [pscustomobject]@{ Ip = $h; Port = $p; C = $c; AR = $ar } } }
        Start-Sleep -Milliseconds 1200
        foreach ($x in $conns) {
            if ($x.AR -and $x.AR.IsCompleted -and $x.C.Connected) {
                if (-not $open.ContainsKey($x.Ip)) { $open[$x.Ip] = @() }
                $open[$x.Ip] += $x.Port }
            try { $x.C.Close() } catch {} }
    }

    $arp = @{}
    (arp -a) | ForEach-Object { if ($_ -match '^\s*(\d+\.\d+\.\d+\.\d+)\s+([0-9a-fA-F-]{17})') { $arp[$matches[1]] = $matches[2].ToUpper() } }
    $installedHosts = @(Get-InstalledPrinters | ForEach-Object { $_.host })

    $found = @()
    foreach ($ip in ($open.Keys | Sort-Object { ConvertTo-UInt $_ })) {
        $name = $null
        try { $dar = [Net.Dns]::BeginGetHostEntry($ip, $null, $null); if ($dar.AsyncWaitHandle.WaitOne(1000)) { $name = [Net.Dns]::EndGetHostEntry($dar).HostName } } catch {}
        $model = Get-SnmpString $ip '1.3.6.1.2.1.25.3.2.1.3.1'
        if (-not $model) { $model = Get-SnmpString $ip '1.3.6.1.2.1.1.1.0' }
        if ($model -and $model.Length -gt 70) { $model = $model.Substring(0, 70) }
        $found += @{ ip = $ip; host = $name; mac = $arp[$ip]; model = $model; ports = @($open[$ip] | Sort-Object); installed = ($installedHosts -contains $ip) }
    }
    return @{ ok = $true; found = $found; subnets = $subs; installed = (Get-InstalledPrinters); drivers = (Get-PrinterDriverNames) }
}

function Add-NetPrinterWmi {
    param([string]$Ip, [string]$Name, [string]$Driver, $Ports)
    if ($Ip -notmatch '^\d{1,3}(\.\d{1,3}){3}$') { return @{ ok = $false; message = 'Invalid IP.' } }
    if ([string]::IsNullOrWhiteSpace($Name) -or $Name.Length -gt 100) { return @{ ok = $false; message = 'Invalid name.' } }
    if ((Get-PrinterDriverNames) -notcontains $Driver) { return @{ ok = $false; message = 'Driver not installed.' } }
    if (@($Ports | ForEach-Object { [int]$_ }) -notcontains 9100) { return @{ ok = $false; message = 'This Windows version supports adding RAW (9100) printers only.' } }
    try {
        $pn = "IP_$Ip"
        if (-not (Get-WmiObject Win32_TCPIPPrinterPort -Filter "Name='$pn'")) {
            $pc = [wmiclass]'Win32_TCPIPPrinterPort'; $pc.Scope.Options.EnablePrivileges = $true
            $pt = $pc.CreateInstance(); $pt.Name = $pn; $pt.HostAddress = $Ip; $pt.PortNumber = 9100; $pt.Protocol = 1; $pt.SNMPEnabled = $false
            [void]$pt.Put() }
        $rc = [wmiclass]'Win32_Printer'; $rc.Scope.Options.EnablePrivileges = $true
        $pr = $rc.CreateInstance(); $pr.DriverName = $Driver; $pr.PortName = $pn; $pr.DeviceID = $Name; $pr.Name = $Name; $pr.Network = $false; $pr.Shared = $false
        [void]$pr.Put()
        return @{ ok = $true }
    } catch { return @{ ok = $false; message = $_.Exception.Message } }
}
function Add-NetPrinter {
    param([string]$Ip, [string]$Name, [string]$Driver, $Ports)
    if (-not (Get-Command Add-Printer -ErrorAction SilentlyContinue)) { return (Add-NetPrinterWmi -Ip $Ip -Name $Name -Driver $Driver -Ports $Ports) }
    if ($Ip -notmatch '^\d{1,3}(\.\d{1,3}){3}$') { return @{ ok = $false; message = 'Invalid IP.' } }
    if ([string]::IsNullOrWhiteSpace($Name) -or $Name.Length -gt 100) { return @{ ok = $false; message = 'Invalid name.' } }
    if ((Get-PrinterDriverNames) -notcontains $Driver) { return @{ ok = $false; message = 'Driver not installed.' } }
    try {
        $plist = @($Ports | ForEach-Object { [int]$_ })
        if ($plist -contains 9100) {
            $pn = "IP_$Ip"
            if (-not (Get-PrinterPort -Name $pn -ErrorAction SilentlyContinue)) { Add-PrinterPort -Name $pn -PrinterHostAddress $Ip -ErrorAction Stop }
        } elseif ($plist -contains 515) {
            $pn = "LPR_$Ip"
            if (-not (Get-PrinterPort -Name $pn -ErrorAction SilentlyContinue)) { Add-PrinterPort -Name $pn -LprHostAddress $Ip -LprQueueName 'lp' -ErrorAction Stop }
        } else { return @{ ok = $false; message = 'Only IPP (631) is open: add this printer manually with the IPP URL.' } }
        Add-Printer -Name $Name -DriverName $Driver -PortName $pn -ErrorAction Stop
        return @{ ok = $true }
    } catch { return @{ ok = $false; message = $_.Exception.Message } }
}

# =========================================================
# DATA BACKUP ENGINE  (C# parallel copier + 7-Zip, runs as a hidden background job)
# =========================================================
$script:jobs = @{}; $script:lastJob = $null

function Find-7z {
    foreach ($c in @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe")) { if (Test-Path -LiteralPath $c) { return $c } }
    $g = Get-Command 7z.exe -ErrorAction SilentlyContinue; if ($g) { return $g.Source }
    return $null
}
function Get-BackupInfo {
    $types = @{ 2 = 'Removable'; 3 = 'Fixed'; 4 = 'Network' }
    $drives = @(Get-CimInstance Win32_LogicalDisk | Where-Object { $_.DriveType -in 2,3,4 -and $_.Size } | ForEach-Object {
        @{ letter = $_.DeviceID; label = $_.VolumeName; fs = $_.FileSystem; size = [math]::Round($_.Size / 1GB, 1); free = [math]::Round($_.FreeSpace / 1GB, 1); type = $types[[int]$_.DriveType] } })
    $running = $false
    if ($script:lastJob -and $script:jobs.ContainsKey($script:lastJob)) { $running = -not $script:jobs[$script:lastJob].proc.HasExited }
    return @{ ok = $true; drives = $drives; has7z = [bool](Find-7z); cores = [int]$env:NUMBER_OF_PROCESSORS; job = $script:lastJob; running = $running }
}
function Show-Browse([string]$kind) {
    Add-Type -AssemblyName System.Windows.Forms
    $owner = New-Object Windows.Forms.Form; $owner.TopMost = $true; $owner.ShowInTaskbar = $false; $owner.StartPosition = 'CenterScreen'; $owner.Opacity = 0; $owner.Show()
    $res = $null
    if ($kind -eq 'file') { $d = New-Object Windows.Forms.OpenFileDialog; $d.CheckFileExists = $true; if ($d.ShowDialog($owner) -eq 'OK') { $res = $d.FileName } }
    else { $d = New-Object Windows.Forms.FolderBrowserDialog; $d.ShowNewFolderButton = $true; if ($d.ShowDialog($owner) -eq 'OK') { $res = $d.SelectedPath } }
    $owner.Close(); return $res
}

$engineCs = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

namespace SF
{
    public class FileItem { public string Rel; public long Size; public long Ticks; }

    public static class Engine
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct FindData
        {
            public uint Attr;
            public uint CLo, CHi, ALo, AHi, WLo, WHi;
            public uint SizeHigh, SizeLow, Res0, Res1;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string Name;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string Alt;
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr FindFirstFileExW(string name, int infoLevel, out FindData data, int searchOp, IntPtr filter, int flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool FindNextFileW(IntPtr h, out FindData data);
        [DllImport("kernel32.dll")]
        static extern bool FindClose(IntPtr h);
        delegate uint ProgressRoutine(long total, long transferred, long streamSize, long streamTransferred, uint streamNo, uint reason, IntPtr s, IntPtr d, IntPtr data);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool CopyFileExW(string src, string dst, ProgressRoutine cb, IntPtr data, ref int cancel, uint flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool CreateDirectoryW(string path, IntPtr sec);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool SetFileAttributesW(string path, uint attr);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool DeleteFileW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool RemoveDirectoryW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool MoveFileExW(string src, string dst, uint flags);
        [DllImport("kernel32.dll")]
        static extern uint SetThreadExecutionState(uint flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern Microsoft.Win32.SafeHandles.SafeFileHandle CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr tmpl);
        [DllImport("ntdll.dll")]
        public static extern int NtSuspendProcess(IntPtr h);
        [DllImport("ntdll.dll")]
        public static extern int NtResumeProcess(IntPtr h);

        static readonly IntPtr Invalid = new IntPtr(-1);

        public static volatile bool Cancel;
        public static volatile bool Paused;
        public static volatile bool Busy;
        public static volatile string Phase = "idle";
        public static int ScanCount;
        public static long BytesTotal, BytesDone, BytesCopied, CloudBytes;
        public static int FilesTotal, FilesDone, FilesSkipped, FilesFailed, CloudSkipped, VerifyDone, VerifyFailed, ErrorCount, Threads;
        public static string[] Current = new string[128];

        static List<string> errs = new List<string>();
        static List<FileItem> files = new List<FileItem>();
        static List<string> dirs = new List<string>();
        static string srcBase, dstBase;
        static int policy;   // 0 always overwrite, 1 skip identical, 2 only if newer, 3 never overwrite
        static bool moveMode, sameVol, deepCheck;
        static FileItem[] bigs, smalls;
        static int bidx, sidx, vidx;
        static SemaphoreSlim gate;
        public static int SrcDeleted, SrcKept, Renamed;

        static string LP(string p)
        {
            if (p.StartsWith("\\\\?\\")) return p;
            if (p.StartsWith("\\\\")) return "\\\\?\\UNC\\" + p.Substring(2);
            return "\\\\?\\" + p;
        }

        static void AddError(string m)
        {
            lock (errs) { ErrorCount++; if (errs.Count < 100) errs.Add(m); }
        }

        public static string GetErrors()
        {
            lock (errs) { return string.Join("\n", errs.ToArray()); }
        }

        public static string GetCurrent()
        {
            StringBuilder sb = new StringBuilder();
            for (int i = 0; i < Current.Length; i++)
            {
                string c = Current[i];
                if (c != null) { if (sb.Length > 0) sb.Append('|'); sb.Append(c); }
            }
            return sb.ToString();
        }


        // Keeps Windows awake while a job runs (called from the job's main thread)
        public static void KeepAwake(bool on)
        {
            try { SetThreadExecutionState(on ? 0x80000001u : 0x80000000u); } catch { }
        }

        // Renames a whole folder on the same volume: instant, whatever its size. Returns 0 on success.
        public static int RenameTree(string from, string to)
        {
            if (MoveFileExW(LP(from), LP(to), 0u)) return 0;
            return Marshal.GetLastWin32Error();
        }

        // Removes the (now empty) folders of the source tree, deepest first
        public static int RemoveEmptyDirs(bool removeRoot)
        {
            int n = 0;
            List<string> list = new List<string>(dirs);
            list.Sort(delegate(string a, string b) { return b.Length.CompareTo(a.Length); });
            foreach (string d in list)
            {
                if (RemoveDirectoryW(LP(srcBase + "\\" + d))) n++;
            }
            if (removeRoot && srcBase.Length > 3)
            {
                if (RemoveDirectoryW(LP(srcBase))) n++;
            }
            return n;
        }

        // Archive + cut: deletes the source files after the archive was created and tested
        public static int DeleteSources()
        {
            int n = 0;
            foreach (FileItem f in files)
            {
                string s = LP(srcBase + "\\" + f.Rel);
                bool ok = DeleteFileW(s);
                if (!ok && Marshal.GetLastWin32Error() == 5) { SetFileAttributesW(s, 0x80); ok = DeleteFileW(s); }
                if (ok) { n++; SrcDeleted++; } else { SrcKept++; AddError("Could not delete the source: " + f.Rel); }
            }
            return n;
        }

        static bool MatchAny(List<string> pats, string name)
        {
            for (int i = 0; i < pats.Count; i++) { if (Wild(pats[i], name)) return true; }
            return false;
        }

        static bool Wild(string p, string s)
        {
            int pi = 0, si = 0, star = -1, mark = 0;
            while (si < s.Length)
            {
                if (pi < p.Length && (p[pi] == '?' || char.ToLowerInvariant(p[pi]) == char.ToLowerInvariant(s[si]))) { pi++; si++; }
                else if (pi < p.Length && p[pi] == '*') { star = pi; mark = si; pi++; }
                else if (star >= 0) { pi = star + 1; mark++; si = mark; }
                else return false;
            }
            while (pi < p.Length && p[pi] == '*') pi++;
            return pi == p.Length;
        }

        static int ReadFull(Stream s, byte[] buf)
        {
            int t = 0;
            while (t < buf.Length)
            {
                int r = s.Read(buf, t, buf.Length - t);
                if (r <= 0) break;
                t += r;
            }
            return t;
        }

        // Byte-by-byte comparison of two files (long-path safe)
        static bool ContentEqual(string a, string b)
        {
            using (Microsoft.Win32.SafeHandles.SafeFileHandle ha = CreateFileW(a, 0x80000000u, 7u, IntPtr.Zero, 3u, 0x08000000u, IntPtr.Zero))
            using (Microsoft.Win32.SafeHandles.SafeFileHandle hb = CreateFileW(b, 0x80000000u, 7u, IntPtr.Zero, 3u, 0x08000000u, IntPtr.Zero))
            {
                if (ha.IsInvalid || hb.IsInvalid) return false;
                using (FileStream fa = new FileStream(ha, FileAccess.Read, 1, false))
                using (FileStream fb = new FileStream(hb, FileAccess.Read, 1, false))
                {
                    byte[] x = new byte[1048576];
                    byte[] y = new byte[1048576];
                    while (true)
                    {
                        int n = ReadFull(fa, x);
                        int m = ReadFull(fb, y);
                        if (n != m) return false;
                        if (n == 0) return true;
                        for (int i = 0; i < n; i++) { if (x[i] != y[i]) return false; }
                    }
                }
            }
        }

        static bool Exists(string lp)
        {
            FindData fd;
            IntPtr h = FindFirstFileExW(lp, 1, out fd, 0, IntPtr.Zero, 0);
            if (h == Invalid) return false;
            FindClose(h);
            return true;
        }

        public static long StoreBytes;
        public static int StoreCount, OtherCount;
        public static string SrcBase { get { return srcBase; } }

        // Writes UTF-8 list files (relative paths) for 7-Zip: files to store as-is and files to compress
        public static void WriteLists(string storeList, string otherList, string storeExts)
        {
            HashSet<string> ex = new HashSet<string>(storeExts.Split('|'), StringComparer.OrdinalIgnoreCase);
            StoreBytes = 0; StoreCount = 0; OtherCount = 0;
            UTF8Encoding enc = new UTF8Encoding(true);
            using (StreamWriter sw = new StreamWriter(storeList, false, enc))
            using (StreamWriter ow = new StreamWriter(otherList, false, enc))
            {
                foreach (FileItem f in files)
                {
                    int dot = f.Rel.LastIndexOf('.');
                    string e = dot >= 0 ? f.Rel.Substring(dot) : "";
                    if (storeExts.Length > 0 && e.Length > 0 && ex.Contains(e)) { sw.WriteLine(f.Rel); StoreBytes += f.Size; StoreCount++; }
                    else { ow.WriteLine(f.Rel); OtherCount++; }
                }
            }
        }

        // ------------------------------------------------------------ SCAN
        public static void StartScan(string root, bool isFile, bool skipCloud, string excludeCsv)
        {
            Cancel = false; Paused = false;
            ScanCount = 0; BytesTotal = 0; BytesDone = 0; BytesCopied = 0; CloudBytes = 0;
            FilesTotal = 0; FilesDone = 0; FilesSkipped = 0; FilesFailed = 0; CloudSkipped = 0; VerifyDone = 0; VerifyFailed = 0; ErrorCount = 0;
            SrcDeleted = 0; SrcKept = 0; Renamed = 0;
            files = new List<FileItem>(); dirs = new List<string>(); errs = new List<string>();
            Busy = true; Phase = "scanning";
            Thread t = new Thread(delegate()
            {
                try { ScanImpl(root, isFile, skipCloud, excludeCsv); }
                catch (Exception ex) { AddError("scan: " + ex.Message); }
                finally { FilesTotal = files.Count; Phase = "scanned"; Busy = false; }
            });
            t.IsBackground = true; t.Start();
        }

        static void ScanImpl(string root, bool isFile, bool skipCloud, string excludeCsv)
        {
            HashSet<string> ex = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
            List<string> pats = new List<string>();
            foreach (string xe in excludeCsv.Split('|'))
            {
                if (xe.Length == 0) continue;
                if (xe.IndexOf('*') >= 0 || xe.IndexOf('?') >= 0) pats.Add(xe); else ex.Add(xe);
            }
            if (isFile)
            {
                int p = root.LastIndexOf('\\');
                srcBase = p > 0 ? root.Substring(0, p) : root;
                FindData fd;
                IntPtr fh = FindFirstFileExW(LP(root), 1, out fd, 0, IntPtr.Zero, 0);
                if (fh == Invalid) { AddError("Cannot read the source file"); return; }
                FindClose(fh);
                long fsz = ((long)fd.SizeHigh << 32) | fd.SizeLow;
                FileItem fi = new FileItem(); fi.Rel = fd.Name; fi.Size = fsz; fi.Ticks = ((long)fd.WHi << 32) | fd.WLo;
                files.Add(fi); BytesTotal += fsz; ScanCount++;
                return;
            }
            srcBase = root.TrimEnd('\\');
            Stack<string> stack = new Stack<string>();
            stack.Push("");
            while (stack.Count > 0 && !Cancel)
            {
                string rel = stack.Pop();
                string dir = rel.Length == 0 ? srcBase : srcBase + "\\" + rel;
                FindData d;
                IntPtr h = FindFirstFileExW(LP(dir) + "\\*", 1, out d, 0, IntPtr.Zero, 2);
                if (h == Invalid) { AddError("Cannot read folder: " + rel); continue; }
                do
                {
                    string n = d.Name;
                    if (n == "." || n == "..") continue;
                    if (ex.Contains(n) || MatchAny(pats, n)) continue;
                    string crel = rel.Length == 0 ? n : rel + "\\" + n;
                    if ((d.Attr & 0x10u) != 0)
                    {
                        // skip junctions / symlinks (avoids loops), keep cloud folders
                        if ((d.Attr & 0x400u) != 0 && (d.Res0 == 0xA0000003u || d.Res0 == 0xA000000Cu)) continue;
                        dirs.Add(crel); stack.Push(crel);
                    }
                    else
                    {
                        long size = ((long)d.SizeHigh << 32) | d.SizeLow;
                        if (skipCloud && (d.Attr & (0x400000u | 0x40000u | 0x1000u)) != 0) { CloudSkipped++; CloudBytes += size; continue; }
                        FileItem it = new FileItem(); it.Rel = crel; it.Size = size; it.Ticks = ((long)d.WHi << 32) | d.WLo;
                        files.Add(it); BytesTotal += size; ScanCount++;
                    }
                } while (FindNextFileW(h, out d));
                FindClose(h);
            }
        }

        // ------------------------------------------------------------ COPY / MOVE
        public static void StartCopy(string dstRoot, int threads, int pol, bool move, bool sameVolume, int bigLimit, bool deep)
        {
            Busy = true; Phase = "copying"; Threads = threads; policy = pol; moveMode = move; sameVol = (move && sameVolume); deepCheck = deep;
            Thread t = new Thread(delegate()
            {
                try { CopyImpl(dstRoot, threads, bigLimit); }
                catch (Exception ex) { AddError("copy: " + ex.Message); }
                finally { Phase = "copied"; Busy = false; }
            });
            t.IsBackground = true; t.Start();
        }

        static void CopyImpl(string dstRoot, int threads, int bigLimit)
        {
            dstBase = dstRoot.TrimEnd('\\');
            try { Directory.CreateDirectory(dstRoot); }
            catch (Exception ex) { AddError("Cannot create destination: " + ex.Message); return; }
            foreach (string dd in dirs) CreateDirectoryW(LP(dstBase + "\\" + dd), IntPtr.Zero);

            List<FileItem> big = new List<FileItem>();
            List<FileItem> small = new List<FileItem>();
            foreach (FileItem f in files) { if (f.Size >= 67108864L) big.Add(f); else small.Add(f); }
            big.Sort(delegate(FileItem a, FileItem b) { return b.Size.CompareTo(a.Size); });
            bigs = big.ToArray(); smalls = small.ToArray();
            bidx = -1; sidx = -1;
            if (threads < 1) threads = 1;
            if (threads > Current.Length) threads = Current.Length;
            if (bigLimit < 1) bigLimit = 1;
            if (bigLimit > threads) bigLimit = threads;
            gate = new SemaphoreSlim(bigLimit, bigLimit);
            List<Thread> ws = new List<Thread>();
            for (int i = 0; i < threads; i++)
            {
                int id = i;
                Thread w = new Thread(delegate() { Worker(id); });
                w.IsBackground = true; w.Start(); ws.Add(w);
            }
            foreach (Thread wt in ws) wt.Join();
        }

        // Big files are limited by a gate (1 on HDD, 2 on USB, ...) so the disk heads do not thrash,
        // while the remaining threads keep working on small files at the same time.
        static void Worker(int id)
        {
            while (!Cancel)
            {
                while (Paused && !Cancel) Thread.Sleep(100);
                if (Cancel) break;
                if (Thread.VolatileRead(ref bidx) < bigs.Length - 1 && gate.Wait(0))
                {
                    int b = Interlocked.Increment(ref bidx);
                    if (b < bigs.Length)
                    {
                        try { CopyOne(bigs[b], id); } finally { gate.Release(); }
                        continue;
                    }
                    gate.Release();
                }
                int s = Interlocked.Increment(ref sidx);
                if (s < smalls.Length) { CopyOne(smalls[s], id); continue; }
                if (Thread.VolatileRead(ref bidx) >= bigs.Length - 1) break;
                gate.Wait();
                int b2 = Interlocked.Increment(ref bidx);
                if (b2 < bigs.Length)
                {
                    try { CopyOne(bigs[b2], id); } finally { gate.Release(); }
                    continue;
                }
                gate.Release();
                break;
            }
            Current[id] = null;
        }

        static bool SameFile(string d, FileItem it)
        {
            FindData fd;
            IntPtr h = FindFirstFileExW(d, 1, out fd, 0, IntPtr.Zero, 0);
            if (h == Invalid) return false;
            FindClose(h);
            long size = ((long)fd.SizeHigh << 32) | fd.SizeLow;
            long ticks = ((long)fd.WHi << 32) | fd.WLo;
            return size == it.Size && Math.Abs(ticks - it.Ticks) <= 20000000L;
        }

        static void Skipped(FileItem it)
        {
            Interlocked.Add(ref BytesDone, it.Size);
            Interlocked.Increment(ref FilesSkipped);
            Interlocked.Increment(ref FilesDone);
        }

        static void RemoveSource(string lp, FileItem it)
        {
            bool ok = DeleteFileW(lp);
            if (!ok && Marshal.GetLastWin32Error() == 5) { SetFileAttributesW(lp, 0x80); ok = DeleteFileW(lp); }
            if (ok) Interlocked.Increment(ref SrcDeleted);
            else { Interlocked.Increment(ref SrcKept); AddError("Copied, but the source could not be deleted: " + it.Rel); }
        }

        // Cut: the source is deleted only after the copy was checked (size + time, optionally the full content)
        static void FinishMove(string s, string d, FileItem it)
        {
            if (!SameFile(d, it)) { Interlocked.Increment(ref SrcKept); AddError("Source kept (copy check failed): " + it.Rel); return; }
            if (!SameFile(s, it)) { Interlocked.Increment(ref SrcKept); AddError("Source kept (it changed while copying): " + it.Rel); return; }
            if (deepCheck && !ContentEqual(s, d)) { Interlocked.Increment(ref SrcKept); Interlocked.Increment(ref VerifyFailed); AddError("Source kept (content differs): " + it.Rel); return; }
            RemoveSource(s, it);
        }

        static void CopyOne(FileItem it, int id)
        {
            string s = LP(srcBase + "\\" + it.Rel);
            string d = LP(dstBase + "\\" + it.Rel);
            if (policy != 0)
            {
                FindData fd;
                IntPtr fh = FindFirstFileExW(d, 1, out fd, 0, IntPtr.Zero, 0);
                if (fh != Invalid)
                {
                    FindClose(fh);
                    long dSize = ((long)fd.SizeHigh << 32) | fd.SizeLow;
                    long dTicks = ((long)fd.WHi << 32) | fd.WLo;
                    bool identical = (dSize == it.Size && Math.Abs(dTicks - it.Ticks) <= 20000000L);
                    bool skip = false;
                    if (policy == 1) skip = identical;
                    else if (policy == 2) skip = identical || dTicks >= it.Ticks;
                    else if (policy == 3) skip = true;
                    if (skip)
                    {
                        Skipped(it);
                        if (moveMode)
                        {
                            if (identical) RemoveSource(s, it); else Interlocked.Increment(ref SrcKept);
                        }
                        return;
                    }
                }
            }
            Current[id] = it.Rel;
            bool ok = false; int err = 0;
            if (sameVol)
            {
                // same volume: a rename is instant, no data is copied
                for (int attempt = 0; attempt < 3 && !Cancel; attempt++)
                {
                    ok = MoveFileExW(s, d, 0x1u);
                    if (ok) break;
                    err = Marshal.GetLastWin32Error();
                    if (err == 5) { SetFileAttributesW(d, 0x80); SetFileAttributesW(s, 0x80); }
                    else if (err == 32 || err == 33) Thread.Sleep(300 * (attempt + 1));
                    else break;
                }
                if (ok || err != 17)
                {
                    if (ok) { Interlocked.Add(ref BytesDone, it.Size); Interlocked.Increment(ref FilesDone); Interlocked.Increment(ref Renamed); }
                    else if (!Cancel) { Interlocked.Increment(ref FilesFailed); Interlocked.Add(ref BytesDone, it.Size); AddError(it.Rel + "  (error " + err + ")"); }
                    Current[id] = null;
                    return;
                }
                err = 0;   // not the same volume after all (mount point): fall back to copy + delete
            }
            long reported = 0;
            int cancel = 0;
            ProgressRoutine cb = delegate(long total, long tr, long ss, long st, uint sn, uint reason, IntPtr a, IntPtr b, IntPtr c)
            {
                long delta = tr - reported; reported = tr;
                if (delta != 0) { Interlocked.Add(ref BytesDone, delta); if (delta > 0) Interlocked.Add(ref BytesCopied, delta); }
                if (Cancel) return 1;
                while (Paused && !Cancel) Thread.Sleep(100);
                return 0;
            };
            uint flags = 0x8;
            if (it.Size >= 134217728L) flags |= 0x1000;
            for (int attempt = 0; attempt < 3 && !Cancel; attempt++)
            {
                reported = 0;
                ok = CopyFileExW(s, d, cb, IntPtr.Zero, ref cancel, flags);
                if (ok) break;
                err = Marshal.GetLastWin32Error();
                Interlocked.Add(ref BytesDone, -reported);
                reported = 0;
                if (Cancel || err == 1235) break;
                if (err == 5) SetFileAttributesW(d, 0x80);
                else if (err == 32 || err == 33) Thread.Sleep(300 * (attempt + 1));
                else break;
            }
            GC.KeepAlive(cb);
            if (ok)
            {
                long diff = it.Size - reported;
                if (diff != 0) Interlocked.Add(ref BytesDone, diff);
                Interlocked.Increment(ref FilesDone);
                if (moveMode) FinishMove(s, d, it);
            }
            else if (!Cancel)
            {
                Interlocked.Increment(ref FilesFailed);
                Interlocked.Add(ref BytesDone, it.Size);
                AddError(it.Rel + "  (error " + err + ")");
            }
            Current[id] = null;
        }

        // ------------------------------------------------------------ VERIFY
        public static void StartVerify(int threads, bool deep)
        {
            Busy = true; Phase = "verifying"; VerifyDone = 0; VerifyFailed = 0; vidx = -1; deepCheck = deep;
            Thread t = new Thread(delegate()
            {
                try
                {
                    List<Thread> ws = new List<Thread>();
                    if (threads < 1) threads = 1;
                    for (int i = 0; i < threads; i++)
                    {
                        Thread w = new Thread(delegate() { VerifyWorker(); });
                        w.IsBackground = true; w.Start(); ws.Add(w);
                    }
                    foreach (Thread wt in ws) wt.Join();
                }
                catch (Exception ex) { AddError("verify: " + ex.Message); }
                finally { Phase = "verified"; Busy = false; }
            });
            t.IsBackground = true; t.Start();
        }

        static void VerifyWorker()
        {
            while (!Cancel)
            {
                while (Paused && !Cancel) Thread.Sleep(100);
                int i = Interlocked.Increment(ref vidx);
                if (i >= files.Count) break;
                FileItem it = files[i];
                string dpath = LP(dstBase + "\\" + it.Rel);
                bool good = SameFile(dpath, it);
                if (good && deepCheck) good = ContentEqual(LP(srcBase + "\\" + it.Rel), dpath);
                if (!good && (policy == 2 || policy == 3) && Exists(dpath)) good = true;
                if (!good)
                {
                    Interlocked.Increment(ref VerifyFailed);
                    AddError("Verify failed: " + it.Rel);
                }
                Interlocked.Increment(ref VerifyDone);
            }
        }
    }

    // Runs 7-Zip and parses its progress output
    public class ProcRunner
    {
        [StructLayout(LayoutKind.Sequential)]
        struct IoCounters { public ulong ReadOps, WriteOps, OtherOps, ReadBytes, WriteBytes, OtherBytes; }
        [DllImport("kernel32.dll")]
        static extern bool GetProcessIoCounters(IntPtr h, out IoCounters c);

        public volatile int FilesDone;
        public long ReadBytes()
        {
            try { IoCounters c; if (P != null && GetProcessIoCounters(P.Handle, out c)) return (long)c.ReadBytes; } catch { }
            return 0;
        }
        public Process P;
        public volatile int Percent;
        public volatile string Text = "";
        public volatile bool Exited;
        public int ExitCode;
        List<string> msgs = new List<string>();

        public void Start(string exe, string args) { Start(exe, args, null); }
        public void Start(string exe, string args, string workDir)
        {
            ProcessStartInfo psi = new ProcessStartInfo(exe, args);
            if (workDir != null && workDir.Length > 0) psi.WorkingDirectory = workDir;
            psi.UseShellExecute = false; psi.CreateNoWindow = true;
            psi.RedirectStandardOutput = true; psi.RedirectStandardError = true;
            psi.StandardOutputEncoding = Encoding.UTF8; psi.StandardErrorEncoding = Encoding.UTF8;
            P = Process.Start(psi);
            Thread t = new Thread(ReadOut); t.IsBackground = true; t.Start();
            Thread e = new Thread(ReadErr); e.IsBackground = true; e.Start();
        }

        void ReadOut()
        {
            StringBuilder sb = new StringBuilder();
            int c;
            StreamReader r = P.StandardOutput;
            while ((c = r.Read()) >= 0)
            {
                if (c == 13 || c == 10) { Handle(sb.ToString()); sb.Length = 0; }
                else if (c == 8) { }
                else sb.Append((char)c);
            }
            Handle(sb.ToString());
            P.WaitForExit();
            ExitCode = P.ExitCode;
            Exited = true;
        }

        void ReadErr()
        {
            string line;
            while ((line = P.StandardError.ReadLine()) != null) { if (line.Trim().Length > 0) AddMsg(line.Trim()); }
        }

        void AddMsg(string m) { lock (msgs) { if (msgs.Count < 50) msgs.Add(m); } }
        public string Msgs() { lock (msgs) { return string.Join("\n", msgs.ToArray()); } }

        void Handle(string line)
        {
            line = line.Trim();
            if (line.Length == 0) return;
            int i = 0;
            while (i < line.Length && char.IsDigit(line[i])) i++;
            if (i > 0 && i < line.Length && line[i] == '%')
            {
                int p;
                if (int.TryParse(line.Substring(0, i), out p) && p >= 0 && p <= 100) Percent = p;
                string rest = line.Substring(i + 1).Trim();
                int j = 0;
                while (j < rest.Length && char.IsDigit(rest[j])) j++;
                int fc;
                if (j > 0 && int.TryParse(rest.Substring(0, j), out fc)) FilesDone = fc;
                rest = rest.Substring(j).Trim();
                if (rest.Length > 1 && (rest[0] == '+' || rest[0] == 'U' || rest[0] == '=' || rest[0] == '-') && rest[1] == ' ') rest = rest.Substring(2);
                Text = rest;
                return;
            }
            if (line.StartsWith("ERROR") || line.StartsWith("WARNING") || line.IndexOf("Cannot", StringComparison.OrdinalIgnoreCase) >= 0 || line.IndexOf("Can't", StringComparison.OrdinalIgnoreCase) >= 0) AddMsg(line);
        }

        public void Suspend() { try { if (P != null && !P.HasExited) Engine.NtSuspendProcess(P.Handle); } catch { } }
        public void Resume() { try { if (P != null && !P.HasExited) Engine.NtResumeProcess(P.Handle); } catch { } }
        public void Kill() { try { if (P != null && !P.HasExited) { Engine.NtResumeProcess(P.Handle); P.Kill(); } } catch { } }
    }
}
'@

$script_job = @'
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$statusFile = '__STATUS__'; $cancelFlag = '__CANCEL__'; $pauseFlag = '__PAUSE__'
$src = '__SRC__'; $dst = '__DST__'; $mode = '__MODE__'; $kind = '__KIND__'; $profile = '__PROFILE__'
$enc = ('__ENC__' -eq '1'); $useVss = ('__VSS__' -eq '1'); $verify = ('__VERIFY__' -eq '1'); $incr = ('__INCR__' -eq '1'); $skipCloud = ('__CLOUD__' -eq '1'); $smart = ('__SMART__' -eq '1')
$move = ('__MOVE__' -eq '1'); $deep = ('__DEEP__' -eq '1'); $policy = [int]'__POL__'; $low = ('__LOW__' -eq '1'); $userExcl = '__EXCL__'; $logFile = '__LOG__'
$pw = $env:SF_PW; $env:SF_PW = $null
$sw = [Diagnostics.Stopwatch]::StartNew()
$stamp = Get-Date -Format 'yyyyMMdd-HHmm'
$cancelled = $false; $paused = $false; $prevState = $null; $runner = $null; $vssId = $null; $link = $null; $workSrc = $src; $archive = $null
$isFile = ($kind -eq 'file')
$samples = New-Object System.Collections.Generic.Queue[object]
$st = @{ state='starting'; phase='Preparing'; percent=0; bytesDone=0; bytesTotal=0; filesDone=0; filesTotal=0; filesSkipped=0; filesFailed=0
         speed=0; avgSpeed=0; elapsed=0; eta=-1; current=@(); errors=0; errorSamples=@(); cloudSkipped=0; cloudBytes=0; threads=0
         dest=$dst; outputSize=0; message=''; mode=$mode; verifyFailed=0
         move=$move; srcDeleted=0; srcKept=0; renamed=0; instant=$false; policy=$policy }

function Save {
    try {
        $st.elapsed = [int]$sw.Elapsed.TotalSeconds
        $json = ConvertTo-Json -InputObject $st -Compress -Depth 4
        $tmp = $statusFile + '.tmp'
        [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $tmp -Destination $statusFile -Force
    } catch {}
}
function Update-Speed([double]$bytes) {
    $now = $sw.Elapsed.TotalSeconds
    $samples.Enqueue(@($now, $bytes))
    while ($samples.Count -gt 1 -and ($now - $samples.Peek()[0]) -gt 6) { [void]$samples.Dequeue() }
    $f = $samples.Peek(); $dt = $now - $f[0]
    if ($dt -gt 0.4) { $st.speed = [math]::Max(0, ($bytes - $f[1]) / $dt) }
    $rem = [double]$st.bytesTotal - [double]$st.bytesDone
    if ($st.speed -gt 1024 -and $rem -ge 0) { $st.eta = [int]($rem / $st.speed) } else { $st.eta = -1 }
}
function Check-Flags {
    if (-not $script:cancelled -and (Test-Path -LiteralPath $cancelFlag)) {
        $script:cancelled = $true; [SF.Engine]::Cancel = $true
        if ($script:runner) { $script:runner.Kill() }
    }
    $p = Test-Path -LiteralPath $pauseFlag
    if ($p -ne $script:paused -and -not $script:cancelled) {
        $script:paused = $p; [SF.Engine]::Paused = $p
        if ($script:runner) { if ($p) { $script:runner.Suspend() } else { $script:runner.Resume() } }
    }
    if ($script:paused -and -not $script:cancelled) { if ($st.state -ne 'paused') { $script:prevState = $st.state }; $st.state = 'paused' }
    elseif ($st.state -eq 'paused' -and $script:prevState) { $st.state = $script:prevState }
}
function Pull-Stats {
    $bt = [long][SF.Engine]::BytesTotal
    $st.bytesTotal = $bt
    $st.bytesDone = [math]::Min([long][SF.Engine]::BytesDone, $bt)
    $st.filesDone = [SF.Engine]::FilesDone; $st.filesSkipped = [SF.Engine]::FilesSkipped; $st.filesFailed = [SF.Engine]::FilesFailed
    $st.errors = [SF.Engine]::ErrorCount
    $st.srcDeleted = [SF.Engine]::SrcDeleted; $st.srcKept = [SF.Engine]::SrcKept; $st.renamed = [SF.Engine]::Renamed
    $st.current = @(([SF.Engine]::GetCurrent()) -split '\|' | Where-Object { $_ } | Select-Object -First 4)
    $st.errorSamples = @(([SF.Engine]::GetErrors()) -split "`n" | Where-Object { $_ } | Select-Object -First 15)
    if ($bt -gt 0) { $st.percent = [math]::Round($st.bytesDone * 100.0 / $bt, 1) }
    elseif ($st.filesTotal -gt 0) { $st.percent = [math]::Round($st.filesDone * 100.0 / $st.filesTotal, 1) }
    Update-Speed ([double][SF.Engine]::BytesCopied)
}
function QA([string]$x) { if ($x -match '[\s"&|<>^]') { '"' + $x + '"' } else { $x } }
function Find-7z {
    foreach ($c in @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe")) { if (Test-Path -LiteralPath $c) { return $c } }
    $g = Get-Command 7z.exe -ErrorAction SilentlyContinue; if ($g) { return $g.Source }; return $null
}
function Get-Media([string]$path) {
    $r = @{ bus = ''; media = 'Unknown' }
    try {
        if ($path -like '\\*') { $r.bus = 'Network'; return $r }
        $pd = Get-Partition -DriveLetter $path.Substring(0,1) -ErrorAction Stop | Get-Disk | Get-PhysicalDisk
        $r.bus = [string]$pd.BusType; $r.media = [string]$pd.MediaType
    } catch {}
    return $r
}
function Get-Caps($m, [int]$cores) {
    if ($m.bus -eq 'Network') { return @(8, 4) }
    if ($m.bus -eq 'USB') { return @(6, 2) }
    if ($m.media -eq 'HDD') { return @(4, 1) }
    if ($m.media -eq 'SSD') { $x = [math]::Min(24, [math]::Max(8, $cores * 3)); return @($x, $x) }
    return @(12, 4)
}
function Get-CopyPlan {
    $cores = [int]$env:NUMBER_OF_PROCESSORS
    $ca = Get-Caps (Get-Media $src) $cores; $cb = Get-Caps (Get-Media $dst) $cores
    $t = [math]::Min($ca[0], $cb[0]); $big = [math]::Min($ca[1], $cb[1])
    if ($low) { $t = [math]::Max(2, [int]($t / 2)); $big = [math]::Max(1, [int]($big / 2)) }
    return @{ threads = $t; big = $big }
}
function Write-JobLog {
    try {
        $opName = 'COPY'; if ($move) { $opName = 'CUT (move)' }
        $o = @('JupiterOX backup log', ('Time      : ' + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss')), ('Source    : ' + $src), ('Dest      : ' + $st.dest),
               ('Operation : ' + $opName + ' / ' + $mode), ('State     : ' + $st.state), ('Files     : ' + $st.filesDone + ' / ' + $st.filesTotal),
               ('Skipped   : ' + $st.filesSkipped), ('Moved/removed sources: ' + ([int]$st.srcDeleted + [int]$st.renamed) + '   kept: ' + $st.srcKept),
               ('Errors    : ' + $st.errors), ('Elapsed   : ' + $st.elapsed + ' s'), '')
        if ($st.message) { $o += ('Message   : ' + $st.message) }
        $o += @($st.errorSamples)
        [IO.File]::WriteAllLines($logFile, [string[]]$o, (New-Object Text.UTF8Encoding($true)))
    } catch {}
}
try {
    Save
#ENGINE_BLOCK#
    Add-Type -TypeDefinition $cs -Language CSharp
    [SF.Engine]::KeepAwake($true)
    if ($low) { try { (Get-Process -Id $PID).PriorityClass = 'BelowNormal' } catch {} }
    $handled = $false

    # leaf name
    if ($kind -eq 'partition') { $leaf = 'Drive_' + $src.Substring(0,1) }
    elseif ($isFile) { $leaf = [IO.Path]::GetFileNameWithoutExtension($src) }
    else { $leaf = Split-Path $src.TrimEnd('\') -Leaf }
    if (-not $leaf) { $leaf = 'Backup' }

    # ---- VSS snapshot (open / locked files)
    if ($useVss -and -not $move -and $src -match '^[A-Za-z]:\\') {
        $st.phase = 'Creating snapshot'; Save
        try {
            $r = (Get-WmiObject -List Win32_ShadowCopy).Create($src.Substring(0,2) + '\', 'ClientAccessible')
            if ($r.ReturnValue -eq 0) {
                $sc = Get-WmiObject Win32_ShadowCopy | Where-Object { $_.ID -eq $r.ShadowID }
                $link = Join-Path $env:TEMP ('sf_vss_' + $stamp)
                cmd /c mklink /d "$link" "$($sc.DeviceObject)\" | Out-Null
                if (Test-Path -LiteralPath $link) {
                    $vssId = $r.ShadowID; $rel = $src.Substring(3)
                    if ($rel) { $workSrc = Join-Path $link $rel } else { $workSrc = $link }
                }
            }
        } catch {}
    }

    # ---- same volume? (a cut on one volume is a rename: instant)
    $sameVol = $false
    if ($move) {
        if ($src -match '^[A-Za-z]:' -and $dst -match '^[A-Za-z]:') { $sameVol = ($src.Substring(0,2).ToUpper() -eq $dst.Substring(0,2).ToUpper()) }
        elseif ($src -like '\\*' -and $dst -like '\\*') {
            $a1 = (($src -split '\\') | Select-Object -Skip 2 -First 2) -join '\'; $a2 = (($dst -split '\\') | Select-Object -Skip 2 -First 2) -join '\'
            $sameVol = ($a1 -ieq $a2)
        }
    }
    if ($move -and $sameVol -and $mode -eq 'copy' -and $kind -eq 'folder' -and -not $cancelled) {
        $fname = $leaf; if (-not $incr) { $fname = "$leaf-$stamp" }
        $fast = Join-Path $dst $fname
        if (-not (Test-Path -LiteralPath $fast)) {
            New-Item -ItemType Directory -Path $dst -Force -ErrorAction SilentlyContinue | Out-Null
            if (Test-Path -LiteralPath $dst) {
                $st.state = 'copying'; $st.phase = 'Moving (instant rename)'; Save
                if ([SF.Engine]::RenameTree($src, $fast) -eq 0) {
                    $handled = $true; $st.instant = $true; $st.dest = $fast; $st.message = 'The folder was moved with a single rename on the same volume.'
                }
            }
        }
    }

    # ---- scan
    if (-not $handled) {
    $excl = ''
    if ($kind -eq 'partition' -or $src -match '^[A-Za-z]:\\?$') { $excl = 'System Volume Information|$RECYCLE.BIN|pagefile.sys|hiberfil.sys|swapfile.sys' }
    if ($userExcl) { if ($excl) { $excl = $excl + '|' + $userExcl } else { $excl = $userExcl } }
    $st.state = 'scanning'; $st.phase = 'Scanning files'; Save
    [SF.Engine]::StartScan($workSrc, $isFile, $skipCloud, $excl)
    while ([SF.Engine]::Busy) {
        Check-Flags; $st.filesTotal = [SF.Engine]::ScanCount; $st.bytesTotal = [long][SF.Engine]::BytesTotal; Save; Start-Sleep -Milliseconds 400
    }
    $st.filesTotal = [SF.Engine]::FilesTotal; $st.bytesTotal = [long][SF.Engine]::BytesTotal
    $st.cloudSkipped = [SF.Engine]::CloudSkipped; $st.cloudBytes = [long][SF.Engine]::CloudBytes
    $st.errors = [SF.Engine]::ErrorCount
    $st.errorSamples = @(([SF.Engine]::GetErrors()) -split "`n" | Where-Object { $_ } | Select-Object -First 15)
    Save

    if (-not $cancelled -and $st.filesTotal -eq 0) { throw 'Nothing to back up: no files were found in the source.' }

    if (-not $cancelled) {
        New-Item -ItemType Directory -Path $dst -Force -ErrorAction SilentlyContinue | Out-Null
        if (-not (Test-Path -LiteralPath $dst)) { throw "Cannot create the destination: $dst" }

        if ($mode -eq 'copy') {
            # ================= FAST COPY =================
            if ($isFile) { $target = $dst } else { $name = $leaf; if (-not $incr) { $name = "$leaf-$stamp" }; $target = Join-Path $dst $name }
            if ($dst -notlike '\\*' -and -not $sameVol -and -not (Test-Path -LiteralPath $target)) {
                try {
                    $free = (New-Object IO.DriveInfo($dst.Substring(0,1))).AvailableFreeSpace
                    if ($free -lt $st.bytesTotal) { throw ('Not enough free space on the destination (need ' + [math]::Round($st.bytesTotal / 1GB, 2) + ' GB, free ' + [math]::Round($free / 1GB, 2) + ' GB).') }
                } catch [System.Management.Automation.RuntimeException] { throw }
                catch {}
            }
            $plan = Get-CopyPlan; $threads = $plan.threads; $st.threads = $threads
            $samples.Clear()
            $st.state = 'copying'; $st.phase = 'Copying files'; Save
            [SF.Engine]::StartCopy($target, $threads, $policy, $move, $sameVol, $plan.big, ($deep -and $move))
            $copyStart = $sw.Elapsed.TotalSeconds
            while ([SF.Engine]::Busy) {
                Check-Flags; Pull-Stats
                $cs2 = [math]::Max(1, $sw.Elapsed.TotalSeconds - $copyStart); $st.avgSpeed = [double][SF.Engine]::BytesCopied / $cs2
                Save; Start-Sleep -Milliseconds 500
            }
            Pull-Stats; Save

            if ($move -and -not $cancelled) {
                $st.phase = 'Cleaning up the source folders'; Save
                [void][SF.Engine]::RemoveEmptyDirs(($kind -eq 'folder'))
                Pull-Stats; Save
            }

            if (-not $cancelled -and $verify -and -not $move) {
                $samples.Clear()
                $st.state = 'verifying'; $st.phase = 'Verifying copied files'; $st.speed = 0; $st.eta = -1; Save
                [SF.Engine]::StartVerify($threads, $deep)
                $vStart = $sw.Elapsed.TotalSeconds
                while ([SF.Engine]::Busy) {
                    Check-Flags
                    $vd = [SF.Engine]::VerifyDone; $ft = [math]::Max(1, $st.filesTotal)
                    $st.percent = [math]::Round($vd * 100.0 / $ft, 1)
                    $el = [math]::Max(1, $sw.Elapsed.TotalSeconds - $vStart)
                    if ($vd -gt 0) { $st.eta = [int](($ft - $vd) / ($vd / $el)) }
                    $st.verifyFailed = [SF.Engine]::VerifyFailed; $st.errors = [SF.Engine]::ErrorCount
                    $st.errorSamples = @(([SF.Engine]::GetErrors()) -split "`n" | Where-Object { $_ } | Select-Object -First 15)
                    Save; Start-Sleep -Milliseconds 400
                }
                $st.verifyFailed = [SF.Engine]::VerifyFailed
            }
            $st.dest = $target
            $st.outputSize = [long]$st.bytesTotal
        }
        else {
            # ================= COMPRESSED ARCHIVE =================
            $z = Find-7z
            if (-not $z -and (Get-Command winget -ErrorAction SilentlyContinue)) {
                $st.phase = 'Installing 7-Zip'; Save
                winget install --id 7zip.7zip -e --silent --accept-package-agreements --accept-source-agreements | Out-Null
                $z = Find-7z
            }
            if (-not $z) { throw '7-Zip was not found. Install 7-Zip or use Fast Copy.' }
            switch ($profile) {
                'store'    { $fmt = 'zip'; $mxa = @('-mx=0') }
                'turbo'    { $fmt = 'zip'; $mxa = @('-mx=1', '-mm=Deflate') }
                'balanced' { $fmt = '7z';  $mxa = @('-mx=5') }
                'max'      { $fmt = '7z';  $mxa = @('-mx=9') }
                default    { $fmt = '7z';  $mxa = @('-mx=1') }
            }
            $storeExts = ''
            if ($smart -and $fmt -eq 'zip' -and $profile -eq 'turbo') {
                $storeExts = '.jpg|.jpeg|.png|.gif|.webp|.heic|.mp4|.mkv|.avi|.mov|.wmv|.m4v|.mp3|.aac|.m4a|.flac|.ogg|.zip|.7z|.rar|.gz|.bz2|.xz|.cab|.docx|.xlsx|.pptx|.odt|.ods|.odp|.jar|.apk|.msi|.iso'
            }
            $tmpDir = Join-Path $env:ProgramData ('JupiterOX\tmp\' + $stamp)
            New-Item -ItemType Directory -Path $tmpDir -Force | Out-Null
            $storeList = Join-Path $tmpDir 'store.lst'; $otherList = Join-Path $tmpDir 'other.lst'
            [SF.Engine]::WriteLists($storeList, $otherList, $storeExts)
            $archive = Join-Path $dst ("$leaf-$stamp.$fmt")
            $ea = @(); if ($enc -and $pw) { $ea = @("-p$pw"); if ($fmt -eq '7z') { $ea += '-mhe=on' } else { $ea += '-mem=AES256' } }
            if ($isFile) { $wd = (Split-Path $workSrc -Parent).TrimEnd('\') + '\' } else { $wd = $workSrc.TrimEnd('\') + '\' }
            $common = @('-mmt=on', '-ssw', '-bsp1', '-sccUTF-8', '-scsUTF-8', '-spd', '-y')
            $passes = @()
            if ([SF.Engine]::OtherCount -gt 0) { $passes += ,@{ list = $otherList; mx = $mxa; bytes = ([long]$st.bytesTotal - [long][SF.Engine]::StoreBytes); label = 'Compressing' } }
            if ([SF.Engine]::StoreCount -gt 0) { $passes += ,@{ list = $storeList; mx = @('-mx=0'); bytes = [long][SF.Engine]::StoreBytes; label = 'Storing already-compressed files' } }
            $samples.Clear()
            $st.threads = [int]$env:NUMBER_OF_PROCESSORS
            $st.state = 'compressing'; $st.dest = $archive; Save
            $archiveWarn = $false
            $doneBytes = [long]0; $doneFiles = 0; $allMsgs = @(); $cStart = $sw.Elapsed.TotalSeconds; $pi = 0
            foreach ($ps in $passes) {
                if ($cancelled) { break }
                $pi++
                $st.phase = $ps.label + " ($pi/$($passes.Count))"
                $all = @('a', "-t$fmt") + $ps.mx + $common + $ea + @($archive, ('@' + $ps.list))
                $argStr = ($all | ForEach-Object { QA $_ }) -join ' '
                $runner = New-Object SF.ProcRunner
                $runner.Start($z, $argStr, $wd)
                while (-not $runner.Exited) {
                    Check-Flags
                    $io = [math]::Min([long]$ps.bytes, [long]$runner.ReadBytes())
                    $bd = [math]::Min([long]$st.bytesTotal, $doneBytes + $io)
                    $st.bytesDone = $bd
                    if ($st.bytesTotal -gt 0) { $st.percent = [math]::Round($bd * 100.0 / $st.bytesTotal, 1) }
                    $st.filesDone = $doneFiles + $runner.FilesDone
                    $st.current = @($runner.Text)
                    if (Test-Path -LiteralPath $archive) { $st.outputSize = (Get-Item -LiteralPath $archive).Length }
                    Update-Speed ([double]$bd)
                    $st.avgSpeed = $bd / [math]::Max(1, $sw.Elapsed.TotalSeconds - $cStart)
                    Save; Start-Sleep -Milliseconds 400
                }
                $code = $runner.ExitCode
                $allMsgs += @(($runner.Msgs()) -split "`n" | Where-Object { $_ })
                if ($cancelled) { break }
                if ($code -gt 1) { throw ("7-Zip failed (exit code $code). " + ($allMsgs -join ' ')) }
                if ($code -eq 1) { $archiveWarn = $true }
                $doneBytes += [long]$ps.bytes
                $doneFiles = [int]$st.filesDone
                $st.filesDone = $doneFiles
            }
            if ($allMsgs.Count -gt 0) { $st.errors = $allMsgs.Count; $st.errorSamples = @($allMsgs | Select-Object -First 15) }
            Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
            if ($cancelled) { Start-Sleep -Milliseconds 300; Remove-Item -LiteralPath $archive -Force -ErrorAction SilentlyContinue }
            else {
                $st.bytesDone = $st.bytesTotal; $st.percent = 100; $st.filesDone = $st.filesTotal
                if (Test-Path -LiteralPath $archive) { $st.outputSize = (Get-Item -LiteralPath $archive).Length }
                if ($verify -or $move) {
                    $samples.Clear(); $st.state = 'verifying'; $st.phase = 'Testing archive integrity'; $st.percent = 0; $st.eta = -1; $st.speed = 0; Save
                    $targs = @('t', $archive, '-bsp1', '-y') + $ea
                    $runner = New-Object SF.ProcRunner
                    $runner.Start($z, (($targs | ForEach-Object { QA $_ }) -join ' '))
                    $vs = $sw.Elapsed.TotalSeconds
                    while (-not $runner.Exited) {
                        Check-Flags; $st.percent = $runner.Percent; $st.current = @($runner.Text)
                        $el = [math]::Max(1, $sw.Elapsed.TotalSeconds - $vs)
                        if ($runner.Percent -gt 0) { $st.eta = [int]($el * (100 - $runner.Percent) / $runner.Percent) }
                        Save; Start-Sleep -Milliseconds 400
                    }
                    if ($runner.ExitCode -ne 0 -and -not $cancelled) { throw 'Archive verification FAILED: the archive may be damaged.' }
                }
                if ($move -and -not $cancelled) {
                    if ($archiveWarn -or $allMsgs.Count -gt 0) { $st.message = 'Cut: the original files were kept because 7-Zip reported warnings.'; $st.srcKept = $st.filesTotal }
                    else {
                        $st.state = 'copying'; $st.phase = 'Deleting the original files (the archive was tested)'; Save
                        [void][SF.Engine]::DeleteSources()
                        [void][SF.Engine]::RemoveEmptyDirs(($kind -eq 'folder'))
                        Pull-Stats; $st.state = 'verifying'
                    }
                }
            }
        }
    }

    }
    if ($cancelled) { $st.state = 'cancelled'; $st.phase = 'Cancelled' }
    else { $st.state = 'done'; $st.phase = 'Completed'; $st.percent = 100; $st.bytesDone = $st.bytesTotal; $st.eta = 0; $st.speed = 0; $st.current = @() }
    Save; Write-JobLog
}
catch {
    if ($cancelled) { $st.state = 'cancelled'; $st.phase = 'Cancelled' }
    else { $st.state = 'error'; $st.phase = 'Failed'; $st.message = $_.Exception.Message }
    Save; Write-JobLog
}
finally {
    try { [SF.Engine]::KeepAwake($false) } catch {}
    try { if ($runner) { $runner.Kill() } } catch {}
    try { if ($link -and (Test-Path -LiteralPath $link)) { cmd /c rmdir "$link" | Out-Null } } catch {}
    try { if ($vssId) { Get-WmiObject Win32_ShadowCopy | Where-Object { $_.ID -eq $vssId } | ForEach-Object { $_.Delete() } } } catch {}
    Remove-Item -LiteralPath $cancelFlag, $pauseFlag -Force -ErrorAction SilentlyContinue
}
'@

function Test-SameDisk([string]$a, [string]$b) {
    try {
        if ($a -notmatch '^[A-Za-z]:' -or $b -notmatch '^[A-Za-z]:') { return $false }
        if ($a.Substring(0,1) -eq $b.Substring(0,1)) { return $true }
        if (Get-Command Get-Partition -ErrorAction SilentlyContinue) {
            $da = (Get-Partition -DriveLetter $a.Substring(0,1) -ErrorAction Stop).DiskNumber; $db = (Get-Partition -DriveLetter $b.Substring(0,1) -ErrorAction Stop).DiskNumber
            return ($da -eq $db)
        }
    } catch {}
    return $false
}
function Start-DataBackup($b) {
    function Fail([string]$m) { return @{ ok = $false; message = $m } }
    $kind = [string]$b.kind; $mode = [string]$b.mode; $profile = [string]$b.profile
    if (@('folder','file','partition') -notcontains $kind) { return (Fail 'Invalid source type.') }
    if (@('copy','archive') -notcontains $mode)            { return (Fail 'Invalid method.') }
    if (@('store','turbo','fast','bal','max') -notcontains $profile) { $profile = 'turbo' }
    if ($profile -eq 'bal') { $profile = 'balanced' }
    $src = ([string]$b.src).Trim().Trim('"'); $dst = ([string]$b.dst).Trim().Trim('"')
    if ($kind -eq 'partition') {
        $d = ([string]$b.drive).Trim()
        if ($d -notmatch '^[A-Za-z]:\\?$') { return (Fail 'Invalid drive.') }
        $src = $d.Substring(0,1).ToUpper() + ':\'
    }
    if (-not $src -or -not (Test-Path -LiteralPath $src)) { return (Fail 'Source not found.') }
    if ($kind -eq 'file'   -and -not (Test-Path -LiteralPath $src -PathType Leaf))      { return (Fail 'The source is not a file.') }
    if ($kind -eq 'folder' -and -not (Test-Path -LiteralPath $src -PathType Container)) { return (Fail 'The source is not a folder.') }
    if ($dst -notmatch '^([A-Za-z]:\\|\\\\)') { return (Fail 'Destination must be a full path (e.g. E:\Backup).') }
    $dst = $dst.TrimEnd('\'); if ($dst -match '^[A-Za-z]:$') { $dst += '\' }
    if ($kind -ne 'file') {
        $s1 = $src.TrimEnd('\') + '\'; $d1 = $dst.TrimEnd('\') + '\'
        if ($d1.StartsWith($s1, [StringComparison]::OrdinalIgnoreCase)) { return (Fail 'The destination cannot be inside the source.') }
    }
    $move = ([string]$b.op -eq 'move')
    if ($move) {
        if ($kind -eq 'partition') { return (Fail 'Cut is not available for a whole partition. Choose a folder or a file.') }
        $sr = $src.TrimEnd('\')
        if ($sr -match '^[A-Za-z]:$' -or ($sr -like '\\*' -and (($sr -split '\\').Count -le 4))) { return (Fail 'Cut is not allowed on a drive root or a network share root.') }
        $protect = @($env:SystemRoot, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, $env:USERPROFILE, (Join-Path $env:SystemDrive 'Users'))
        foreach ($pp in $protect) { if ($pp -and $sr -ieq $pp.TrimEnd('\')) { return (Fail 'Cut is not allowed on this protected system folder.') } }
        foreach ($pp in @($env:SystemRoot, $env:ProgramFiles, ${env:ProgramFiles(x86)})) { if ($pp -and $sr.StartsWith($pp.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { return (Fail 'Cut is not allowed inside the Windows or Program Files folders.') } }
        if ($sr -ieq $outDir.TrimEnd('\') -or $outDir.StartsWith($sr + '\', [StringComparison]::OrdinalIgnoreCase)) { return (Fail 'Cut is not allowed on the folder JupiterOX is using.') }
    }
    $polN = 1; switch ([string]$b.pol) { 'always' { $polN = 0 } 'smart' { $polN = 1 } 'newer' { $polN = 2 } 'skip' { $polN = 3 } }
    $exList = @(); foreach ($xx in ([string]$b.excl -split '[,;|\r\n]+')) { $xx = $xx.Trim(); if ($xx -and $xx -notmatch '[\\/:"<>]') { $exList += $xx } }
    $exclStr = ($exList -join '|')
    $pw = [string]$b.pw
    if ($b.enc -and ($mode -eq 'archive') -and ((-not $pw) -or $pw.Contains('"'))) { return (Fail 'Invalid password (it cannot be empty or contain a double quote).') }
    if ($script:lastJob -and $script:jobs.ContainsKey($script:lastJob) -and -not $script:jobs[$script:lastJob].proc.HasExited) { return (Fail 'A backup is already running.') }

    $id = Get-Date -Format 'yyyyMMdd-HHmmss'
    $jd = Join-Path $outDir 'jobs'; New-Item -ItemType Directory -Path $jd -Force | Out-Null
    $statusF = Join-Path $jd "job-$id.json"; $cancelF = Join-Path $jd "job-$id.cancel"; $pauseF = Join-Path $jd "job-$id.pause"
    $jobFile = Join-Path $jd "job-$id.ps1"; $errFile = Join-Path $jd "job-$id.err"; $logF = Join-Path $jd "job-$id.log.txt"
    $q = { param($v) ([string]$v).Replace("'", "''") }
    $flag = { param($v) if ($v) { '1' } else { '0' } }
    $engine = "`$cs = @'`r`n" + $engineCs + "`r`n'@"
    $text = $script_job.Replace('__STATUS__', (& $q $statusF)).Replace('__CANCEL__', (& $q $cancelF)).Replace('__PAUSE__', (& $q $pauseF)).Replace('__SRC__', (& $q $src)).Replace('__DST__', (& $q $dst)).Replace('__MODE__', $mode).Replace('__KIND__', $kind).Replace('__PROFILE__', $profile).Replace('__ENC__', (& $flag ($b.enc -and $mode -eq 'archive'))).Replace('__VSS__', (& $flag $b.vss)).Replace('__VERIFY__', (& $flag $b.verify)).Replace('__INCR__', (& $flag $b.incr)).Replace('__CLOUD__', (& $flag $b.cloud)).Replace('__SMART__', (& $flag $b.smart)).Replace('__MOVE__', (& $flag $move)).Replace('__DEEP__', (& $flag ([string]$b.vmode -eq 'deep'))).Replace('__POL__', [string]$polN).Replace('__LOW__', (& $flag $b.low)).Replace('__EXCL__', (& $q $exclStr)).Replace('__LOG__', (& $q $logF)).Replace('#ENGINE_BLOCK#', $engine)
    [IO.File]::WriteAllText($jobFile, $text, (New-Object Text.UTF8Encoding($true)))
    if ($b.enc -and $mode -eq 'archive') { $env:SF_PW = $pw }
    try {
        $p = Start-Process powershell.exe -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',('"{0}"' -f $jobFile)) -WindowStyle Hidden -PassThru -RedirectStandardError $errFile
    } finally { $env:SF_PW = $null }
    $script:jobs[$id] = @{ status = $statusF; cancel = $cancelF; pause = $pauseF; proc = $p; err = $errFile; dest = $dst; log = $logF; sameDisk = (Test-SameDisk $src $dst) }
    $script:lastJob = $id
    return @{ ok = $true; id = $id }
}
function Get-BackupStatus([string]$id) {
    if (-not $id) { $id = $script:lastJob }
    if (-not $id -or -not $script:jobs.ContainsKey($id)) { return '{"state":"none"}' }
    $j = $script:jobs[$id]; $txt = $null
    try { $fs = [IO.File]::Open($j.status, 'Open', 'Read', [IO.FileShare]'ReadWrite,Delete'); $sr = New-Object IO.StreamReader($fs); $txt = $sr.ReadToEnd(); $sr.Close() } catch {}
    $state = $null; if ($txt -and $txt -match '"state":"([a-z]+)"') { $state = $matches[1] }
    if ($j.proc.HasExited -and @('done','error','cancelled') -notcontains $state) {
        $m = 'The backup process stopped unexpectedly.'
        try { $e = Get-Content -LiteralPath $j.err -Raw -ErrorAction Stop; if ($e) { $m += ' ' + $e.Substring(0, [math]::Min(600, $e.Length)) } } catch {}
        return (ConvertTo-Json -Compress -InputObject @{ state = 'error'; phase = 'Failed'; message = $m; percent = 0; bytesDone = 0; bytesTotal = 0; elapsed = 0; eta = -1; speed = 0; avgSpeed = 0; current = @(); errors = 1; errorSamples = @(); filesDone = 0; filesTotal = 0; threads = 0; mode = 'copy'; dest = ''; jobId = $id })
    }
    if (-not $txt) { return ('{"state":"starting","phase":"Preparing","percent":0,"bytesDone":0,"bytesTotal":0,"elapsed":0,"eta":-1,"speed":0,"avgSpeed":0,"current":[],"errors":0,"errorSamples":[],"filesDone":0,"filesTotal":0,"threads":0,"mode":"copy","dest":"","jobId":"' + $id + '"}') }
    $extra = ''; if ($j.sameDisk) { $extra = ',"sameDisk":true' }
    return ($txt.TrimEnd().TrimEnd('}') + ',"jobId":"' + $id + '"' + $extra + '}')
}
function Set-BackupControl($b) {
    $id = [string]$b.id
    if (-not $script:jobs.ContainsKey($id)) { return @{ ok = $false; message = 'Unknown job.' } }
    $j = $script:jobs[$id]
    switch ([string]$b.action) {
        'cancel' { New-Item -ItemType File -Path $j.cancel -Force | Out-Null }
        'pause'  { New-Item -ItemType File -Path $j.pause -Force | Out-Null }
        'resume' { Remove-Item -LiteralPath $j.pause -Force -ErrorAction SilentlyContinue }
        'open'   { if (Test-Path -LiteralPath $j.dest) { Start-Process explorer.exe -ArgumentList ('"{0}"' -f $j.dest) } }
        'log'    { if ($j.log -and (Test-Path -LiteralPath $j.log)) { Start-Process notepad.exe -ArgumentList ('"{0}"' -f $j.log) } }
        default  { return @{ ok = $false; message = 'Unknown action.' } }
    }
    return @{ ok = $true }
}

# =========================================================
# REPORT TOOLS (device health, upgrade readiness, cleaner, forensic, organizer, network reset, licensing)
# Each tool runs as a hidden background PowerShell job; the UI polls its status and downloads the result.
# =========================================================
$script:tjobs = @{}
$cleanCs = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;

namespace SF
{
    public static class Clean
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct FindData
        {
            public uint Attr;
            public uint CLo, CHi, ALo, AHi, WLo, WHi;
            public uint SizeHigh, SizeLow, Res0, Res1;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string Name;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string Alt;
        }
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr FindFirstFileExW(string name, int infoLevel, out FindData data, int searchOp, IntPtr filter, int flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool FindNextFileW(IntPtr h, out FindData data);
        [DllImport("kernel32.dll")]
        static extern bool FindClose(IntPtr h);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool DeleteFileW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool RemoveDirectoryW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool SetFileAttributesW(string path, uint attr);

        static readonly IntPtr Invalid = new IntPtr(-1);
        public static volatile bool Cancel;
        public static long Bytes, Files, FailedFiles, FailedBytes;
        public static string Current = "";

        static string LP(string p)
        {
            if (p.StartsWith("\\\\?\\")) return p;
            if (p.StartsWith("\\\\")) return "\\\\?\\UNC\\" + p.Substring(2);
            return "\\\\?\\" + p;
        }
        public static volatile bool Busy;
        public static void StartMeasure(string root, int minAge)
        {
            Busy = true;
            Thread t = new Thread(delegate() { try { Measure(root, minAge); } catch { } finally { Busy = false; } });
            t.IsBackground = true; t.Start();
        }
        public static void StartDelete(string root, int minAge)
        {
            Busy = true;
            Thread t = new Thread(delegate() { try { DeleteContents(root, minAge); } catch { } finally { Busy = false; } });
            t.IsBackground = true; t.Start();
        }
        public static void Reset() { Bytes = 0; Files = 0; FailedFiles = 0; FailedBytes = 0; Cancel = false; }

        static long MinTicks(int minAgeHours)
        {
            if (minAgeHours <= 0) return long.MaxValue;
            return DateTime.UtcNow.ToFileTimeUtc() - (long)minAgeHours * 36000000000L;
        }

        // Adds the size of everything under root to Bytes / Files (old enough files only)
        public static void Measure(string root, int minAgeHours)
        {
            long limit = MinTicks(minAgeHours);
            Stack<string> stack = new Stack<string>();
            stack.Push(root.TrimEnd('\\'));
            while (stack.Count > 0 && !Cancel)
            {
                string dir = stack.Pop();
                FindData d;
                IntPtr h = FindFirstFileExW(LP(dir) + "\\*", 1, out d, 0, IntPtr.Zero, 2);
                if (h == Invalid) continue;
                do
                {
                    string n = d.Name;
                    if (n == "." || n == "..") continue;
                    if ((d.Attr & 0x10u) != 0)
                    {
                        if ((d.Attr & 0x400u) != 0) continue;
                        stack.Push(dir + "\\" + n);
                    }
                    else
                    {
                        long w = ((long)d.WHi << 32) | d.WLo;
                        if (w >= limit) continue;
                        Bytes += ((long)d.SizeHigh << 32) | d.SizeLow; Files++;
                    }
                } while (FindNextFileW(h, out d));
                FindClose(h);
            }
        }

        // Deletes the contents of root (root itself is kept). Counts freed bytes / files and failures.
        public static void DeleteContents(string root, int minAgeHours)
        {
            DeleteDir(root.TrimEnd('\\'), MinTicks(minAgeHours), false);
        }

        static bool DeleteDir(string dir, long limit, bool removeSelf)
        {
            bool allGone = true;
            List<string> subdirs = new List<string>();
            List<string> reparse = new List<string>();
            FindData d;
            IntPtr h = FindFirstFileExW(LP(dir) + "\\*", 1, out d, 0, IntPtr.Zero, 2);
            if (h != Invalid)
            {
                do
                {
                    if (Cancel) break;
                    string n = d.Name;
                    if (n == "." || n == "..") continue;
                    string full = dir + "\\" + n;
                    if ((d.Attr & 0x10u) != 0)
                    {
                        if ((d.Attr & 0x400u) != 0) reparse.Add(full); else subdirs.Add(full);
                    }
                    else
                    {
                        long w = ((long)d.WHi << 32) | d.WLo;
                        long size = ((long)d.SizeHigh << 32) | d.SizeLow;
                        if (w >= limit) { allGone = false; continue; }
                        Current = n;
                        string lp = LP(full);
                        bool ok = DeleteFileW(lp);
                        if (!ok && Marshal.GetLastWin32Error() == 5) { SetFileAttributesW(lp, 0x80); ok = DeleteFileW(lp); }
                        if (ok) { Bytes += size; Files++; } else { FailedFiles++; FailedBytes += size; allGone = false; }
                    }
                } while (FindNextFileW(h, out d));
                FindClose(h);
            }
            foreach (string r in reparse) { if (!RemoveDirectoryW(LP(r))) allGone = false; }
            foreach (string s in subdirs)
            {
                if (Cancel) break;
                if (!DeleteDir(s, limit, true)) allGone = false;
            }
            if (removeSelf && allGone && !Cancel)
            {
                if (!RemoveDirectoryW(LP(dir))) { SetFileAttributesW(LP(dir), 0x80); if (!RemoveDirectoryW(LP(dir))) allGone = false; }
            }
            else if (removeSelf) allGone = false;
            return allGone;
        }
    }
}
'@
$toolHead = @'
$ErrorActionPreference = 'SilentlyContinue'
$ProgressPreference = 'SilentlyContinue'
$statusFile = '__STATUS__'; $resultFile = '__RESULT__'; $cancelFlag = '__CANCEL__'; $optsFile = '__OPTS__'; $dataDir = '__DATA__'
$opts = Get-Content -LiteralPath $optsFile -Raw -Encoding UTF8 | ConvertFrom-Json
$sw = [Diagnostics.Stopwatch]::StartNew()
$st = @{ state = 'running'; percent = 0; phase = 'Starting'; detail = ''; elapsed = 0; log = @(); message = '' }
$res = @{ tool = '__TOOL__'; title = ''; host = $env:COMPUTERNAME; generated = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); verdicts = @(); sections = @(); extra = @{} }
$script:cancelled = $false

function Save {
    try {
        $st.elapsed = [int]$sw.Elapsed.TotalSeconds
        $json = ConvertTo-Json -InputObject $st -Compress -Depth 4
        $tmp = $statusFile + '.tmp'
        [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $tmp -Destination $statusFile -Force
    } catch {}
}
function Prog([double]$p, [string]$phase, [string]$detail = '') { $st.percent = [math]::Round([math]::Min(100, $p), 1); $st.phase = $phase; $st.detail = $detail; Save }
function Log([string]$m) { $l = @($st.log) + $m; if ($l.Count -gt 8) { $l = $l[($l.Count - 8)..($l.Count - 1)] }; $st.log = $l }
function Test-Cancel { if (-not $script:cancelled -and (Test-Path -LiteralPath $cancelFlag)) { $script:cancelled = $true }; return $script:cancelled }
function Safe-Cim([string]$Class, [string]$Ns = 'root\cimv2') {
    try { return Get-CimInstance -Namespace $Ns -ClassName $Class -ErrorAction Stop }
    catch { try { return Get-WmiObject -Namespace $Ns -Class $Class -ErrorAction Stop } catch { return $null } }
}
function Add-Verdict([string]$name, [string]$status, [string]$detail) { $res.verdicts += @{ name = $name; status = $status; detail = $detail } }
function Add-Section([string]$title, $cols, $rows, [string]$note = '') {
    $rr = @(); $flat = $true; foreach ($x in @($rows)) { if ($x -is [array]) { $flat = $false } }
    if ($flat -and @($rows).Count -gt 0) { $rr = @(,@(@($rows) | ForEach-Object { "$_" })) } else { foreach ($x in @($rows)) { $rr += ,@(@($x) | ForEach-Object { "$_" }) } }
    $res.sections += @{ title = $title; cols = @($cols); rows = $rr; note = $note }
}
function Fmt-Size([double]$b) {
    if ($b -ge 1TB) { return ('{0:N2} TB' -f ($b / 1TB)) }
    if ($b -ge 1GB) { return ('{0:N2} GB' -f ($b / 1GB)) }
    if ($b -ge 1MB) { return ('{0:N1} MB' -f ($b / 1MB)) }
    if ($b -ge 1KB) { return ('{0:N0} KB' -f ($b / 1KB)) }
    return ('{0:N0} B' -f $b)
}
function S($x) { if ($null -eq $x -or "$x" -eq '') { return '-' }; return "$x" }
function Trunc([string]$t, [int]$n) { if (-not $t) { return '-' }; $t = ($t -replace '\s+', ' ').Trim(); if ($t.Length -gt $n) { return $t.Substring(0, $n) + '...' }; return $t }
function Write-Result {
    [IO.File]::WriteAllText($resultFile, (ConvertTo-Json -InputObject $res -Depth 8 -Compress), (New-Object Text.UTF8Encoding($false)))
}

try {
#BODY#
    if ($script:cancelled) { $st.state = 'cancelled'; $st.phase = 'Cancelled'; Save }
    else { Write-Result; $st.state = 'done'; $st.percent = 100; $st.phase = 'Completed'; Save }
}
catch {
    $st.state = 'error'; $st.phase = 'Failed'; $st.message = $_.Exception.Message; Save
}
'@
$tb_device = @'
$res.title = 'Device Health'
$bad = 'bad'; $warn = 'warn'; $ok = 'ok'; $info = 'info'

# ---------- 1) BATTERY ----------
Prog 6 'Battery'
$batt = @(Safe-Cim 'Win32_Battery')
$design = 0; $full = 0; $cycles = $null
try {
    $f = Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction Stop | Select-Object -First 1
    $d = Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction Stop | Select-Object -First 1
    if ($f) { $full = [int]$f.FullChargedCapacity }; if ($d) { $design = [int]$d.DesignedCapacity }
} catch {}
try { $c = Get-CimInstance -Namespace root\wmi -ClassName BatteryCycleCount -ErrorAction Stop | Select-Object -First 1; if ($c) { $cycles = $c.CycleCount } } catch {}
if (($design -le 0 -or $full -le 0) -and $batt.Count -gt 0 -and [Environment]::OSVersion.Version.Build -ge 10240) {
    try {
        $tmp = Join-Path $env:TEMP ('sf_batt_' + [guid]::NewGuid().ToString('N') + '.xml')
        powercfg /batteryreport /xml /output $tmp 2>$null | Out-Null
        [xml]$bx = Get-Content -LiteralPath $tmp -ErrorAction Stop
        $design = [int]$bx.BatteryReport.Batteries.Battery.DesignCapacity; $full = [int]$bx.BatteryReport.Batteries.Battery.FullChargeCapacity
        Remove-Item -LiteralPath $tmp -Force
    } catch {}
}
$brows = @()
if ($batt.Count -gt 0) {
    $b0 = $batt[0]
    $stMap = @{ 1 = 'Discharging'; 2 = 'On AC power'; 3 = 'Fully charged'; 4 = 'Low'; 5 = 'Critical'; 6 = 'Charging'; 7 = 'Charging (high)'; 8 = 'Charging (low)'; 9 = 'Charging (critical)'; 11 = 'Partially charged' }
    $brows += ,@('Charge remaining', (S ("$($b0.EstimatedChargeRemaining)%")))
    $brows += ,@('Status', (S $stMap[[int]$b0.BatteryStatus]))
    if ($design -gt 0) { $brows += ,@('Design capacity', "$design mWh") }
    if ($full -gt 0) { $brows += ,@('Full charge capacity', "$full mWh") }
    if ($cycles) { $brows += ,@('Charge cycles', "$cycles") }
    if ($design -gt 0 -and $full -gt 0) {
        $health = [math]::Round($full * 100.0 / $design, 1); $brows += ,@('Health', "$health %"); $brows += ,@('Wear', ('{0} %' -f [math]::Round(100 - $health, 1)))
        if ($health -ge 80) { Add-Verdict 'Battery' $ok "Health $health % (design $design mWh, full charge $full mWh)." }
        elseif ($health -ge 60) { Add-Verdict 'Battery' $warn "Health $health %: capacity is degrading, plan a replacement soon." }
        else { Add-Verdict 'Battery' $bad "Health $health %: the battery is worn out and should be replaced." }
    } else { Add-Verdict 'Battery' $info 'A battery is present but its capacity could not be read.' }
    Add-Section 'Battery' @('Item', 'Value') $brows
} else { Add-Verdict 'Battery' $info 'No battery detected (desktop PC).' }

# ---------- 2) DISK SPACE ----------
Prog 22 'Disk space'
$drows = @(); $worst = $null
foreach ($d in @(Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DriveType -eq 3 -and $_.Size -gt 0 })) {
    $usedPct = [math]::Round(($d.Size - $d.FreeSpace) * 100.0 / $d.Size, 1)
    $drows += ,@($d.DeviceID, (S $d.VolumeName), (S $d.FileSystem), (Fmt-Size $d.Size), (Fmt-Size ($d.Size - $d.FreeSpace)), (Fmt-Size $d.FreeSpace), "$usedPct %")
    if (-not $worst -or $usedPct -gt $worst.pct) { $worst = @{ pct = $usedPct; id = $d.DeviceID; free = $d.FreeSpace } }
}
if ($drows.Count -gt 0) { Add-Section 'Disk space' @('Drive', 'Label', 'File system', 'Size', 'Used', 'Free', 'Used %') $drows }
if ($worst) {
    if ($worst.pct -ge 90) { Add-Verdict 'Storage space' $bad ("Drive $($worst.id) is $($worst.pct) % full ($(Fmt-Size $worst.free) free). Free up space now.") }
    elseif ($worst.pct -ge 75) { Add-Verdict 'Storage space' $warn ("Drive $($worst.id) is $($worst.pct) % full ($(Fmt-Size $worst.free) free).") }
    else { Add-Verdict 'Storage space' $ok ("All drives have enough space. Fullest: $($worst.id) at $($worst.pct) %.") }
}

# ---------- 3) DISK HEALTH ----------
Prog 38 'Disk health (SMART)'
$hrows = @(); $anyBad = $false
if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
    foreach ($pd in @(Get-PhysicalDisk)) {
        $rel = $null; try { $rel = Get-StorageReliabilityCounter -PhysicalDisk $pd -ErrorAction Stop } catch {}
        $life = '-'; $temp = '-'; $hours = '-'; $errs = '-'
        if ($rel) {
            if ($null -ne $rel.Wear) { $life = "$($rel.Wear) %" }
            if ($null -ne $rel.Temperature) { $temp = "$($rel.Temperature) C" }
            if ($null -ne $rel.PowerOnHours) { $hours = "$($rel.PowerOnHours) h" }
            if ($null -ne $rel.ReadErrorsTotal -or $null -ne $rel.WriteErrorsTotal) { $errs = "R:$($rel.ReadErrorsTotal) W:$($rel.WriteErrorsTotal)" }
        }
        $hrows += ,@((S $pd.FriendlyName), ("$($pd.MediaType) / $($pd.BusType)"), (Fmt-Size $pd.Size), (S $pd.HealthStatus), (S ($pd.OperationalStatus -join ', ')), $life, $temp, $hours, $errs)
        if ("$($pd.HealthStatus)" -ne 'Healthy') { $anyBad = $true }
    }
} else {
    foreach ($wd in @(Safe-Cim 'Win32_DiskDrive')) {
        $hrows += ,@((S $wd.Model), (S $wd.InterfaceType), (Fmt-Size $wd.Size), (S $wd.Status), '-', '-', '-', '-', '-')
        if ("$($wd.Status)" -ne 'OK') { $anyBad = $true }
    }
}
$smartFail = $false
try { foreach ($x in @(Get-CimInstance -Namespace root\wmi -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop)) { if ($x.PredictFailure) { $smartFail = $true } } } catch {}
if ($hrows.Count -gt 0) { Add-Section 'Physical disks' @('Model', 'Type / bus', 'Size', 'Health', 'Operational', 'Life used', 'Temp', 'Power-on', 'Errors') $hrows }
if ($smartFail) { Add-Verdict 'Disk health' $bad 'SMART predicts an imminent disk failure. Back up your data immediately.' }
elseif ($anyBad) { Add-Verdict 'Disk health' $bad 'A disk reports a non-healthy status. Check the Physical disks table.' }
elseif ($hrows.Count -gt 0) { Add-Verdict 'Disk health' $ok 'All physical disks report healthy and SMART predicts no failure.' }
else { Add-Verdict 'Disk health' $info 'Disk health data is not available on this system.' }

# ---------- 4) EVENTS ----------
Prog 55 'Event logs (last 7 days)'
$evRows = @(); $evCount = 0
try {
    $ev = @(Get-WinEvent -FilterHashtable @{ LogName = 'System', 'Application'; Level = 1, 2; StartTime = (Get-Date).AddDays(-7) } -MaxEvents 500 -ErrorAction Stop)
    $evCount = $ev.Count
    $groups = $ev | Group-Object { "$($_.ProviderName)|$($_.Id)" } | Sort-Object Count -Descending | Select-Object -First 12
    foreach ($g in $groups) {
        $first = $g.Group[0]
        $evRows += ,@("$($g.Count)", (S $first.ProviderName), "$($first.Id)", $first.TimeCreated.ToString('yyyy-MM-dd HH:mm'), (Trunc $first.Message 110))
    }
} catch {}
if ($evRows.Count -gt 0) { Add-Section 'Top errors (last 7 days)' @('Count', 'Source', 'Event ID', 'Last seen', 'Message') $evRows }
if ($evCount -eq 0) { Add-Verdict 'Event logs' $ok 'No critical or error events in the System / Application logs during the last 7 days.' }
elseif ($evCount -lt 30) { Add-Verdict 'Event logs' $ok "$evCount error events in 7 days - normal." }
elseif ($evCount -lt 150) { Add-Verdict 'Event logs' $warn "$evCount error events in 7 days. Review the top sources." }
else { Add-Verdict 'Event logs' $bad "$evCount+ error events in 7 days. The system is unstable or a component is failing." }
$kp = 0; $bsod = 0
try { $kp = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 41; StartTime = (Get-Date).AddDays(-30) } -ErrorAction Stop).Count } catch {}
try { $bsod = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1001; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; StartTime = (Get-Date).AddDays(-30) } -ErrorAction Stop).Count } catch {}
if ($bsod -gt 0) { Add-Verdict 'Blue screens (30 days)' $bad "$bsod crash(es) recorded. Check drivers, RAM and disk health." }
elseif ($kp -gt 0) { Add-Verdict 'Unexpected shutdowns (30 days)' $warn "$kp unexpected power loss / hard reset event(s) recorded." }
else { Add-Verdict 'Crashes (30 days)' $ok 'No blue screens or unexpected shutdowns recorded.' }

# ---------- 5) SYSTEM ----------
Prog 75 'System information'
$os = Safe-Cim 'Win32_OperatingSystem' | Select-Object -First 1
$cs = Safe-Cim 'Win32_ComputerSystem' | Select-Object -First 1
$cpu = Safe-Cim 'Win32_Processor' | Select-Object -First 1
$bios = Safe-Cim 'Win32_BIOS' | Select-Object -First 1
$srows = @()
if ($os) {
    $boot = $os.LastBootUpTime; if ($boot -is [string]) { try { $boot = [Management.ManagementDateTimeConverter]::ToDateTime($boot) } catch {} }
    $up = (Get-Date) - $boot
    $srows += ,@('Operating system', "$($os.Caption) ($($os.OSArchitecture))")
    $srows += ,@('Version / build', "$($os.Version) / $($os.BuildNumber)")
    $srows += ,@('Uptime', ("{0}d {1}h {2}m (since {3})" -f [int]$up.TotalDays, $up.Hours, $up.Minutes, $boot.ToString('yyyy-MM-dd HH:mm')))
    $totKB = [double]$os.TotalVisibleMemorySize; $freeKB = [double]$os.FreePhysicalMemory
    if ($totKB -gt 0) {
        $usedPct = [math]::Round(($totKB - $freeKB) * 100 / $totKB, 0)
        $srows += ,@('Memory in use', "$usedPct % of $(Fmt-Size ($totKB * 1KB))")
        if ($usedPct -ge 90) { Add-Verdict 'Memory usage' $warn "$usedPct % of RAM is in use. Close apps or add RAM." } else { Add-Verdict 'Memory usage' $ok "$usedPct % of RAM is in use." }
    }
    if ($up.TotalDays -gt 30) { Add-Verdict 'Uptime' $warn ("{0} days without a restart. Restart to apply updates and free memory." -f [int]$up.TotalDays) }
}
if ($cs) { $srows += ,@('Computer', "$($cs.Manufacturer) $($cs.Model)") }
if ($cpu) { $srows += ,@('Processor', "$(S $cpu.Name) ($($cpu.NumberOfCores) cores / $($cpu.NumberOfLogicalProcessors) threads)") }
if ($bios) { $srows += ,@('BIOS', "$(S $bios.Manufacturer) $(S $bios.SMBIOSBIOSVersion)") }
foreach ($g in @(Safe-Cim 'Win32_VideoController')) { $srows += ,@('Graphics', "$(S $g.Name) - driver $(S $g.DriverVersion)") }
$pending = $false
foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { if (Test-Path $k) { $pending = $true } }
$srows += ,@('Restart pending', $(if ($pending) { 'Yes' } else { 'No' }))
if ($pending) { Add-Verdict 'Pending restart' $warn 'Windows is waiting for a restart to finish installing updates.' }
try { $hf = @(Safe-Cim 'Win32_QuickFixEngineering' | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending | Select-Object -First 1); if ($hf.Count) { $srows += ,@('Last update installed', "$($hf[0].HotFixID) on $(([datetime]$hf[0].InstalledOn).ToString('yyyy-MM-dd'))") } } catch {}
Add-Section 'System' @('Item', 'Value') $srows

Prog 92 'Network adapters'
$nrows = @()
foreach ($n in @(Safe-Cim 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled })) {
    $nrows += ,@((S $n.Description), (S ($n.IPAddress | Select-Object -First 1)), (S $n.MACAddress), (S ($n.DefaultIPGateway | Select-Object -First 1)), (S ($n.DNSServerSearchOrder -join ', ')))
}
if ($nrows.Count -gt 0) { Add-Section 'Network adapters' @('Adapter', 'IP', 'MAC', 'Gateway', 'DNS') $nrows }
'@
$tb_upgrade = @'
$res.title = 'Upgrade Readiness'
$bad = 'bad'; $warn = 'warn'; $ok = 'ok'; $info = 'info'

Prog 8 'Memory'
$arr = @(Safe-Cim 'Win32_PhysicalMemoryArray'); $mods = @(Safe-Cim 'Win32_PhysicalMemory')
$slots = 0; $maxGB = 0
if ($arr.Count) {
    $slots = [int](($arr | Measure-Object -Property MemoryDevices -Sum).Sum)
    $mk = ($arr | Measure-Object -Property MaxCapacityEx -Sum).Sum; if (-not $mk) { $mk = ($arr | Measure-Object -Property MaxCapacity -Sum).Sum }
    if ($mk) { $maxGB = [math]::Round($mk / 1MB, 0) }
}
$usedSlots = $mods.Count; $curGB = 0.0; $rtype = 'Unknown'; $rspeed = 0; $form = ''
$typeMap = @{ 20 = 'DDR'; 21 = 'DDR2'; 24 = 'DDR3'; 26 = 'DDR4'; 34 = 'DDR5'; 35 = 'DDR5'; 27 = 'LPDDR'; 29 = 'LPDDR3'; 30 = 'LPDDR4' }
$mrows = @()
foreach ($m in $mods) {
    $curGB += [double]$m.Capacity / 1GB
    $t = $typeMap[[int]$m.SMBIOSMemoryType]; if (-not $t) { $t = "Type $($m.SMBIOSMemoryType)" }
    if ($rtype -eq 'Unknown') { $rtype = $t; $rspeed = $m.ConfiguredClockSpeed; if (-not $rspeed) { $rspeed = $m.Speed } }
    $ff = switch ([int]$m.FormFactor) { 8 { 'DIMM' } 12 { 'SODIMM' } 13 { 'SRIMM' } default { 'Soldered / other' } }
    if (-not $form) { $form = $ff }
    $mrows += ,@((S $m.DeviceLocator), (S $m.Manufacturer), ("$([math]::Round($m.Capacity / 1GB, 0)) GB"), $t, "$(S $m.Speed) MHz", $ff, (S $m.PartNumber))
}
if ($mrows.Count) { Add-Section 'Memory modules' @('Slot', 'Maker', 'Size', 'Type', 'Speed', 'Form', 'Part number') $mrows }
$free = [math]::Max(0, $slots - $usedSlots)
if ($slots -eq 0) { Add-Verdict 'Memory (RAM)' $info 'The slot count could not be read. Check the motherboard manual.' }
elseif ($free -gt 0) {
    $per = if ($slots) { [math]::Floor($maxGB / $slots) } else { 0 }
    Add-Verdict 'Memory (RAM)' $ok "$free free slot(s) of $slots. Installed $([math]::Round($curGB, 0)) GB $rtype @ $rspeed MHz ($form). Board maximum $maxGB GB, up to $per GB per slot."
}
elseif ($maxGB -gt 0 -and $curGB -lt $maxGB) { Add-Verdict 'Memory (RAM)' $ok "All $slots slots are used, but the board supports $maxGB GB. Replace modules with larger ones ($rtype $form)." }
elseif ($maxGB -gt 0) { Add-Verdict 'Memory (RAM)' $bad "$([math]::Round($curGB, 0)) GB is already the maximum this board reports ($maxGB GB)." }
else { Add-Verdict 'Memory (RAM)' $info 'Not enough data to decide the memory upgrade path.' }

Prog 30 'Storage'
$srows = @(); $hasHDD = $false; $hasNVMe = $false; $hasSSD = $false; $sysDiskGB = 0
if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) {
    foreach ($pd in @(Get-PhysicalDisk)) {
        $srows += ,@((S $pd.FriendlyName), (S $pd.BusType), (S $pd.MediaType), (Fmt-Size $pd.Size), (S $pd.HealthStatus))
        if ("$($pd.MediaType)" -eq 'HDD') { $hasHDD = $true }
        if ("$($pd.BusType)" -match 'NVMe') { $hasNVMe = $true }
        if ("$($pd.MediaType)" -eq 'SSD') { $hasSSD = $true }
    }
} else {
    foreach ($wd in @(Safe-Cim 'Win32_DiskDrive')) { $srows += ,@((S $wd.Model), (S $wd.InterfaceType), 'Unknown', (Fmt-Size $wd.Size), (S $wd.Status)); if ("$($wd.Model)" -notmatch 'SSD|NVMe') { $hasHDD = $true } }
}
try { $sd = Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DeviceID -eq $env:SystemDrive }; if ($sd) { $sysDiskGB = [math]::Round($sd.Size / 1GB, 0) } } catch {}
if ($srows.Count) { Add-Section 'Storage devices' @('Model', 'Bus', 'Media', 'Size', 'Health') $srows }
if ($srows.Count -eq 0) { Add-Verdict 'Storage' $info 'Storage details could not be read.' }
elseif ($hasHDD -and -not $hasSSD) { Add-Verdict 'Storage' $ok 'The system runs from a hard disk. Replacing it with an SSD is the biggest speed upgrade available.' }
elseif ($hasHDD) { Add-Verdict 'Storage' $ok 'A hard disk is installed next to an SSD. Move the OS / heavy data to the SSD for speed.' }
elseif ($hasNVMe) { Add-Verdict 'Storage' $ok 'NVMe SSD detected. You can move to a larger NVMe drive or add a SATA SSD if a free port exists.' }
elseif ($hasSSD) { Add-Verdict 'Storage' $ok 'SATA SSD detected. An NVMe drive is possible only if the board has a free M.2 slot.' }
else { Add-Verdict 'Storage' $info 'Upgrade path unclear. Check the manual for M.2 / SATA ports.' }

Prog 48 'Processor'
$cpu = Safe-Cim 'Win32_Processor' | Select-Object -First 1
$enc = Safe-Cim 'Win32_SystemEnclosure' | Select-Object -First 1
$isLaptop = $false; if ($enc) { foreach ($c in @($enc.ChassisTypes)) { if (@(8, 9, 10, 11, 14, 30, 31, 32) -contains [int]$c) { $isLaptop = $true } } }
$cpuName = if ($cpu) { ("$($cpu.Name)" -replace '\s+', ' ').Trim() } else { 'N/A' }; $socket = if ($cpu) { "$($cpu.SocketDesignation)" } else { '' }
$crow = @(); if ($cpu) {
    $crow += ,@('Processor', $cpuName); $crow += ,@('Cores / threads', "$($cpu.NumberOfCores) / $($cpu.NumberOfLogicalProcessors)"); $crow += ,@('Max clock', "$($cpu.MaxClockSpeed) MHz")
    $crow += ,@('Socket', (S $socket)); $crow += ,@('Form factor', $(if ($isLaptop) { 'Laptop / notebook' } else { 'Desktop / workstation / server' }))
    Add-Section 'Processor' @('Item', 'Value') $crow
}
if (-not $cpu) { Add-Verdict 'Processor (CPU)' $info 'CPU information could not be read.' }
elseif ($socket -match 'BGA|FP\d|FCBGA|SP\d' -or $isLaptop) { Add-Verdict 'Processor (CPU)' $bad "Soldered / mobile processor ($socket). The CPU cannot be upgraded; the whole board must be replaced." }
elseif ($socket -match 'LGA|AM\d|FM\d|PGA|sTR|TR4|SP3|Socket') { Add-Verdict 'Processor (CPU)' $warn "Socketed CPU ($socket). A newer CPU may fit, but check the board's official CPU support list and update the BIOS first." }
else { Add-Verdict 'Processor (CPU)' $info "Socket '$socket'. Consult the motherboard manual for supported CPUs." }

Prog 62 'Motherboard / BIOS'
$bb = Safe-Cim 'Win32_BaseBoard' | Select-Object -First 1; $bios = Safe-Cim 'Win32_BIOS' | Select-Object -First 1
$fw = 'Unknown'; if ($env:firmware_type) { $fw = $env:firmware_type } else { try { $bc = (bcdedit /enum '{current}' 2>$null) -join ' '; if ($bc -match 'winload\.efi') { $fw = 'UEFI' } elseif ($bc -match 'winload\.exe') { $fw = 'Legacy' } } catch {} }
if ($bb) {
    $bbrows = @()
    $bbrows += ,@('Manufacturer', (S $bb.Manufacturer)); $bbrows += ,@('Model', (S $bb.Product)); $bbrows += ,@('Revision', (S $bb.Version))
    $bbrows += ,@('BIOS', "$(S $bios.SMBIOSBIOSVersion) ($(S $bios.Manufacturer))"); $bbrows += ,@('Firmware mode', $fw)
    Add-Section 'Motherboard' @('Item', 'Value') $bbrows
    Add-Verdict 'Motherboard' $info "$($bb.Manufacturer) $($bb.Product). Search this model on the vendor site for slots, CPU list and BIOS updates."
}
$gpus = @(Safe-Cim 'Win32_VideoController'); if ($gpus.Count) { Add-Verdict 'Graphics' $info (($gpus | ForEach-Object { "$($_.Name) (driver $($_.DriverVersion))" }) -join ' | ') }

Prog 78 'Windows 11 readiness'
$os = Safe-Cim 'Win32_OperatingSystem' | Select-Object -First 1; $cs = Safe-Cim 'Win32_ComputerSystem' | Select-Object -First 1
$ramGB = if ($cs) { [math]::Round($cs.TotalPhysicalMemory / 1GB, 1) } else { 0 }
$tpm = $null; try { $tpm = Get-CimInstance -Namespace 'root\cimv2\security\microsofttpm' -ClassName Win32_Tpm -ErrorAction Stop } catch {}
$tpmOk = $false; $tpmTxt = 'Not found'; if ($tpm) { $tpmTxt = "Spec $($tpm.SpecVersion)"; if ("$($tpm.SpecVersion)" -match '^2\.0') { $tpmOk = $true } }
$sb = $null; try { $sb = Confirm-SecureBootUEFI -ErrorAction Stop } catch {}
$cpuGen = 'Unknown'; $cpuOk = $null
if ($cpuName -match 'Core\(TM\) (i[3579])-(\d{3,5})') { $n = [int]$matches[2]; if ($n -ge 10000) { $gen = [int][math]::Floor($n / 1000) } elseif ($n -ge 1000 -and $n -lt 2000) { $gen = [int][math]::Floor($n / 100) } else { $gen = [int][math]::Floor($n / 1000) }; $cpuGen = "Intel gen $gen"; $cpuOk = ($gen -ge 8) }
elseif ($cpuName -match 'Core\(TM\) (Ultra|[3579] )') { $cpuGen = 'Intel Core Ultra / Core 3-9'; $cpuOk = $true }
elseif ($cpuName -match 'Ryzen\s+(?:Threadripper\s+)?(?:[3579]\s+)?(?:PRO\s+)?(\d)(\d{3})') { $sr = [int]$matches[1]; $cpuGen = "AMD Ryzen $($sr)000 series"; $cpuOk = ($sr -ge 2) }
elseif ($cpuName -match 'EPYC|Xeon') { $cpuGen = 'Server CPU - verify on the Microsoft list' }
$checks = @(); $fail = 0; $maybe = 0
function Chk($n, $req, $found, $state) { $script:checks += ,@($n, $req, $found, $state); if ($state -eq 'FAIL') { $script:fail++ } elseif ($state -eq 'CHECK') { $script:maybe++ } }
Chk 'Processor generation' 'Intel 8th gen+ / Ryzen 2000+' $cpuGen $(if ($cpuOk -eq $true) { 'PASS' } elseif ($cpuOk -eq $false) { 'FAIL' } else { 'CHECK' })
Chk 'Cores / clock' '2+ cores, 1 GHz+' $(if ($cpu) { "$($cpu.NumberOfCores) cores @ $($cpu.MaxClockSpeed) MHz" } else { 'N/A' }) $(if ($cpu -and $cpu.NumberOfCores -ge 2 -and $cpu.MaxClockSpeed -ge 1000) { 'PASS' } else { 'FAIL' })
Chk 'Memory' '4 GB+' "$ramGB GB" $(if ($ramGB -ge 4) { 'PASS' } else { 'FAIL' })
Chk 'System drive' '64 GB+' "$sysDiskGB GB" $(if ($sysDiskGB -ge 64) { 'PASS' } else { 'FAIL' })
Chk 'Firmware' 'UEFI' $fw $(if ($fw -eq 'UEFI') { 'PASS' } elseif ($fw -eq 'Legacy') { 'FAIL' } else { 'CHECK' })
Chk 'Secure Boot' 'Capable (can be enabled)' $(if ($sb -eq $true) { 'Enabled' } elseif ($sb -eq $false) { 'Supported, disabled' } else { 'Not supported / Legacy BIOS' }) $(if ($sb -eq $true) { 'PASS' } elseif ($sb -eq $false) { 'CHECK' } else { 'FAIL' })
Chk 'TPM' '2.0' $tpmTxt $(if ($tpmOk) { 'PASS' } else { 'FAIL' })
Add-Section 'Windows 11 requirements' @('Requirement', 'Needed', 'Found', 'Result') $checks 'The processor check is a heuristic; confirm with the official Microsoft supported-CPU list.'
if ($fail -eq 0 -and $maybe -eq 0) { Add-Verdict 'Windows 11 readiness' $ok 'This PC meets all Windows 11 requirements.' }
elseif ($fail -eq 0) { Add-Verdict 'Windows 11 readiness' $warn "$maybe item(s) need attention (for example enable Secure Boot in the BIOS)." }
else { Add-Verdict 'Windows 11 readiness' $bad "$fail requirement(s) are not met. Windows 11 is not officially supported on this PC." }
if ($os) {
    $b = [int]$os.BuildNumber
    if ($os.ProductType -eq 1) {
        if ($b -lt 9600) { Add-Verdict 'Current Windows' $bad "$($os.Caption) is out of support and no longer receives security updates." }
        elseif ($b -lt 22000) { Add-Verdict 'Current Windows' $warn "$($os.Caption): Windows 10 support ended on 14 October 2025 (only paid Extended Security Updates continue). Plan the move to Windows 11." }
        else { Add-Verdict 'Current Windows' $ok "$($os.Caption) (build $b)." }
    }
}
'@
$tb_cleaner = @'
$res.title = 'System Cleaner'
$action = [string]$opts.action
$minAge = [int]$opts.minAgeHours
#CLEAN_CS#

function Run-Fallback([string]$mode, $paths, [int]$age) {
    $bytes = [long]0; $files = [long]0; $failed = [long]0; $fbytes = [long]0
    $limit = $null; if ($age -gt 0) { $limit = (Get-Date).AddHours(-$age) }
    foreach ($p in @($paths)) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        $st.detail = $p; Save
        foreach ($f in @(Get-ChildItem -LiteralPath $p -Recurse -Force -File -ErrorAction SilentlyContinue)) {
            if (Test-Cancel) { break }
            if ($limit -and $f.LastWriteTime -gt $limit) { continue }
            if ($mode -eq 'measure') { $bytes += $f.Length; $files++ }
            else { $len = [long]$f.Length; try { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction Stop; $bytes += $len; $files++ } catch { $failed++; $fbytes += $len } }
        }
        if ($mode -ne 'measure' -and -not $limit) { foreach ($d in @(Get-ChildItem -LiteralPath $p -Recurse -Force -Directory -ErrorAction SilentlyContinue | Sort-Object { $_.FullName.Length } -Descending)) { try { Remove-Item -LiteralPath $d.FullName -Force -ErrorAction Stop } catch {} } }
    }
    return @{ bytes = $bytes; files = $files; failed = $failed; failedBytes = $fbytes }
}
function Run-Native([string]$mode, $paths, [int]$age) {
    if (-not $script:nativeOk) { return (Run-Fallback $mode $paths $age) }
    [SF.Clean]::Reset()
    foreach ($p in @($paths)) {
        if (-not (Test-Path -LiteralPath $p)) { continue }
        if ($mode -eq 'measure') { [SF.Clean]::StartMeasure($p, $age) } else { [SF.Clean]::StartDelete($p, $age) }
        while ([SF.Clean]::Busy) { if (Test-Cancel) { [SF.Clean]::Cancel = $true }; $st.detail = [SF.Clean]::Current; Save; Start-Sleep -Milliseconds 250 }
    }
    return @{ bytes = [long][SF.Clean]::Bytes; files = [long][SF.Clean]::Files; failed = [long][SF.Clean]::FailedFiles; failedBytes = [long][SF.Clean]::FailedBytes }
}
function Uniq($arr) { $seen = @{}; $out = @(); foreach ($p in $arr) { if ($p -and -not $seen.ContainsKey($p.ToLower())) { $seen[$p.ToLower()] = 1; $out += $p } }; return $out }

# ---------- category definitions ----------
$browserPaths = @()
foreach ($u in "$env:LOCALAPPDATA\Google\Chrome\User Data", "$env:LOCALAPPDATA\Microsoft\Edge\User Data", "$env:LOCALAPPDATA\BraveSoftware\Brave-Browser\User Data", "$env:LOCALAPPDATA\Vivaldi\User Data") {
    if (Test-Path $u) { foreach ($d in @(Get-ChildItem -LiteralPath $u -Directory | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' })) { foreach ($sub in 'Cache', 'Code Cache', 'GPUCache', 'Service Worker\CacheStorage') { $p = Join-Path $d.FullName $sub; if (Test-Path $p) { $browserPaths += $p } } } }
}
if (Test-Path "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles") { foreach ($d in @(Get-ChildItem -LiteralPath "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles" -Directory)) { $p = Join-Path $d.FullName 'cache2'; if (Test-Path $p) { $browserPaths += $p } } }
$sysDrive = $env:SystemDrive
$cats = @(
    @{ id = 'temp_user'; label = 'User temporary files'; risk = 'safe'; def = $true; paths = (Uniq @($env:TEMP, "$env:LOCALAPPDATA\Temp")) },
    @{ id = 'temp_win'; label = 'Windows temporary files'; risk = 'safe'; def = $true; paths = @("$env:SystemRoot\Temp") },
    @{ id = 'wu_cache'; label = 'Windows Update download cache'; risk = 'safe'; def = $true; paths = @("$env:SystemRoot\SoftwareDistribution\Download"); services = @('wuauserv', 'bits', 'dosvc') },
    @{ id = 'delivery'; label = 'Delivery Optimization cache'; risk = 'safe'; def = $true; paths = @("$env:SystemRoot\SoftwareDistribution\DeliveryOptimization", "$env:ProgramData\Microsoft\Windows\DeliveryOptimization\Cache"); services = @('dosvc') },
    @{ id = 'thumbs'; label = 'Thumbnail cache'; risk = 'safe'; def = $true; files = @("$env:LOCALAPPDATA\Microsoft\Windows\Explorer\thumbcache_*.db", "$env:LOCALAPPDATA\Microsoft\Windows\Explorer\iconcache_*.db") },
    @{ id = 'wer'; label = 'Windows error reports'; risk = 'safe'; def = $true; paths = @("$env:ProgramData\Microsoft\Windows\WER\ReportQueue", "$env:ProgramData\Microsoft\Windows\WER\ReportArchive", "$env:LOCALAPPDATA\Microsoft\Windows\WER") },
    @{ id = 'inet'; label = 'Internet cache (INetCache)'; risk = 'safe'; def = $true; paths = @("$env:LOCALAPPDATA\Microsoft\Windows\INetCache", "$env:LOCALAPPDATA\Microsoft\Windows\Temporary Internet Files") },
    @{ id = 'browsers'; label = 'Browser caches (Chrome, Edge, Brave, Firefox)'; risk = 'low'; def = $true; paths = $browserPaths; note = 'Close the browsers first. Passwords, history and logins are not touched.' },
    @{ id = 'dumps'; label = 'Crash dumps'; risk = 'low'; def = $true; paths = @("$env:SystemRoot\Minidump", "$env:SystemRoot\LiveKernelReports"); files = @("$env:SystemRoot\MEMORY.DMP") },
    @{ id = 'recycle'; label = 'Recycle Bin (all drives)'; risk = 'low'; def = $true; special = 'recycle' },
    @{ id = 'dns'; label = 'DNS resolver cache'; risk = 'safe'; def = $true; special = 'dns' },
    @{ id = 'prefetch'; label = 'Prefetch files'; risk = 'caution'; def = $false; paths = @("$env:SystemRoot\Prefetch"); note = 'Not recommended: Windows rebuilds it, so the next boot and app launches are slower.' },
    @{ id = 'dism'; label = 'Component store cleanup (DISM)'; risk = 'low'; def = $false; special = 'dism'; note = 'Removes superseded Windows update files. Takes several minutes. Windows 8.1 and later.' }
)
$winOld = "$sysDrive\Windows.old"

function Measure-Cat($c) {
    $bytes = [long]0; $files = [long]0
    if ($c.special -eq 'recycle') {
        $paths = @(); foreach ($d in @(Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DriveType -eq 3 })) { $paths += ($d.DeviceID + '\$Recycle.Bin') }
        $r = Run-Native 'measure' $paths 0; $bytes = $r.bytes; $files = $r.files
    } elseif ($c.paths) { $r = Run-Native 'measure' $c.paths $minAge; $bytes = $r.bytes; $files = $r.files }
    foreach ($pat in @($c.files)) { if ($pat) { foreach ($f in @(Get-ChildItem -Path $pat -Force -ErrorAction SilentlyContinue)) { $bytes += $f.Length; $files++ } } }
    return @{ bytes = $bytes; files = $files }
}

if ($action -eq 'scan') {
    $out = @(); $rows = @(); $total = [long]0; $i = 0
    foreach ($c in $cats) {
        if (Test-Cancel) { break }
        $i++; Prog ($i * 100.0 / ($cats.Count + 1)) 'Scanning' $c.label
        $m = @{ bytes = [long]0; files = [long]0 }
        if ($c.special -ne 'dns' -and $c.special -ne 'dism') { $m = Measure-Cat $c }
        if ($c.def) { $total += $m.bytes }
        $out += @{ id = $c.id; label = $c.label; risk = $c.risk; def = [bool]$c.def; bytes = $m.bytes; files = $m.files; note = "$($c.note)"; nosize = [bool]($c.special -eq 'dns' -or $c.special -eq 'dism') }
        $rows += ,@($c.label, $(if ($c.special -eq 'dns' -or $c.special -eq 'dism') { '-' } else { Fmt-Size $m.bytes }), "$($m.files)", $c.risk)
    }
    $wo = $null; if (Test-Path -LiteralPath $winOld) { Prog 96 'Scanning' 'Windows.old'; $wo = [long](Run-Native 'measure' @($winOld) 0).bytes }
    $di = New-Object IO.DriveInfo($sysDrive.Substring(0, 1))
    $res.extra.categories = $out
    $res.extra.disk = @{ drive = $sysDrive; free = [long]$di.AvailableFreeSpace; total = [long]$di.TotalSize }
    Add-Section 'Reclaimable space' @('Category', 'Size', 'Files', 'Risk') $rows
    Add-Verdict 'Recommended cleanup' 'info' ("About $(Fmt-Size $total) can be reclaimed by the pre-selected categories. Free space on $sysDrive now: $(Fmt-Size $di.AvailableFreeSpace).")
    if ($wo) { Add-Verdict 'Windows.old' 'info' ("The previous Windows installation uses $(Fmt-Size $wo). Remove it from Settings > System > Storage > Temporary files (Windows deletes it safely).") }
}
else {
    $sel = @($opts.categories)
    $di = New-Object IO.DriveInfo($sysDrive.Substring(0, 1)); $before = [long]$di.AvailableFreeSpace
    $rows = @(); $totalFreed = [long]0; $totalFail = [long]0; $i = 0; $n = [math]::Max(1, $sel.Count)
    foreach ($c in $cats) {
        if ($sel -notcontains $c.id) { continue }
        if (Test-Cancel) { break }
        Prog ($i * 100.0 / $n) 'Cleaning' $c.label; $i++
        $freed = [long]0; $files = [long]0; $failed = [long]0; $status = 'Cleaned'
        $running = @(); foreach ($sv in @($c.services | Where-Object { $_ })) { $s = Get-Service -Name $sv -ErrorAction SilentlyContinue; if ($s -and $s.Status -eq 'Running') { $running += $sv; Stop-Service -Name $sv -Force -ErrorAction SilentlyContinue } }
        if ($running.Count) { Start-Sleep -Milliseconds 600 }
        if ($c.special -eq 'recycle') {
            $paths = @(); foreach ($d in @(Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DriveType -eq 3 })) { $paths += ($d.DeviceID + '\$Recycle.Bin') }
            $pre = Run-Native 'measure' $paths 0; $freed = $pre.bytes; $files = $pre.files
            if (Get-Command Clear-RecycleBin -ErrorAction SilentlyContinue) { Clear-RecycleBin -Force -ErrorAction SilentlyContinue }
            else { foreach ($p in $paths) { cmd /c "rd /s /q `"$p`"" 2>$null | Out-Null } }
        }
        elseif ($c.special -eq 'dns') { ipconfig /flushdns 2>&1 | Out-Null; $status = 'Flushed' }
        elseif ($c.special -eq 'dism') {
            if ([Environment]::OSVersion.Version -ge [Version]'6.3') {
                $pr = Start-Process dism.exe -ArgumentList '/Online', '/Cleanup-Image', '/StartComponentCleanup', '/Quiet', '/NoRestart' -WindowStyle Hidden -PassThru
                while (-not $pr.HasExited) { if (Test-Cancel) { try { $pr.Kill() } catch {}; break }; Save; Start-Sleep -Milliseconds 700 }
            } else { $status = 'Not supported on this Windows' }
        }
        else {
            if ($c.paths) { $r = Run-Native 'delete' $c.paths $minAge; $freed = $r.bytes; $files = $r.files; $failed = $r.failed }
            foreach ($pat in @($c.files)) { if ($pat) { foreach ($f in @(Get-ChildItem -Path $pat -Force -ErrorAction SilentlyContinue)) { $len = $f.Length; Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue; if (-not (Test-Path -LiteralPath $f.FullName)) { $freed += $len; $files++ } else { $failed++ } } } }
        }
        foreach ($sv in $running) { Start-Service -Name $sv -ErrorAction SilentlyContinue }
        $totalFreed += $freed; $totalFail += $failed
        $rows += ,@($c.label, $(if ($c.special -eq 'dns' -or $c.special -eq 'dism') { '-' } else { Fmt-Size $freed }), "$files", "$failed", $status)
    }
    if ($opts.restartExplorer -and -not $script:cancelled) { Prog 98 'Restarting Explorer'; Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2; if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe } }
    Start-Sleep -Milliseconds 500
    $di2 = New-Object IO.DriveInfo($sysDrive.Substring(0, 1)); $after = [long]$di2.AvailableFreeSpace
    $delta = [math]::Max(0, $after - $before)
    Add-Section 'Cleanup results' @('Category', 'Freed', 'Files removed', 'In use (skipped)', 'Status') $rows
    Add-Verdict 'Space recovered' 'ok' ("Removed $(Fmt-Size $totalFreed) of files. Free space on $sysDrive went from $(Fmt-Size $before) to $(Fmt-Size $after) (+$(Fmt-Size $delta)).")
    if ($totalFail -gt 0) { Add-Verdict 'Files in use' 'info' "$totalFail file(s) were in use and were skipped. This is normal; they are removed on the next run after a restart." }
    $res.extra.freed = $totalFreed; $res.extra.before = $before; $res.extra.after = $after
}
'@
$tb_forensic = @'
$res.title = 'Forensic & Health Audit'
$days = 7

# ---------- 1) RECENT FILES ----------
Prog 8 'Recently opened files'
$rows = @()
try {
    $wsh = New-Object -ComObject WScript.Shell
    foreach ($f in @(Get-ChildItem -LiteralPath ([Environment]::GetFolderPath('Recent')) -Filter *.lnk -Force -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 40)) {
        $t = ''; try { $t = $wsh.CreateShortcut($f.FullName).TargetPath } catch {}
        if (-not $t) { $t = $f.BaseName }
        $rows += ,@($f.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss'), $t)
    }
} catch {}
if ($rows.Count) { Add-Section 'Recently opened files (40)' @('Opened', 'File') $rows }

# ---------- 2) RECYCLE BIN ----------
Prog 20 'Recycle Bin'
$del = @()
try {
    $shell = New-Object -ComObject Shell.Application; $bin = $shell.Namespace(10)
    foreach ($it in @($bin.Items())) {
        $dt = ($bin.GetDetailsOf($it, 2) -replace '[\u200e\u200f\u202a-\u202e]', '').Trim(); $d = [datetime]::MinValue
        [void][datetime]::TryParse($dt, [ref]$d)
        $del += [pscustomobject]@{ When = $d; Raw = $dt; Name = $it.Name; Path = $bin.GetDetailsOf($it, 1); Size = $bin.GetDetailsOf($it, 3) }
    }
} catch {}
if ($del.Count -eq 0) {
    foreach ($drv in @(Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DriveType -eq 3 })) {
        $rb = $drv.DeviceID + '\$Recycle.Bin'
        foreach ($f in @(Get-ChildItem -LiteralPath $rb -Recurse -Force -Filter '$I*' -ErrorAction SilentlyContinue)) {
            try {
                $b = [IO.File]::ReadAllBytes($f.FullName); if ($b.Length -lt 28) { continue }
                $ver = [BitConverter]::ToInt64($b, 0); $size = [BitConverter]::ToInt64($b, 8); $when = [datetime]::FromFileTime([BitConverter]::ToInt64($b, 16))
                if ($ver -eq 2) { $len = [BitConverter]::ToInt32($b, 24); $path = [Text.Encoding]::Unicode.GetString($b, 28, [math]::Max(0, [math]::Min(($len - 1) * 2, $b.Length - 28))) }
                else { $path = ([Text.Encoding]::Unicode.GetString($b, 24, $b.Length - 24)).TrimEnd([char]0) }
                $del += [pscustomobject]@{ When = $when; Raw = $when.ToString('yyyy-MM-dd HH:mm:ss'); Name = [IO.Path]::GetFileName($path); Path = $path; Size = (Fmt-Size $size) }
            } catch {}
        }
    }
}
$rows = @(); foreach ($d in @($del | Sort-Object When -Descending | Select-Object -First 40)) { $rows += ,@($d.Raw, (S $d.Name), (S $d.Path), (S $d.Size)) }
if ($rows.Count) { Add-Section 'Recently deleted files (Recycle Bin)' @('Deleted', 'Name', 'Original location', 'Size') $rows } else { Add-Verdict 'Recycle Bin' 'info' 'The Recycle Bin is empty or not readable.' }

# ---------- 3) HEALTH ----------
Prog 34 'System health'
$os = Safe-Cim 'Win32_OperatingSystem' | Select-Object -First 1
if ($os) { $boot = $os.LastBootUpTime; if ($boot -is [string]) { try { $boot = [Management.ManagementDateTimeConverter]::ToDateTime($boot) } catch {} }; $up = (Get-Date) - $boot
    if ($up.TotalDays -gt 30) { Add-Verdict 'Uptime' 'warn' ("{0} days since the last restart." -f [int]$up.TotalDays) } else { Add-Verdict 'Uptime' 'ok' ("{0}d {1}h since the last restart." -f [int]$up.TotalDays, $up.Hours) } }
$unhealthy = @()
if (Get-Command Get-PhysicalDisk -ErrorAction SilentlyContinue) { foreach ($d in @(Get-PhysicalDisk)) { if ("$($d.HealthStatus)" -ne 'Healthy') { $unhealthy += "$($d.FriendlyName): $($d.HealthStatus)" } } }
else { foreach ($d in @(Safe-Cim 'Win32_DiskDrive')) { if ("$($d.Status)" -ne 'OK') { $unhealthy += "$($d.Model): $($d.Status)" } } }
if ($unhealthy.Count) { Add-Verdict 'Disk health' 'bad' ($unhealthy -join ' | ') } else { Add-Verdict 'Disk health' 'ok' 'All disks report healthy.' }
$svcRows = @(); $svcBad = 0
foreach ($n in 'EventLog', 'RpcSs', 'DcomLaunch', 'PlugPlay', 'Power', 'wuauserv', 'WinDefend', 'mpssvc', 'Winmgmt') {
    $s = Get-Service -Name $n -ErrorAction SilentlyContinue; if ($s) { $svcRows += ,@($s.DisplayName, $n, "$($s.Status)", "$($s.StartType)"); if ("$($s.Status)" -ne 'Running' -and "$($s.StartType)" -eq 'Automatic' -and $n -ne 'wuauserv') { $svcBad++ } }
}
if ($svcRows.Count) { Add-Section 'Key services' @('Service', 'Name', 'Status', 'Startup') $svcRows }
if ($svcBad) { Add-Verdict 'Key services' 'warn' "$svcBad automatic service(s) are not running." }

# ---------- 4) EVENTS ----------
Prog 46 'Critical events'
$rows = @()
try { foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Level = 1, 2; StartTime = (Get-Date).AddHours(-24) } -MaxEvents 40 -ErrorAction Stop)) { $rows += ,@($e.TimeCreated.ToString('MM-dd HH:mm'), (S $e.ProviderName), "$($e.Id)", (Trunc $e.Message 130)) } } catch {}
if ($rows.Count) { Add-Section 'Critical / error events (last 24 h)' @('Time', 'Source', 'ID', 'Message') $rows; Add-Verdict 'System events (24 h)' 'warn' "$($rows.Count) error events in the last 24 hours." } else { Add-Verdict 'System events (24 h)' 'ok' 'No critical or error events in the last 24 hours.' }
$rows = @()
try { foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 41, 6008, 1001; StartTime = (Get-Date).AddDays(-30) } -MaxEvents 30 -ErrorAction Stop)) { $kind = switch ($e.Id) { 41 { 'Unexpected restart' } 6008 { 'Unexpected shutdown' } 1001 { 'Blue screen report' } default { "$($e.Id)" } }; $rows += ,@($e.TimeCreated.ToString('yyyy-MM-dd HH:mm'), $kind, (Trunc $e.Message 110)) } } catch {}
if ($rows.Count) { Add-Section 'Crashes and unexpected shutdowns (30 days)' @('Time', 'Type', 'Details') $rows; Add-Verdict 'Crashes (30 days)' 'warn' "$($rows.Count) crash / unexpected shutdown event(s)." } else { Add-Verdict 'Crashes (30 days)' 'ok' 'No crashes or unexpected shutdowns in 30 days.' }
$rows = @()
try { foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Id = 1000; StartTime = (Get-Date).AddDays(-$days) } -MaxEvents 200 -ErrorAction Stop | Group-Object { $_.Properties[0].Value } | Sort-Object Count -Descending | Select-Object -First 8)) { $rows += ,@("$($e.Count)", (S $e.Name)) } } catch {}
if ($rows.Count) { Add-Section 'Applications that crashed most (7 days)' @('Crashes', 'Application') $rows }

# ---------- 5) LOGONS ----------
Prog 60 'Sign-in activity'
$rows = @()
try {
    $skip = '^(SYSTEM|LOCAL SERVICE|NETWORK SERVICE|ANONYMOUS LOGON|DWM-\d+|UMFD-\d+)$'
    foreach ($e in @(Get-WinEvent -FilterHashtable @{ LogName = 'Security'; Id = 4624; StartTime = (Get-Date).AddDays(-$days) } -MaxEvents 600 -ErrorAction Stop)) {
        $u = "$($e.Properties[5].Value)"; $t = [int]$e.Properties[8].Value
        if ($u -match $skip -or $u.EndsWith('$') -or @(2, 7, 10, 11) -notcontains $t) { continue }
        $tn = switch ($t) { 2 { 'Interactive' } 7 { 'Unlock' } 10 { 'Remote (RDP)' } 11 { 'Cached' } }
        $rows += ,@($e.TimeCreated.ToString('yyyy-MM-dd HH:mm'), $u, $tn, (S $e.Properties[18].Value))
        if ($rows.Count -ge 40) { break }
    }
} catch {}
if ($rows.Count) { Add-Section 'Sign-ins (last 7 days)' @('Time', 'User', 'Type', 'From') $rows; $rdp = @($rows | Where-Object { $_[2] -like 'Remote*' }).Count; if ($rdp) { Add-Verdict 'Remote sign-ins' 'warn' "$rdp remote desktop sign-in(s) in the last 7 days. Verify they were yours." } }

# ---------- 6) USERS ----------
Prog 70 'Accounts'
$rows = @(); $admins = @()
try { foreach ($m in @(([ADSI]'WinNT://./Administrators,group').psbase.Invoke('Members'))) { $admins += $m.GetType().InvokeMember('Name', 'GetProperty', $null, $m, $null) } } catch {}
foreach ($u in @(Safe-Cim 'Win32_UserAccount' | Where-Object { $_.LocalAccount })) { $rows += ,@($u.Name, $(if ($u.Disabled) { 'Disabled' } else { 'Enabled' }), $(if ($admins -contains $u.Name) { 'Administrator' } else { 'Standard' }), $(if ($u.PasswordRequired) { 'Yes' } else { 'NO' })) }
if ($rows.Count) { Add-Section 'Local accounts' @('Account', 'State', 'Role', 'Password required') $rows
    $noPw = @($rows | Where-Object { $_[1] -eq 'Enabled' -and $_[3] -eq 'NO' }).Count; if ($noPw) { Add-Verdict 'Accounts' 'warn' "$noPw enabled account(s) do not require a password." } else { Add-Verdict 'Accounts' 'ok' "$($rows.Count) local account(s) reviewed." } }

# ---------- 7) USB ----------
Prog 78 'USB storage history'
$rows = @()
try { foreach ($k in @(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Enum\USBSTOR' -ErrorAction Stop)) { foreach ($i in @(Get-ChildItem $k.PSPath)) { $p = Get-ItemProperty $i.PSPath; $rows += ,@((S $p.FriendlyName), (S $i.PSChildName), (S $k.PSChildName)) } } } catch {}
if ($rows.Count) { Add-Section 'USB storage devices ever connected' @('Device', 'Serial', 'ID') ($rows | Select-Object -First 40); Add-Verdict 'USB history' 'info' "$($rows.Count) USB storage device(s) have been connected to this PC." }

# ---------- 8) INSTALLS & STARTUP ----------
Prog 86 'Installed software and startup'
$rows = @(); $limit = (Get-Date).AddDays(-60)
foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall') {
    foreach ($k in @(Get-ChildItem $root -ErrorAction SilentlyContinue)) { $p = Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue; if ($p.DisplayName -and $p.InstallDate -match '^\d{8}$') { $d = [datetime]::MinValue; if ([datetime]::TryParseExact($p.InstallDate, 'yyyyMMdd', $null, 'None', [ref]$d) -and $d -ge $limit) { $rows += ,@($d.ToString('yyyy-MM-dd'), $p.DisplayName, (S $p.DisplayVersion), (S $p.Publisher)) } } }
}
if ($rows.Count) { Add-Section 'Software installed in the last 60 days' @('Installed', 'Name', 'Version', 'Publisher') ($rows | Sort-Object { $_[0] } -Descending | Select-Object -First 40) }
$rows = @()
foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run') {
    $p = Get-ItemProperty $root -ErrorAction SilentlyContinue; if ($p) { foreach ($n in $p.PSObject.Properties | Where-Object { $_.Name -notmatch '^PS' }) { $rows += ,@($root.Replace('HKLM:\SOFTWARE\', 'HKLM\').Replace('HKCU:\SOFTWARE\', 'HKCU\').Replace('Microsoft\Windows\CurrentVersion\', ''), $n.Name, (Trunc "$($n.Value)" 120)) } }
}
foreach ($sf in "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs\StartUp") { foreach ($f in @(Get-ChildItem -LiteralPath $sf -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'desktop.ini' })) { $rows += ,@('Startup folder', $f.Name, $f.FullName) } }
if ($rows.Count) { Add-Section 'Startup programs' @('Location', 'Name', 'Command') $rows; if ($rows.Count -gt 15) { Add-Verdict 'Startup programs' 'warn' "$($rows.Count) programs start with Windows. Disable unneeded ones to speed up boot." } else { Add-Verdict 'Startup programs' 'ok' "$($rows.Count) programs start with Windows." } }

# ---------- 9) DEFENDER (runs in a background job with a hard timeout so it can never hang the audit) ----------
Prog 94 'Antivirus'
$defData = $null
try {
    $dj = Start-Job -ScriptBlock {
        $o = @{ ok = $false; rt = $false; age = 0; threats = @() }
        try {
            if (Get-Command Get-MpComputerStatus -ErrorAction SilentlyContinue) {
                $mp = Get-MpComputerStatus -ErrorAction Stop
                $o.ok = $true; $o.rt = [bool]$mp.RealTimeProtectionEnabled; $o.age = [int]$mp.AntivirusSignatureAge
                $o.threats = @(Get-MpThreatDetection -ErrorAction SilentlyContinue | Sort-Object InitialDetectionTime -Descending | Select-Object -First 15 | ForEach-Object {
                    @{ when = ([datetime]$_.InitialDetectionTime).ToString('yyyy-MM-dd HH:mm'); id = "$($_.ThreatID)"; res = (("$(@($_.Resources) | Select-Object -First 1)") -replace '\s+', ' ') } })
            }
        } catch {}
        return $o
    }
    if (Wait-Job -Job $dj -Timeout 25) { $defData = Receive-Job -Job $dj } else { Stop-Job -Job $dj -ErrorAction SilentlyContinue }
    Remove-Job -Job $dj -Force -ErrorAction SilentlyContinue
} catch {}
if ($defData -and $defData.ok) {
    if (-not $defData.rt) { Add-Verdict 'Microsoft Defender' 'warn' 'Real-time protection is OFF (another antivirus may be active).' }
    elseif ($defData.age -gt 7) { Add-Verdict 'Microsoft Defender' 'warn' "Signatures are $($defData.age) days old." }
    else { Add-Verdict 'Microsoft Defender' 'ok' "Real-time protection is on, signatures updated $($defData.age) day(s) ago." }
    $rows = @(); foreach ($t in @($defData.threats)) { $rows += ,@("$($t.when)", "$($t.id)", (Trunc "$($t.res)" 110)) }
    if ($rows.Count) { Add-Section 'Threat detections' @('Detected', 'Threat ID', 'Resource') $rows; Add-Verdict 'Threat detections' 'warn' "$($rows.Count) detection(s) on record." }
} else { Add-Verdict 'Microsoft Defender' 'info' 'Defender status was not available (another antivirus may be managing this PC, or the query timed out).' }
'@
$tb_organizer = @'
$res.title = 'File Organizer'
$action = [string]$opts.action
$orgDir = Join-Path $dataDir 'organizer'; [void][IO.Directory]::CreateDirectory($orgDir)
$catMap = [ordered]@{
    'Documents' = '.doc .docx .pdf .txt .rtf .odt .ods .odp .xls .xlsx .ppt .pptx .csv .epub .mobi .pages .numbers .key'
    'Images'    = '.jpg .jpeg .png .gif .bmp .tif .tiff .webp .svg .ico .heic .heif .raw .cr2 .nef .psd .ai .eps'
    'Videos'    = '.mp4 .avi .mkv .mov .wmv .flv .webm .m4v .mpg .mpeg .3gp .ts .vob'
    'Audio'     = '.mp3 .wav .flac .aac .ogg .wma .m4a .opus .aiff .mid'
    'Archives'  = '.zip .rar .7z .tar .gz .bz2 .xz .iso .img .cab .vhd .vhdx'
    'Installers' = '.exe .msi .msix .appx .appxbundle .apk .dmg .pkg'
    'Code'      = '.py .js .html .htm .css .php .java .c .cpp .h .cs .rb .go .rs .json .xml .yml .yaml .sql .sh .ps1 .bat .cmd .jsx .tsx .vue .md .ini .cfg .conf .log'
    'Fonts'     = '.ttf .otf .woff .woff2 .eot'
}
$extCat = @{}; foreach ($k in $catMap.Keys) { foreach ($e in $catMap[$k].Split(' ')) { $extCat[$e] = $k } }
$partial = @('.crdownload', '.part', '.tmp', '.download', '.opdownload', '.partial', '.!ut')
function Get-Category([string]$ext) { $e = "$ext".ToLower(); if ($extCat.ContainsKey($e)) { return $extCat[$e] }; return 'Other' }

function Build-Plan {
    $folder = ([string]$opts.folder).Trim().TrimEnd('\', '/')
    if (-not $folder -or -not (Test-Path -LiteralPath $folder -PathType Container)) { throw 'The selected folder does not exist.' }
    $full = [IO.Path]::GetFullPath($folder)
    if ($full -match '^[A-Za-z]:\\?$' -or $full -eq '/') { throw 'A drive root cannot be organized. Pick a sub-folder.' }
    $sysRoot = [string]$env:SystemRoot
    if ($sysRoot -and $full.StartsWith($sysRoot, [StringComparison]::OrdinalIgnoreCase)) { throw 'System folders cannot be organized.' }
    foreach ($pf in $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData) { if ($pf -and $full.StartsWith($pf, [StringComparison]::OrdinalIgnoreCase)) { throw 'Program folders cannot be organized.' } }
    if ($env:USERPROFILE -and $full.TrimEnd('\') -eq $env:USERPROFILE.TrimEnd('\')) { throw 'Your whole profile folder cannot be organized. Pick Downloads, Desktop, Documents...' }
    $style = [string]$opts.style; $minAge = [int]$opts.minAgeMinutes; $now = Get-Date
    $catNames = @($catMap.Keys) + 'Other'
    if ($opts.recurse) { $files = @(Get-ChildItem -LiteralPath $full -File -Recurse -Force -ErrorAction SilentlyContinue) } else { $files = @(Get-ChildItem -LiteralPath $full -File -Force -ErrorAction SilentlyContinue) }
    $plan = New-Object System.Collections.ArrayList
    foreach ($f in $files) {
        if ($f.Attributes -band ([IO.FileAttributes]::Hidden -bor [IO.FileAttributes]::System)) { continue }
        if ($f.Name -match '^(desktop\.ini|thumbs\.db|\.DS_Store)$') { continue }
        if ($partial -contains $f.Extension.ToLower()) { continue }
        if ($minAge -gt 0 -and ($now - $f.LastWriteTime).TotalMinutes -lt $minAge) { continue }
        $rel = $f.DirectoryName.Substring($full.Length).TrimStart('\', '/')
        if ($rel) { $top = $rel.Split('\', '/')[0]; if ($catNames -contains $top) { continue } }
        $cat = Get-Category $f.Extension
        $dest = Join-Path $full $cat
        if ($style -eq 'year') { $dest = Join-Path $dest $f.LastWriteTime.ToString('yyyy') } elseif ($style -eq 'month') { $dest = Join-Path (Join-Path $dest $f.LastWriteTime.ToString('yyyy')) $f.LastWriteTime.ToString('MM') }
        if ($f.DirectoryName.TrimEnd('\', '/') -eq $dest.TrimEnd('\', '/')) { continue }
        [void]$plan.Add([pscustomobject]@{ Src = $f.FullName; Name = $f.Name; Cat = $cat; Size = [long]$f.Length; Dest = $dest })
    }
    return @{ folder = $full; plan = $plan }
}

if ($action -eq 'plan') {
    Prog 30 'Scanning files'
    $p = Build-Plan; $plan = $p.plan
    if ($plan.Count -eq 0) { Add-Verdict 'Nothing to organize' 'info' 'No eligible files were found in this folder.'; $res.extra.total = 0 }
    else {
        $rows = @(); $cats = @()
        foreach ($g in ($plan | Group-Object Cat | Sort-Object Name)) { $b = ($g.Group | Measure-Object Size -Sum).Sum; $rows += ,@($g.Name, "$($g.Count)", (Fmt-Size $b)); $cats += @{ name = $g.Name; count = $g.Count; bytes = [long]$b } }
        Add-Section 'Preview: files per category' @('Category', 'Files', 'Size') $rows
        $sample = @(); foreach ($x in ($plan | Select-Object -First 40)) { $sample += ,@($x.Name, $x.Cat, (Fmt-Size $x.Size)) }
        Add-Section 'Sample (first 40 files)' @('File', 'Goes to', 'Size') $sample
        $res.extra.total = $plan.Count; $res.extra.bytes = [long](($plan | Measure-Object Size -Sum).Sum); $res.extra.categories = $cats; $res.extra.folder = $p.folder
        Add-Verdict 'Ready to organize' 'ok' ("$($plan.Count) file(s) ($(Fmt-Size $res.extra.bytes)) in $($p.folder) will be moved into $($cats.Count) categor$(if ($cats.Count -eq 1) { 'y' } else { 'ies' }). Nothing is deleted and an undo log is saved.")
    }
}
elseif ($action -eq 'run') {
    Prog 2 'Scanning files'
    $p = Build-Plan; $plan = $p.plan; $total = $plan.Count
    if ($total -eq 0) { Add-Verdict 'Nothing to organize' 'info' 'No eligible files were found.' }
    else {
        $log = New-Object System.Collections.ArrayList; $failed = New-Object System.Collections.ArrayList; $made = @{}; $i = 0
        foreach ($x in $plan) {
            $i++
            if (($i % 15) -eq 0 -or $i -eq $total) { if (Test-Cancel) { break }; Prog ($i * 100.0 / $total) 'Moving files' "$i / $total  $($x.Name)" }
            try {
                if (-not (Test-Path -LiteralPath $x.Dest)) { [void][IO.Directory]::CreateDirectory($x.Dest); $made[$x.Dest] = 1 }
                $base = [IO.Path]::GetFileNameWithoutExtension($x.Name); $ext = [IO.Path]::GetExtension($x.Name); $cand = Join-Path $x.Dest $x.Name; $n = 1
                while ([IO.File]::Exists($cand)) { $cand = Join-Path $x.Dest ("{0}_{1}{2}" -f $base, $n, $ext); $n++ }
                [IO.File]::Move($x.Src, $cand)
                [void]$log.Add(@{ from = $x.Src; to = $cand; cat = $x.Cat; size = $x.Size })
            } catch { [void]$failed.Add("$($x.Name): $($_.Exception.Message)") }
        }
        $id = Get-Date -Format 'yyyyMMdd-HHmmss'
        $doc = @{ id = $id; folder = $p.folder; created = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); count = $log.Count; dirs = @($made.Keys); items = $log }
        [IO.File]::WriteAllText((Join-Path $orgDir "move-$id.json"), (ConvertTo-Json -InputObject $doc -Depth 5 -Compress), (New-Object Text.UTF8Encoding($false)))
        [IO.File]::WriteAllText((Join-Path $orgDir "move-$id.meta.json"), (ConvertTo-Json -InputObject @{ id = $id; folder = $p.folder; created = $doc.created; count = $log.Count } -Compress), (New-Object Text.UTF8Encoding($false)))
        $rows = @(); foreach ($g in ($log | Group-Object { $_.cat } | Sort-Object Name)) { $rows += ,@($g.Name, "$($g.Count)", (Fmt-Size (($g.Group | ForEach-Object { $_.size } | Measure-Object -Sum).Sum))) }
        if ($rows.Count) { Add-Section 'Files moved' @('Category', 'Files', 'Size') $rows }
        if ($failed.Count) { $fr = @(); foreach ($f in ($failed | Select-Object -First 30)) { $fr += ,@($f) }; Add-Section 'Files that could not be moved' @('Details') $fr }
        Add-Verdict 'Organized' $(if ($failed.Count) { 'warn' } else { 'ok' }) "Moved $($log.Count) of $total file(s). $($failed.Count) failed. Use Undo to put everything back."
        $res.extra.logId = $id; $res.extra.moved = $log.Count; $res.extra.failed = $failed.Count
        $csv = @(); foreach ($e in ($log | Select-Object -First 5000)) { $csv += ,@($e.from, $e.to, $e.cat) }; $res.extra.csv = @{ cols = @('Original path', 'New path', 'Category'); rows = $csv }
    }
}
elseif ($action -eq 'undo') {
    $id = [string]$opts.logId
    if ($id -notmatch '^[0-9\-]+$') { throw 'Invalid log id.' }
    $lf = Join-Path $orgDir "move-$id.json"
    if (-not (Test-Path -LiteralPath $lf)) { throw 'The undo log was not found.' }
    $doc = Get-Content -LiteralPath $lf -Raw -Encoding UTF8 | ConvertFrom-Json
    $items = @($doc.items); [array]::Reverse($items); $ok = 0; $skip = 0; $i = 0
    foreach ($e in $items) {
        $i++; if (($i % 15) -eq 0 -or $i -eq $items.Count) { if (Test-Cancel) { break }; Prog ($i * 100.0 / [math]::Max(1, $items.Count)) 'Restoring files' "$i / $($items.Count)" }
        try {
            if ([IO.File]::Exists($e.to) -and -not [IO.File]::Exists($e.from)) { [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($e.from)); [IO.File]::Move($e.to, $e.from); $ok++ } else { $skip++ }
        } catch { $skip++ }
    }
    foreach ($d in @($doc.dirs) | Sort-Object Length -Descending) { try { if ((Test-Path -LiteralPath $d) -and -not (Get-ChildItem -LiteralPath $d -Force)) { Remove-Item -LiteralPath $d -Force } } catch {} }
    foreach ($d in @($doc.dirs)) { try { $par = Split-Path $d -Parent; if ($par -and (Test-Path -LiteralPath $par) -and ($par -ne $doc.folder) -and -not (Get-ChildItem -LiteralPath $par -Force)) { Remove-Item -LiteralPath $par -Force } } catch {} }
    if (-not $script:cancelled) { Move-Item -LiteralPath $lf -Destination ($lf + '.undone') -Force; $mf = Join-Path $orgDir "move-$id.meta.json"; if (Test-Path -LiteralPath $mf) { Move-Item -LiteralPath $mf -Destination ($mf + '.undone') -Force } }
    Add-Verdict 'Undo' $(if ($skip) { 'warn' } else { 'ok' }) "Restored $ok file(s). $skip file(s) were skipped because they were moved, renamed or already restored."
    $res.extra.restored = $ok
}
else { throw 'Unknown action.' }
'@
$tb_netreset = @'
$res.title = 'Network Reset'
$steps = @($opts.steps)
if ([string]$opts.mode -eq 'visits') {
    $res.title = 'Site Visits Report'
    $bases = @('pornhub.com','xvideos.com','xnxx.com','xhamster.com','redtube.com','youporn.com','spankbang.com','porn.com','eporner.com','tube8.com','brazzers.com','chaturbate.com','stripchat.com','onlyfans.com','beeg.com','tnaflix.com','motherless.com','sex.com','xxx.com','thumbzilla.com','hqporner.com','pornhd.com','nuvid.com','bongacams.com','cam4.com','livejasmin.com','fapello.com','rule34.xxx','hentaihaven.xxx','nhentai.net')
    $cs2 = @"
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
public static class JxSql {
  [DllImport("winsqlite3.dll", CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_open_v2(byte[] f, out IntPtr db, int flags, IntPtr vfs);
  [DllImport("winsqlite3.dll", CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_prepare_v2(IntPtr db, byte[] sql, int n, out IntPtr st, IntPtr tail);
  [DllImport("winsqlite3.dll", CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_step(IntPtr st);
  [DllImport("winsqlite3.dll", CallingConvention=CallingConvention.Cdecl)] static extern IntPtr sqlite3_column_text(IntPtr st, int i);
  [DllImport("winsqlite3.dll", CallingConvention=CallingConvention.Cdecl)] static extern long sqlite3_column_int64(IntPtr st, int i);
  [DllImport("winsqlite3.dll", CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_finalize(IntPtr st);
  [DllImport("winsqlite3.dll", CallingConvention=CallingConvention.Cdecl)] static extern int sqlite3_close(IntPtr db);
  static string Txt(IntPtr p) { if (p == IntPtr.Zero) return ""; int n = 0; while (n < 4096 && Marshal.ReadByte(p, n) != 0) n++; byte[] b = new byte[n]; Marshal.Copy(p, b, 0, n); return Encoding.UTF8.GetString(b); }
  public static Dictionary<string, long[]> Scan(string file, string sql, string[] bases) {
    Dictionary<string, long[]> res = new Dictionary<string, long[]>(); IntPtr db; IntPtr st;
    if (sqlite3_open_v2(Encoding.UTF8.GetBytes(file + "\0"), out db, 2, IntPtr.Zero) != 0) { return null; }
    try {
      if (sqlite3_prepare_v2(db, Encoding.UTF8.GetBytes(sql + "\0"), -1, out st, IntPtr.Zero) != 0) return null;
      try {
        while (sqlite3_step(st) == 100) {
          string url = Txt(sqlite3_column_text(st, 0));
          int s = url.IndexOf("://"); if (s < 0) continue; s += 3;
          int e = url.IndexOfAny(new char[] { '/', ':', '?', '#' }, s);
          string host = (e < 0 ? url.Substring(s) : url.Substring(s, e - s)).ToLowerInvariant();
          foreach (string b in bases) {
            if (host == b || host.EndsWith("." + b)) {
              long[] v; if (!res.TryGetValue(b, out v)) { v = new long[3]; res[b] = v; }
              v[0]++; v[1] += sqlite3_column_int64(st, 1); long t = sqlite3_column_int64(st, 2); if (t > v[2]) v[2] = t; break;
            }
          }
        }
      } finally { sqlite3_finalize(st); }
    } finally { sqlite3_close(db); }
    return res;
  }
}
"@
    $useSql = $true
    try { if (-not ('JxSql' -as [type])) { Add-Type -TypeDefinition $cs2 -Language CSharp } } catch { $useSql = $false }
    function Copy-Shared([string]$src, [string]$dst) {
        $in = $null; $out = $null
        try { $in = [IO.File]::Open($src, 'Open', 'Read', 'ReadWrite,Delete'); $out = [IO.File]::Create($dst); $in.CopyTo($out); return $true } catch { return $false } finally { if ($in) { $in.Dispose() }; if ($out) { $out.Dispose() } }
    }
    function Conv-Time([long]$t, [string]$kind) {
        if ($t -le 0) { return '-' }
        try { if ($kind -eq 'chromium') { return [DateTime]::FromFileTimeUtc($t * 10).ToLocalTime().ToString('yyyy-MM-dd HH:mm') } else { return ([DateTime]'1970-01-01').AddTicks($t * 10).ToLocalTime().ToString('yyyy-MM-dd HH:mm') } } catch { return '-' }
    }
    Prog 5 'Locating browser history'
    $skip = @('Public', 'Default', 'Default User', 'All Users', 'Default.migrated')
    $chromiumRoots = [ordered]@{ 'Chrome' = 'AppData\Local\Google\Chrome\User Data'; 'Edge' = 'AppData\Local\Microsoft\Edge\User Data'; 'Brave' = 'AppData\Local\BraveSoftware\Brave-Browser\User Data'; 'Vivaldi' = 'AppData\Local\Vivaldi\User Data'; 'Opera' = 'AppData\Roaming\Opera Software\Opera Stable'; 'Opera GX' = 'AppData\Roaming\Opera Software\Opera GX Stable' }
    $srcs = @()
    foreach ($u in @(Get-ChildItem -LiteralPath "$env:SystemDrive\Users" -Directory -ErrorAction SilentlyContinue | Where-Object { $skip -notcontains $_.Name })) {
        foreach ($b in $chromiumRoots.Keys) {
            $root = Join-Path $u.FullName $chromiumRoots[$b]
            if (-not (Test-Path -LiteralPath $root)) { continue }
            $files = @(); $f0 = Join-Path $root 'History'; if (Test-Path -LiteralPath $f0) { $files += $f0 }
            foreach ($d in @(Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -eq 'Default' -or $_.Name -like 'Profile *' })) { $f = Join-Path $d.FullName 'History'; if (Test-Path -LiteralPath $f) { $files += $f } }
            foreach ($f in $files) { $srcs += ,@($u.Name, $b, $f, 'chromium') }
        }
        $ffRoot = Join-Path $u.FullName 'AppData\Roaming\Mozilla\Firefox\Profiles'
        if (Test-Path -LiteralPath $ffRoot) { foreach ($d in @(Get-ChildItem -LiteralPath $ffRoot -Directory -ErrorAction SilentlyContinue)) { $f = Join-Path $d.FullName 'places.sqlite'; if (Test-Path -LiteralPath $f) { $srcs += ,@($u.Name, 'Firefox', $f, 'firefox') } } }
    }
    $tmpDir = Join-Path $env:TEMP ('jx_vs_' + [guid]::NewGuid().ToString('N')); [void](New-Item -ItemType Directory -Path $tmpDir -Force)
    $agg = @{}; $cov = @(); $i = 0; $n = [math]::Max(1, $srcs.Count)
    foreach ($sr in $srcs) {
        if (Test-Cancel) { break }
        Prog (10 + 70.0 * $i / $n) 'Reading browser history' "$($sr[0]) - $($sr[1])"; $i++
        $tmp = Join-Path $tmpDir ("h$i.db"); $status = 'Read'; $found = @{}
        if (-not (Copy-Shared $sr[2] $tmp)) { $status = 'Could not read (locked or no access)' }
        else {
            if ($sr[3] -eq 'firefox') { [void](Copy-Shared ($sr[2] + '-wal') ($tmp + '-wal')) }
            $q = $(if ($sr[3] -eq 'chromium') { 'SELECT url, visit_count, last_visit_time FROM urls' } else { 'SELECT url, visit_count, last_visit_date FROM moz_places' })
            $r = $null
            if ($useSql) { try { $r = [JxSql]::Scan($tmp, $q, [string[]]$bases) } catch { $r = $null } }
            if ($null -ne $r) { foreach ($k in $r.Keys) { $found[$k] = @($r[$k][0], $r[$k][1], (Conv-Time $r[$k][2] $sr[3])) } }
            else {
                $status = 'Read (basic scan)'
                try { $txt = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($tmp)).ToLower(); foreach ($bb in $bases) { if ($txt.Contains($bb)) { $found[$bb] = @('?', '?', '-') } } } catch { $status = 'Could not read' }
            }
        }
        foreach ($k in $found.Keys) {
            $key = "$($sr[0])|$($sr[1])|$k"; $v = $found[$k]
            if ($agg.ContainsKey($key)) { $o = $agg[$key]; if ($v[0] -ne '?' -and $o[3] -ne '?') { $o[3] = [int]$o[3] + [int]$v[0]; $o[4] = [int]$o[4] + [int]$v[1] }; if ($v[2] -gt $o[5]) { $o[5] = $v[2] } }
            else { $agg[$key] = @($sr[0], $sr[1], $k, $v[0], $v[1], $v[2]) }
        }
        $cov += ,@($sr[0], $sr[1], (Split-Path (Split-Path $sr[2]) -Leaf), $status)
        Remove-Item -LiteralPath $tmp, ($tmp + '-wal') -Force -ErrorAction SilentlyContinue
    }
    Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue
    Prog 85 'Reading DNS cache'
    $dnsRows = @()
    try {
        foreach ($e in @(Get-DnsClientCache -ErrorAction Stop)) {
            $nm = ([string]$e.Entry).ToLower()
            foreach ($b in $bases) { if ($nm -eq $b -or $nm.EndsWith('.' + $b)) { $dnsRows += ,@($b, $nm); break } }
        }
    } catch {}
    $rows = @($agg.Values | Sort-Object @{ Expression = { $_[5] }; Descending = $true } | ForEach-Object { , @($_[0], $_[1], $_[2], "$($_[3])", "$($_[4])", $_[5]) })
    $dnsRows = @($dnsRows | Sort-Object { $_[1] } -Unique | ForEach-Object { , @($_[0], $_[1]) })
    if ($rows.Count) { Add-Section 'Visited websites (browser history)' @('User', 'Browser', 'Website', 'Pages', 'Visits', 'Last visit') $rows 'Only the domain, number of pages / visits and the last visit time are reported. Full URLs are not included.' }
    if ($dnsRows.Count) { Add-Section 'Recent DNS lookups (this session)' @('Website', 'Host looked up') $dnsRows 'Names recently resolved by this PC (cleared by restart or ipconfig /flushdns).' }
    if ($cov.Count) { Add-Section 'Scan coverage' @('User', 'Browser', 'Profile', 'Status') $cov }
    else { Add-Section 'Scan coverage' @('Result') @(,@('No supported browser history was found on this PC.')) }
    if ($rows.Count) { Add-Verdict 'Site visits' 'bad' "Visits to restricted websites were found: $($rows.Count) entries across $(@($rows | ForEach-Object { $_[0] } | Sort-Object -Unique).Count) user(s)." }
    elseif ($dnsRows.Count) { Add-Verdict 'Site visits' 'warn' 'No visits in the browser history, but restricted websites were looked up recently (DNS cache).' }
    elseif ($cov.Count) { Add-Verdict 'Site visits' 'ok' 'No visits to the listed websites were found in the scanned browser history or DNS cache.' }
    else { Add-Verdict 'Site visits' 'warn' 'No browser history was found, so nothing could be checked.' }
    Add-Verdict 'Limitations' 'warn' 'Private / incognito browsing, cleared history and other devices are not covered, so a clean result is not proof that no visits happened.'
} else {
function Test-Net {
    $r = @{ gateway = $false; internet = $false; dns = $false; gw = '' }
    $cfg = @(Safe-Cim 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled -and $_.DefaultIPGateway })
    if ($cfg.Count) { $r.gw = [string]$cfg[0].DefaultIPGateway[0] }
    $ping = New-Object Net.NetworkInformation.Ping
    try { if ($r.gw) { $r.gateway = ($ping.Send($r.gw, 1500).Status -eq 'Success') } } catch {}
    try { $r.internet = ($ping.Send('1.1.1.1', 2000).Status -eq 'Success') } catch {}
    try { $a = [Net.Dns]::GetHostAddresses('www.microsoft.com'); $r.dns = ($a.Count -gt 0) } catch {}
    return $r
}
function YN($b) { if ($b) { 'OK' } else { 'FAIL' } }
function Run-Step([string]$label, [string]$exe, [string[]]$arguments) {
    $o = ''
    try { $o = (& $exe @arguments 2>&1 | Out-String) } catch { $o = $_.Exception.Message }
    $o = ($o -replace '\s+', ' ').Trim(); if ($o.Length -gt 220) { $o = $o.Substring(0, 220) + '...' }
    $script:rows += ,@($label, (S $o)); Log $label
}
Prog 5 'Testing connection'
$before = Test-Net
$arows = @(); foreach ($n in @(Safe-Cim 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled })) { $arows += ,@((S $n.Description), (S ($n.IPAddress | Select-Object -First 1)), $(if ($n.DHCPEnabled) { 'DHCP' } else { 'Static' }), (S ($n.DNSServerSearchOrder -join ', '))) }
if ($arows.Count) { Add-Section 'Adapters before reset' @('Adapter', 'IP', 'Mode', 'DNS') $arows }
$script:rows = @(); $i = 0; $n = [math]::Max(1, $steps.Count)
foreach ($s in $steps) {
    if (Test-Cancel) { break }
    Prog (10 + 75.0 * $i / $n) 'Resetting network' "$s"; $i++
    switch ($s) {
        'winsock'  { Run-Step 'Reset Winsock catalog' 'netsh.exe' @('winsock', 'reset') }
        'ip'       { Run-Step 'Reset TCP/IP stack' 'netsh.exe' @('int', 'ip', 'reset') }
        'release'  {
            $dhcp = @(Safe-Cim 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled -and $_.DHCPEnabled })
            if ($dhcp.Count) { Run-Step 'Release DHCP lease' 'ipconfig.exe' @('/release'); Run-Step 'Renew DHCP lease' 'ipconfig.exe' @('/renew') } else { $script:rows += ,@('Release / renew DHCP', 'Skipped: all adapters use a static IP.') }
        }
        'flushdns' { Run-Step 'Flush DNS cache' 'ipconfig.exe' @('/flushdns') }
        'regdns'   { Run-Step 'Re-register DNS names' 'ipconfig.exe' @('/registerdns') }
        'arp'      { Run-Step 'Clear ARP cache' 'netsh.exe' @('interface', 'ip', 'delete', 'arpcache') }
        'proxy'    { Run-Step 'Reset WinHTTP proxy' 'netsh.exe' @('winhttp', 'reset', 'proxy') }
        'adapters' {
            foreach ($a in @(Safe-Cim 'Win32_NetworkAdapter' | Where-Object { $_.NetConnectionStatus -eq 2 -and $_.PhysicalAdapter -and $_.NetConnectionID })) {
                Run-Step "Restart adapter '$($a.NetConnectionID)'" 'netsh.exe' @('interface', 'set', 'interface', "name=$($a.NetConnectionID)", 'admin=disabled')
                Start-Sleep -Seconds 2
                & netsh.exe interface set interface "name=$($a.NetConnectionID)" admin=enabled 2>&1 | Out-Null
            }
            Start-Sleep -Seconds 4
        }
    }
}
Prog 90 'Testing connection'; Start-Sleep -Seconds 2
$after = Test-Net
Add-Section 'Steps executed' @('Step', 'Result') $script:rows
Add-Section 'Connectivity test' @('Check', 'Before', 'After') @(@('Default gateway ' + $after.gw, (YN $before.gateway), (YN $after.gateway)), @('Internet (1.1.1.1)', (YN $before.internet), (YN $after.internet)), @('DNS resolution', (YN $before.dns), (YN $after.dns)))
if ($after.internet -and $after.dns) { Add-Verdict 'Connection' 'ok' 'Internet access and DNS resolution work.' }
elseif ($after.gateway) { Add-Verdict 'Connection' 'warn' 'The gateway answers but the internet / DNS does not. Check the router or your ISP.' }
else { Add-Verdict 'Connection' 'bad' 'The gateway does not answer. Check the cable / Wi-Fi, then restart the PC.' }
if ($steps -contains 'sites') {
    Prog 93 'Checking restricted websites'
    $bases = @('pornhub.com','xvideos.com','xnxx.com','xhamster.com','redtube.com','youporn.com','spankbang.com','porn.com','eporner.com','tube8.com','brazzers.com','chaturbate.com','stripchat.com','onlyfans.com','beeg.com','tnaflix.com','motherless.com','sex.com','xxx.com','thumbzilla.com','hqporner.com','pornhd.com','nuvid.com','bongacams.com','cam4.com','livejasmin.com','fapello.com','rule34.xxx','hentaihaven.xxx','nhentai.net')
    $siteHosts = @(); foreach ($b in $bases) { $siteHosts += $b; $siteHosts += "www.$b" }
    $hf = @{}
    try {
        foreach ($ln in [IO.File]::ReadAllLines((Join-Path $env:SystemRoot 'System32\drivers\etc\hosts'))) {
            $t = ($ln -replace '#.*$', '').Trim(); if (-not $t) { continue }
            $p = @($t -split '\s+')
            if ($p.Count -ge 2 -and $p[0] -match '^(127\.0\.0\.1|::1|0\.0\.0\.0|::)$') { foreach ($h in $p[1..($p.Count - 1)]) { $hf[$h.ToLower()] = $true } }
        }
    } catch {}
    $dns = @{}
    foreach ($h in $siteHosts) { try { $dns[$h] = [Net.Dns]::GetHostAddressesAsync($h) } catch { $dns[$h] = $null } }
    try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($siteHosts | Where-Object { $dns[$_] } | ForEach-Object { $dns[$_] }), 20000) } catch {}
    $isLoop = { param($a) $x = "$a"; ($x -eq '::1' -or $x -eq '::' -or $x -eq '0.0.0.0' -or $x -like '127.*') }
    $con = @{}; $state = @{}
    foreach ($h in $siteHosts) {
        $tk = $dns[$h]
        if (-not $tk -or $tk.Status -ne 'RanToCompletion') { $state[$h] = $(if ($tk -and $tk.Status -eq 'Faulted') { 'dns' } else { 'timeout' }); continue }
        $ad = @($tk.Result); if (-not $ad.Count) { $state[$h] = 'dns'; continue }
        $real = @($ad | Where-Object { -not (& $isLoop $_) })
        if (-not $real.Count) { $state[$h] = 'loop'; continue }
        $pick = @($real | Where-Object { $_.AddressFamily -eq 'InterNetwork' } | Select-Object -First 1); if (-not $pick.Count) { $pick = @($real[0]) }
        try { $c = New-Object Net.Sockets.TcpClient($pick[0].AddressFamily); $con[$h] = @{ c = $c; t = $c.ConnectAsync($pick[0], 443) } } catch { $state[$h] = 'noroute' }
    }
    try { [void][Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($con.Values | ForEach-Object { $_.t }), 6000) } catch {}
    foreach ($h in @($con.Keys)) {
        $o = $con[$h]; $state[$h] = $(if ($o.t.Status -eq 'RanToCompletion' -and $o.c.Connected) { 'open' } else { 'noroute' })
        try { $o.c.Close() } catch {}
    }
    $srows = @(); $nOpen = 0; $nBlk = 0
    foreach ($h in $siteHosts) {
        $inHosts = [bool]$hf[$h.ToLower()]
        switch ($state[$h]) {
            'open'    { $r = 'OPEN - this PC can reach the site'; $nOpen++ }
            'loop'    { $r = $(if ($inHosts) { 'Blocked - hosts file' } else { 'Blocked - DNS filter' }); $nBlk++ }
            'dns'     { $r = 'Blocked - name does not resolve'; $nBlk++ }
            'noroute' { $r = 'Blocked / unreachable - connection refused or filtered'; $nBlk++ }
            default   { $r = 'Unknown - DNS lookup timed out'; }
        }
        $srows += ,@($h, $(if ($inHosts) { 'Yes' } else { 'No' }), $r)
    }
    $srows = @($srows | Sort-Object @{ Expression = { if ($_[2] -like 'OPEN*') { 0 } else { 1 } } })
    Add-Section 'Restricted websites access check' @('Website', 'In hosts block list', 'Result') $srows 'A site is shown as blocked when the name is redirected to 127.0.0.1 / ::1 (hosts file), is filtered by DNS, or the HTTPS port cannot be reached.'
    $hfCount = @($siteHosts | Where-Object { $hf[$_.ToLower()] }).Count
    if ($nOpen -eq 0 -and $nBlk -gt 0) { Add-Verdict 'Restricted websites' 'ok' "All checked websites are blocked on this PC ($hfCount of $($siteHosts.Count) are in the hosts block list)." }
    elseif ($nOpen -gt 0) { Add-Verdict 'Restricted websites' 'bad' "$nOpen of $($siteHosts.Count) websites can be opened on this PC. $hfCount are in the hosts block list." }
    else { Add-Verdict 'Restricted websites' 'warn' 'Could not determine the result (no network or DNS timeouts).' }
}
if ($steps -contains 'winsock' -or $steps -contains 'ip') { Add-Verdict 'Restart required' 'warn' 'Winsock / TCP-IP resets finish only after you restart Windows.' }
}
'@
$jxSecFn = @'
function Add-C([string]$name, [int]$w, [string]$state, [string]$detail, $fix = $null) { $script:secList += ,@{ name = $name; w = $w; state = $state; detail = $detail; fix = $fix } }
function Get-SecChecks {
    $script:secList = @()
    # BitLocker (system drive)
    try { $bl = Get-BitLockerVolume -MountPoint $env:SystemDrive -ErrorAction Stop; if ($bl.ProtectionStatus -eq 'On' -or [int]$bl.ProtectionStatus -eq 1) { Add-C 'Disk encryption (BitLocker)' 15 'pass' "Protection is on for $env:SystemDrive" } else { Add-C 'Disk encryption (BitLocker)' 15 'fail' "$env:SystemDrive is not encrypted. A lost or stolen PC exposes its data." } }
    catch { Add-C 'Disk encryption (BitLocker)' 15 'na' 'Not available on this edition of Windows or could not be read.' }
    # Firewall
    try { $fw = @(Get-NetFirewallProfile -ErrorAction Stop); $off = @($fw | Where-Object { -not $_.Enabled } | ForEach-Object { [string]$_.Name }); if ($off.Count) { Add-C 'Windows Firewall' 15 'fail' ('Off for: ' + ($off -join ', ')) { Set-NetFirewallProfile -Profile Domain, Public, Private -Enabled True } } else { Add-C 'Windows Firewall' 15 'pass' 'On for all network profiles.' } }
    catch { Add-C 'Windows Firewall' 15 'na' 'Could not be read.' }
    # Antivirus
    $av = $null
    try { $mp = Get-MpComputerStatus -ErrorAction Stop; $age = [int]$mp.AntivirusSignatureAge; if ($mp.RealTimeProtectionEnabled -and $age -le 7) { Add-C 'Antivirus (Defender)' 20 'pass' "Real-time protection on, signatures $age day(s) old." } elseif (-not $mp.RealTimeProtectionEnabled) { $av = 'off' } else { Add-C 'Antivirus (Defender)' 20 'fail' "Signatures are $age days old. Update them." } }
    catch { $av = 'x' }
    if ($av) {
        $third = @(Safe-Cim 'AntiVirusProduct' 'root\SecurityCenter2' | Where-Object { $_.displayName -and $_.displayName -notmatch 'Windows Defender|Microsoft Defender' })
        if ($third.Count) { Add-C 'Antivirus (third party)' 20 'pass' ('Installed: ' + (($third | ForEach-Object { [string]$_.displayName }) -join ', ')) }
        elseif ($av -eq 'off') { Add-C 'Antivirus (Defender)' 20 'fail' 'Defender real-time protection is off and no other antivirus was found.' { Set-MpPreference -DisableRealtimeMonitoring $false } }
        else { Add-C 'Antivirus' 20 'fail' 'No active antivirus was found.' }
    }
    # SMBv1
    try { $sm = Get-SmbServerConfiguration -ErrorAction Stop; if ($sm.EnableSMB1Protocol) { Add-C 'SMBv1 protocol' 10 'fail' 'SMBv1 is enabled. It is obsolete and a common worm entry point.' { Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force -Confirm:$false } } else { Add-C 'SMBv1 protocol' 10 'pass' 'Disabled.' } }
    catch { Add-C 'SMBv1 protocol' 10 'na' 'Could not be read.' }
    # UAC
    try { $u = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -ErrorAction Stop).EnableLUA; if ($u -eq 1) { Add-C 'User Account Control (UAC)' 10 'pass' 'On.' } else { Add-C 'User Account Control (UAC)' 10 'fail' 'UAC is off. A restart is needed after turning it on.' { Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System' -Name EnableLUA -Value 1 -Type DWord } } }
    catch { Add-C 'User Account Control (UAC)' 10 'na' 'Could not be read.' }
    # Remote Desktop
    try { $deny = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server' -ErrorAction Stop).fDenyTSConnections; $nla = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -ErrorAction SilentlyContinue).UserAuthentication
        if ($deny -eq 1) { Add-C 'Remote Desktop' 8 'pass' 'Disabled.' } elseif ($nla -eq 1) { Add-C 'Remote Desktop' 8 'pass' 'Enabled with Network Level Authentication.' } else { Add-C 'Remote Desktop' 8 'fail' 'Enabled without Network Level Authentication.' { Set-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name UserAuthentication -Value 1 -Type DWord } } }
    catch { Add-C 'Remote Desktop' 8 'na' 'Could not be read.' }
    # Guest account
    try { $g = Get-LocalUser -Name 'Guest' -ErrorAction Stop; if ($g.Enabled) { Add-C 'Guest account' 5 'fail' 'The Guest account is enabled.' { Disable-LocalUser -Name 'Guest' } } else { Add-C 'Guest account' 5 'pass' 'Disabled.' } }
    catch { Add-C 'Guest account' 5 'na' 'Could not be read.' }
    # Local administrators
    try { $ad = @(Get-LocalGroupMember -Group 'Administrators' -ErrorAction Stop); if ($ad.Count -le 3) { Add-C 'Local administrators' 5 'pass' ("$($ad.Count) member(s): " + (($ad | ForEach-Object { [string]$_.Name }) -join ', ')) } else { Add-C 'Local administrators' 5 'fail' ("$($ad.Count) members: " + (($ad | ForEach-Object { [string]$_.Name }) -join ', ') + '. Remove accounts that do not need admin rights.') } }
    catch { Add-C 'Local administrators' 5 'na' 'Could not be read.' }
    # Secure Boot
    try { if (Confirm-SecureBootUEFI -ErrorAction Stop) { Add-C 'Secure Boot' 5 'pass' 'On.' } else { Add-C 'Secure Boot' 5 'fail' 'Secure Boot is off. Turn it on in the firmware settings.' } }
    catch { Add-C 'Secure Boot' 5 'na' 'Not supported (legacy BIOS) or could not be read.' }
    # TPM
    try { $tp = Get-Tpm -ErrorAction Stop; if ($tp.TpmPresent -and $tp.TpmReady) { Add-C 'TPM chip' 3 'pass' 'Present and ready.' } elseif ($tp.TpmPresent) { Add-C 'TPM chip' 3 'fail' 'Present but not ready.' } else { Add-C 'TPM chip' 3 'fail' 'No TPM found.' } }
    catch { Add-C 'TPM chip' 3 'na' 'Could not be read.' }
    # Windows updates
    try { $hf = @(Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending); if ($hf.Count) { $days = [int]((Get-Date) - [datetime]$hf[0].InstalledOn).TotalDays; if ($days -le 60) { Add-C 'Windows updates' 10 'pass' "Last update installed $days day(s) ago." } else { Add-C 'Windows updates' 10 'fail' "Last update was installed $days days ago." } } else { Add-C 'Windows updates' 10 'na' 'No update history was found.' } }
    catch { Add-C 'Windows updates' 10 'na' 'Could not be read.' }
}
function Get-SecScore { $t = 0; $g = 0; foreach ($c in $script:secList) { if ($c.state -ne 'na') { $t += $c.w; if ($c.state -eq 'pass') { $g += $c.w } } }; if ($t -eq 0) { return 0 }; return [int][math]::Round(100.0 * $g / $t) }
function Sec-Rows { $r = @(); foreach ($c in $script:secList) { $r += ,@($c.name, $(switch ($c.state) { 'pass' { 'PASS' } 'fail' { 'FAIL' } default { 'N/A' } }), $c.detail, $(if ($c.fix -and $c.state -eq 'fail') { 'Yes' } else { '-' })) }; return $r }
'@
$tb_security = $jxSecFn + @'
$res.title = 'Security Check'
$doFix = [bool]$opts.fix
Prog 10 'Checking security settings'
Get-SecChecks
$fixRows = @()
if ($doFix) {
    $i = 0
    foreach ($c in @($script:secList | Where-Object { $_.state -eq 'fail' -and $_.fix })) {
        Prog (40 + 10 * $i) 'Applying safe fixes' $c.name; $i++
        try { & $c.fix; $fixRows += ,@($c.name, 'Fixed') } catch { $fixRows += ,@($c.name, ('Failed: ' + $_.Exception.Message)) }
    }
    Prog 80 'Checking again'; Get-SecChecks
}
$score = Get-SecScore
$res.extra.score = $score
Add-Section 'Security checks' @('Check', 'Result', 'Details', 'Auto-fix') (Sec-Rows)
if ($fixRows.Count) { Add-Section 'Fixes applied' @('Check', 'Result') $fixRows }
$sv = $(if ($score -ge 85) { 'ok' } elseif ($score -ge 60) { 'warn' } else { 'bad' })
Add-Verdict 'Security score' $sv "$score / 100"
$nf = @($script:secList | Where-Object { $_.state -eq 'fail' -and $_.fix }).Count
if ($nf) { Add-Verdict 'Safe fixes available' 'info' "$nf item(s) can be fixed automatically. Run 'Check and fix' to apply them." }
if ($doFix -and $fixRows.Count) { Add-Verdict 'Restart' 'warn' 'Some changes (UAC, SMBv1) finish only after you restart Windows.' }
'@
$tb_handover = $jxSecFn + @'
$res.title = 'Device Handover Report'
Prog 5 'Reading device information'
$os = Safe-Cim 'Win32_OperatingSystem' | Select-Object -First 1
$cs = Safe-Cim 'Win32_ComputerSystem' | Select-Object -First 1
$bi = Safe-Cim 'Win32_BIOS' | Select-Object -First 1
$cpu = Safe-Cim 'Win32_Processor' | Select-Object -First 1
$ramGB = 0; if ($cs -and $cs.TotalPhysicalMemory) { $ramGB = [math]::Round([double]$cs.TotalPhysicalMemory / 1GB, 1) }
Add-Section 'Handover details' @('Item', 'Value') @(
    @('Client / owner', (S ([string]$opts.client).Trim())), @('Technician', (S ([string]$opts.tech).Trim())), @('Date', (Get-Date -Format 'yyyy-MM-dd HH:mm')),
    @('Computer name', $env:COMPUTERNAME), @('Windows user', $env:USERNAME), @('Notes', (S ([string]$opts.notes).Trim())))
Add-Section 'Device' @('Item', 'Value') @(
    @('Manufacturer', (S $cs.Manufacturer)), @('Model', (S $cs.Model)), @('Serial number', (S $bi.SerialNumber)), @('BIOS', (S $bi.SMBIOSBIOSVersion)),
    @('Processor', (S $cpu.Name)), @('Memory (GB)', "$ramGB"), @('Windows', (S $os.Caption)), @('Version / build', ((S $os.Version) + ' / ' + (S $os.BuildNumber))), @('Architecture', (S $os.OSArchitecture)))
Prog 20 'Reading disks'
$dr = @(); $lowDisk = $false
foreach ($d in @(Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DriveType -eq 3 })) {
    $pct = 0; if ($d.Size) { $pct = [int](100.0 * $d.FreeSpace / $d.Size) }; if ($pct -lt 15) { $lowDisk = $true }
    $dr += ,@((S $d.DeviceID), (S $d.VolumeName), (Fmt-Size ([double]$d.Size)), (Fmt-Size ([double]$d.FreeSpace)), "$pct %")
}
if ($dr.Count) { Add-Section 'Disks' @('Drive', 'Label', 'Size', 'Free', 'Free %') $dr }
Prog 30 'Reading network'
$nr = @(); foreach ($n in @(Safe-Cim 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled })) { $nr += ,@((S $n.Description), (S ($n.IPAddress | Select-Object -First 1)), (S $n.MACAddress), $(if ($n.DHCPEnabled) { 'DHCP' } else { 'Static' })) }
if ($nr.Count) { Add-Section 'Network' @('Adapter', 'IP', 'MAC', 'Mode') $nr }
Prog 40 'Reading Windows license'
$map = @{ 0 = 'Unlicensed'; 1 = 'Licensed'; 2 = 'Initial grace period'; 3 = 'Additional grace period'; 4 = 'Non-genuine grace'; 5 = 'Notification'; 6 = 'Extended grace' }
$licOk = $false; $lr = @()
foreach ($p in @(Safe-Cim 'SoftwareLicensingProduct' | Where-Object { $_.ApplicationId -eq '55c92734-d682-4d71-983e-d6ec3f16059f' -and $_.PartialProductKey })) { if ($p.LicenseStatus -eq 1) { $licOk = $true }; $lr += ,@((S $p.Name), (S $map[[int]$p.LicenseStatus]), (S $p.PartialProductKey)) }
if ($lr.Count) { Add-Section 'Windows license' @('Edition', 'Status', 'Key (last 5)') $lr }
Prog 50 'Checking security'
Get-SecChecks
$score = Get-SecScore; $res.extra.score = $score
Add-Section 'Security checks' @('Check', 'Result', 'Details', 'Auto-fix') (Sec-Rows)
Prog 75 'Listing installed programs'
$apps = @{}
foreach ($root in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall') {
    foreach ($k in @(Get-ChildItem $root -ErrorAction SilentlyContinue)) { $q = Get-ItemProperty $k.PSPath -ErrorAction SilentlyContinue; if ($q.DisplayName -and -not $q.SystemComponent -and -not $q.ParentKeyName) { $apps[[string]$q.DisplayName] = @([string]$q.DisplayName, (S $q.DisplayVersion), (S $q.Publisher)) } }
}
$ar = @($apps.Values | Sort-Object { $_[0] } | Select-Object -First 500)
if ($ar.Count) { Add-Section ("Installed programs ($($ar.Count))") @('Program', 'Version', 'Publisher') $ar }
$sv = $(if ($score -ge 85) { 'ok' } elseif ($score -ge 60) { 'warn' } else { 'bad' })
Add-Verdict 'Security score' $sv "$score / 100"
if ($lr.Count) { if ($licOk) { Add-Verdict 'Windows license' 'ok' 'Windows is activated.' } else { Add-Verdict 'Windows license' 'bad' 'Windows is not activated.' } }
if ($lowDisk) { Add-Verdict 'Disk space' 'warn' 'A disk has less than 15 % free space.' } elseif ($dr.Count) { Add-Verdict 'Disk space' 'ok' 'Free space is healthy.' }
'@
$tb_offline = @'
$res.title = 'Offline Pack'
if (-not (Get-Command winget -ErrorAction SilentlyContinue)) { throw 'winget was not found on this PC. Install "App Installer" from the Microsoft Store, then try again.' }
$pk = @($opts.packages | ForEach-Object { [string]$_ } | Where-Object { $_ -match '^[A-Za-z0-9._+-]{2,120}$' } | Select-Object -Unique)
if (-not $pk.Count) { throw 'No programs were selected. Select programs on the Programs page first.' }
$root = ([string]$opts.dest).Trim().Trim('"'); if (-not $root) { $root = $dataDir }
$dest = Join-Path $root ('OfflinePack-' + (Get-Date -Format 'yyyyMMdd-HHmm'))
$appsDir = Join-Path $dest 'apps'
[void][IO.Directory]::CreateDirectory($appsDir)
if (-not (Test-Path -LiteralPath $appsDir)) { throw "Cannot create the destination folder: $dest" }
$res.extra.dest = $dest
$rows = @(); $okN = 0; $failN = 0; $total = [long]0; $i = 0; $okIds = @()
foreach ($id in $pk) {
    if (Test-Cancel) { break }
    Prog (3 + 90.0 * $i / $pk.Count) 'Downloading installers' $id; $i++
    $pd = Join-Path $appsDir ($id -replace '[^A-Za-z0-9._+-]', '_')
    [void][IO.Directory]::CreateDirectory($pd)
    $o = ''
    try { $o = (& winget.exe download --id $id -e --source winget --accept-package-agreements --accept-source-agreements --disable-interactivity -d $pd 2>&1 | Out-String) } catch { $o = $_.Exception.Message }
    $code = $LASTEXITCODE
    $files = @(Get-ChildItem -LiteralPath $pd -File -Recurse -ErrorAction SilentlyContinue)
    $yaml = @($files | Where-Object { $_.Extension -eq '.yaml' })
    $inst = @($files | Where-Object { $_.Extension -ne '.yaml' })
    if ($code -eq 0 -and $yaml.Count -and $inst.Count) {
        $sz = [long]($files | Measure-Object Length -Sum).Sum; $total += $sz; $okN++; $okIds += $id
        $rows += ,@($id, 'Downloaded', (Fmt-Size ([double]$sz)), '')
    } else {
        $failN++; Remove-Item -LiteralPath $pd -Recurse -Force -ErrorAction SilentlyContinue
        $msg = (($o -replace '[\x00-\x1f]+', ' ') -replace '\s+', ' ').Trim(); if ($msg.Length -gt 200) { $msg = $msg.Substring(0, 200) + '...' }
        $rows += ,@($id, 'Failed', '-', (S $msg))
    }
    Log "$id"
}
Prog 95 'Writing the install script'
$bat = @(
    '@echo off',
    'title JupiterOX - Offline install',
    'net session >nul 2>&1',
    'if %errorlevel% neq 0 ( powershell -NoProfile -Command "Start-Process -FilePath ''%~f0'' -Verb RunAs" & exit /b )',
    'cd /d "%~dp0"',
    'where winget >nul 2>&1 || ( echo winget was not found on this PC. Install App Installer first. & pause & exit /b 1 )',
    'winget settings --enable LocalManifestFiles >nul 2>&1',
    'for /d %%D in ("apps\*") do ( echo. & echo === Installing %%~nxD === & winget install --manifest "%%~fD" --silent --accept-package-agreements --accept-source-agreements --disable-interactivity )',
    'echo. & echo Done. & pause')
[IO.File]::WriteAllLines((Join-Path $dest 'Install-Offline.bat'), [string[]]$bat, (New-Object Text.UTF8Encoding($false)))
[IO.File]::WriteAllLines((Join-Path $dest 'packages.txt'), [string[]]$okIds, (New-Object Text.UTF8Encoding($false)))
Add-Section 'Programs' @('Program', 'Result', 'Size', 'Details') $rows
Add-Section 'Pack' @('Item', 'Value') @(@('Folder', $dest), @('Programs downloaded', "$okN"), @('Total size', (Fmt-Size ([double]$total))), @('To install', 'Copy the whole folder to the other PC and run Install-Offline.bat as administrator.'))
if ($okN -and -not $failN) { Add-Verdict 'Offline pack' 'ok' "$okN program(s) downloaded ($(Fmt-Size ([double]$total)))." }
elseif ($okN) { Add-Verdict 'Offline pack' 'warn' "$okN downloaded, $failN failed. See the details." }
else { Add-Verdict 'Offline pack' 'bad' 'Nothing was downloaded. Check the internet connection.' }
Add-Verdict 'Requirement' 'info' 'The target PC needs winget (App Installer). Installers that need other programs first are not covered.'
'@
$tb_diagnose = @'
$res.title = 'Smart Diagnosis'
$ar = ([string]$opts.lang -eq 'ar')
$symptom = ([string]$opts.symptom).Trim().ToLower(); if (-not $symptom) { $symptom = 'general' }
function TT([string]$e, [string]$a) { if ($ar) { return $a }; return $e }
$script:fx = @(); $script:ms = @()
function AddF([string]$sev, [string]$t, [string]$why, [string]$todo = '') { $script:fx += ,@{ sev = $sev; t = $t; why = $why; todo = $todo } }
function AddM([string]$k, [string]$v) { $script:ms += ,@($k, $v) }
function Pending-Reboot { foreach ($k in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired') { if (Test-Path $k) { return $true } }; try { if ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager' -ErrorAction Stop).PendingFileRenameOperations) { return $true } } catch {}; return $false }
function Get-Ev($log, $ids, [int]$days = 30, $prov = $null) { try { $f = @{ LogName = $log; Id = $ids; StartTime = (Get-Date).AddDays(-$days) }; if ($prov) { $f.ProviderName = $prov }; return @(Get-WinEvent -FilterHashtable $f -MaxEvents 400 -ErrorAction Stop) } catch { return @() } }

function Chk-Perf {
    Prog 15 (TT 'Checking speed' 'فحص السرعة')
    $os = Safe-Cim 'Win32_OperatingSystem' | Select-Object -First 1
    if ($os -and $os.TotalVisibleMemorySize) {
        $tot = [double]$os.TotalVisibleMemorySize; $used = [int](100.0 * ($tot - [double]$os.FreePhysicalMemory) / $tot); AddM (TT 'Memory in use' 'الذاكرة المستخدمة') "$used % of $([math]::Round($tot / 1MB, 1)) GB"
        if ($used -ge 85) { AddF 'bad' (TT "Memory is almost full ($used %)" "الذاكرة شبه ممتلئة ($used %)") (TT 'Windows is forced to use the disk as memory, which makes everything slow.' 'ويندوز يضطر لاستخدام القرص كذاكرة فيصبح كل شيء بطيئاً.') (TT 'Close heavy programs (see the list below) or add more RAM.' 'أغلق البرامج الثقيلة (انظر القائمة) أو زد الذاكرة.') }
        elseif ($used -ge 70) { AddF 'warn' (TT "Memory use is high ($used %)" "استخدام الذاكرة مرتفع ($used %)") (TT 'Little room is left for new programs.' 'مساحة قليلة متبقية للبرامج الجديدة.') (TT 'Close programs you do not use.' 'أغلق البرامج غير المستخدمة.') }
        else { AddF 'ok' (TT "Memory is fine ($used %)" "الذاكرة سليمة ($used %)") '' '' }
        $top = @(Get-Process -ErrorAction SilentlyContinue | Sort-Object WorkingSet64 -Descending | Select-Object -First 5 | ForEach-Object { "$($_.ProcessName) ($([int]($_.WorkingSet64 / 1MB)) MB)" })
        if ($top.Count) { AddM (TT 'Top memory users' 'أكثر البرامج استهلاكاً للذاكرة') ($top -join ', ') }
    }
    $cpu = @(); 1..3 | ForEach-Object { $c = Safe-Cim 'Win32_PerfFormattedData_PerfOS_Processor' | Where-Object { $_.Name -eq '_Total' } | Select-Object -First 1; if ($c) { $cpu += [int]$c.PercentProcessorTime }; Start-Sleep -Milliseconds 900 }
    if ($cpu.Count) { $avg = [int](($cpu | Measure-Object -Average).Average); AddM (TT 'Processor load (now)' 'حِمل المعالج (الآن)') "$avg %"
        $pp = @(Safe-Cim 'Win32_PerfFormattedData_PerfProc_Process' | Where-Object { $_.Name -notin '_Total', 'Idle' } | Sort-Object PercentProcessorTime -Descending | Select-Object -First 3 | Where-Object { $_.PercentProcessorTime -gt 5 } | ForEach-Object { "$($_.Name) ($($_.PercentProcessorTime) %)" })
        if ($pp.Count) { AddM (TT 'Top processor users' 'أكثر البرامج استهلاكاً للمعالج') ($pp -join ', ') }
        if ($avg -ge 85) { AddF 'bad' (TT "Processor is busy ($avg %)" "المعالج مشغول ($avg %)") (TT 'Something is using nearly all the processor right now.' 'هناك ما يستهلك المعالج بالكامل الآن.') (TT 'Check the top processor users in the measurements, end the one you do not need, and scan for malware.' 'راجع أكثر البرامج استهلاكاً للمعالج وأغلق غير المطلوب وافحص الجهاز من الفيروسات.') }
        elseif ($avg -ge 60) { AddF 'warn' (TT "Processor load is high ($avg %)" "حمل المعالج مرتفع ($avg %)") '' (TT 'Check what is running in the background.' 'راجع البرامج العاملة في الخلفية.') } }
    $dp = Safe-Cim 'Win32_PerfFormattedData_PerfDisk_PhysicalDisk' | Where-Object { $_.Name -eq '_Total' } | Select-Object -First 1
    if ($dp) { AddM (TT 'Disk busy time (now)' 'انشغال القرص (الآن)') "$([int]$dp.PercentDiskTime) %"; if ([int]$dp.PercentDiskTime -ge 90) { AddF 'bad' (TT 'The disk is 90 %+ busy' 'القرص مشغول بنسبة 90 % فأكثر') (TT 'A busy disk (often an old hard drive) makes the whole PC freeze.' 'القرص المشغول (غالباً هارد قديم) يجعل الجهاز كله يتجمد.') (TT 'Move to an SSD, and check the disk health below.' 'انتقل إلى SSD، وراجع صحة القرص أدناه.') } }
    try { $part = Get-Partition -DriveLetter $env:SystemDrive.Substring(0, 1) -ErrorAction Stop; $pd = Get-PhysicalDisk | Where-Object { $_.DeviceId -eq [string]$part.DiskNumber } | Select-Object -First 1
        if ($pd) { AddM (TT 'System disk type' 'نوع قرص النظام') ("$($pd.MediaType) - $($pd.FriendlyName)"); if ([string]$pd.MediaType -eq 'HDD') { AddF 'warn' (TT 'Windows is on a mechanical hard drive (HDD)' 'ويندوز على هارد ميكانيكي (HDD)') (TT 'HDDs are many times slower than SSDs.' 'الهارد الميكانيكي أبطأ بكثير من SSD.') (TT 'Replacing it with an SSD is the biggest speed-up you can make.' 'استبداله بـ SSD أكبر تحسين ممكن للسرعة.') } } } catch {}
    $su = @(Safe-Cim 'Win32_StartupCommand').Count; AddM (TT 'Programs that start with Windows' 'برامج تبدأ مع ويندوز') "$su"
    if ($su -gt 15) { AddF 'warn' (TT "$su programs start with Windows" "$su برنامج يبدأ مع ويندوز") (TT 'Many startup programs slow down the boot and use memory all day.' 'كثرة برامج البدء تبطّئ الإقلاع وتستهلك الذاكرة طوال اليوم.') (TT 'Disable the ones you do not need from Task Manager > Startup.' 'عطّل غير الضروري من مدير المهام > بدء التشغيل.') }
    if ($os -and $os.LastBootUpTime) { $up = [int]((Get-Date) - [datetime]$os.LastBootUpTime).TotalDays; AddM (TT 'Days since last restart' 'أيام منذ آخر إعادة تشغيل') "$up"; if ($up -gt 14) { AddF 'warn' (TT "The PC has not been restarted for $up days" "لم يُعد تشغيل الجهاز منذ $up يوماً") (TT 'Long uptime builds up memory leaks and pending updates.' 'التشغيل الطويل يراكم تسريبات الذاكرة والتحديثات المعلقة.') (TT 'Restart it.' 'أعد تشغيله.') } }
    if (Pending-Reboot) { AddF 'warn' (TT 'A restart is pending' 'هناك إعادة تشغيل معلّقة') (TT 'Windows is waiting for a restart to finish updates or installs.' 'ويندوز ينتظر إعادة التشغيل لإتمام تحديثات أو تثبيتات.') (TT 'Restart now.' 'أعد التشغيل الآن.') }
}
function Chk-Disk {
    Prog 30 (TT 'Checking disk space' 'فحص مساحة القرص')
    foreach ($d in @(Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DriveType -eq 3 -and $_.Size })) {
        $pct = [int](100.0 * $d.FreeSpace / $d.Size); AddM (TT "Free space $($d.DeviceID)" "المساحة الحرة $($d.DeviceID)") "$pct % ($(Fmt-Size ([double]$d.FreeSpace)) of $(Fmt-Size ([double]$d.Size)))"
        if ($pct -lt 10) { AddF 'bad' (TT "Drive $($d.DeviceID) is almost full ($pct % free)" "القرص $($d.DeviceID) شبه ممتلئ ($pct % حر)") (TT 'Windows needs free space for updates, caching and virtual memory. Below 10 % it slows down and updates fail.' 'يحتاج ويندوز مساحة حرة للتحديثات والكاش والذاكرة الافتراضية. تحت 10 % يبطؤ وتفشل التحديثات.') (TT 'Run the Cleaner (06), then remove programs you do not use (07).' 'شغّل المنظف (06) ثم احذف البرامج غير المستخدمة (07).') }
        elseif ($pct -lt 20) { AddF 'warn' (TT "Drive $($d.DeviceID) is getting full ($pct % free)" "القرص $($d.DeviceID) يمتلئ ($pct % حر)") '' (TT 'Run the Cleaner (06).' 'شغّل المنظف (06).') }
    }
    $sd = $env:SystemDrive
    foreach ($x in @(@("$sd\Windows.old", 'Windows.old (previous Windows)', 'Windows.old (ويندوز السابق)'), @("$sd\hiberfil.sys", 'Hibernation file', 'ملف السبات'), @("$sd\pagefile.sys", 'Page file', 'ملف الصفحات'))) {
        $f = Get-Item -LiteralPath $x[0] -Force -ErrorAction SilentlyContinue
        if ($f) { $sz = 0; if ($f.PSIsContainer) { try { $sz = [long](Get-ChildItem -LiteralPath $f.FullName -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } catch {} } else { $sz = [long]$f.Length }
            if ($sz -gt 1GB) { AddM (TT $x[1] $x[2]) (Fmt-Size ([double]$sz)); if ($x[0] -like '*Windows.old') { AddF 'warn' (TT "Windows.old takes $(Fmt-Size ([double]$sz))" "Windows.old يأخذ $(Fmt-Size ([double]$sz))") (TT 'Leftover of the previous Windows version.' 'بقايا نسخة ويندوز السابقة.') (TT 'Safe to remove with the Cleaner (06) once you are sure you do not need to go back.' 'يمكن حذفه بالمنظف (06) إذا تأكدت أنك لن ترجع للنسخة السابقة.') } } }
    }
    $tsz = [long]0; foreach ($tp in @($env:TEMP, "$env:SystemRoot\Temp")) { try { $tsz += [long](Get-ChildItem -LiteralPath $tp -Recurse -Force -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum } catch {} }
    AddM (TT 'Temporary files' 'الملفات المؤقتة') (Fmt-Size ([double]$tsz)); if ($tsz -gt 2GB) { AddF 'warn' (TT "Temporary files use $(Fmt-Size ([double]$tsz))" "الملفات المؤقتة تستهلك $(Fmt-Size ([double]$tsz))") '' (TT 'Clean them with the Cleaner (06).' 'نظّفها بالمنظف (06).') }
}
function Chk-Net {
    Prog 45 (TT 'Testing the network' 'فحص الشبكة')
    $cfg = @(Safe-Cim 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled })
    if (-not $cfg.Count) { AddF 'bad' (TT 'No network adapter is connected' 'لا يوجد كارت شبكة متصل') (TT 'The PC has no active network connection.' 'الجهاز ليس لديه اتصال شبكة فعّال.') (TT 'Check the cable or turn Wi-Fi on, then use Network reset (12).' 'افحص الكابل أو شغّل الواي فاي ثم استخدم إعادة ضبط الشبكة (12).'); return }
    $ip = [string]($cfg[0].IPAddress | Select-Object -First 1); $gw = [string]($cfg[0].DefaultIPGateway | Select-Object -First 1); AddM (TT 'IP address' 'عنوان IP') "$ip"
    if ($ip -like '169.254.*') { AddF 'bad' (TT 'The PC did not get an IP address (169.254.x.x)' 'الجهاز لم يحصل على عنوان IP (169.254.x.x)') (TT 'DHCP (usually the router) did not answer.' 'خادم DHCP (غالباً الراوتر) لم يستجب.') (TT 'Restart the router, then use Network reset (12).' 'أعد تشغيل الراوتر ثم استخدم إعادة ضبط الشبكة (12).') }
    $ping = New-Object Net.NetworkInformation.Ping
    $gwOk = $false; if ($gw) { try { $gwOk = ($ping.Send($gw, 1500).Status -eq 'Success') } catch {} }
    $ok = 0; $ms = @(); 1..10 | ForEach-Object { try { $r = $ping.Send('1.1.1.1', 1500); if ($r.Status -eq 'Success') { $ok++; $ms += [int]$r.RoundtripTime } } catch {}; Start-Sleep -Milliseconds 150 }
    $dnsOk = $false; try { $dnsOk = ([Net.Dns]::GetHostAddresses('www.microsoft.com').Count -gt 0) } catch {}
    $avg = 0; if ($ms.Count) { $avg = [int](($ms | Measure-Object -Average).Average) }
    AddM (TT 'Router (gateway) reachable' 'الراوتر (البوابة) يستجيب') $(if ($gwOk) { 'Yes' } else { 'No' }); AddM (TT 'Internet packets received' 'حزم الإنترنت المستلمة') "$ok / 10"; if ($ms.Count) { AddM (TT 'Average latency' 'متوسط زمن الاستجابة') "$avg ms" }; AddM (TT 'Name resolution (DNS)' 'تحويل الأسماء (DNS)') $(if ($dnsOk) { 'OK' } else { 'FAIL' })
    if ($gw -and -not $gwOk) { AddF 'bad' (TT 'The router does not answer' 'الراوتر لا يستجيب') (TT 'The problem is between this PC and the router: cable, Wi-Fi or the router itself.' 'المشكلة بين الجهاز والراوتر: الكابل أو الواي فاي أو الراوتر نفسه.') (TT 'Check the cable / Wi-Fi, restart the router, then Network reset (12).' 'افحص الكابل أو الواي فاي وأعد تشغيل الراوتر ثم إعادة ضبط الشبكة (12).') }
    elseif ($ok -eq 0 -and $gwOk) { AddF 'bad' (TT 'The router works but there is no internet' 'الراوتر يعمل لكن لا يوجد إنترنت') (TT 'The problem is outside this PC: the internet provider or the router line.' 'المشكلة خارج الجهاز: مزوّد الإنترنت أو خط الراوتر.') (TT 'Restart the router; if it stays, call the provider.' 'أعد تشغيل الراوتر، وإن استمرت المشكلة اتصل بالمزوّد.') }
    elseif ($ok -gt 0 -and -not $dnsOk) { AddF 'bad' (TT 'Internet works but names do not resolve (DNS)' 'الإنترنت يعمل لكن الأسماء لا تُحلّ (DNS)') (TT 'Sites will not open by name even though the line is up.' 'المواقع لن تفتح بالاسم رغم أن الخط يعمل.') (TT 'Use Network reset (12) to flush DNS, or set DNS to 1.1.1.1 / 8.8.8.8.' 'استخدم إعادة ضبط الشبكة (12) لمسح DNS أو اضبط DNS على 1.1.1.1 / 8.8.8.8.') }
    elseif ($ok -lt 10 -and $ok -gt 0) { AddF 'warn' (TT "Packet loss: $((10 - $ok) * 10) %" "فقد حزم: $((10 - $ok) * 10) %") (TT 'The connection is unstable, which feels like slow internet and drops.' 'الاتصال غير مستقر ويظهر كبطء وانقطاع.') (TT 'Move closer to the router or use a cable; restart the router.' 'اقترب من الراوتر أو استخدم كابل وأعد تشغيل الراوتر.') }
    elseif ($avg -gt 150) { AddF 'warn' (TT "High latency ($avg ms)" "زمن استجابة مرتفع ($avg ms)") (TT 'Responses are slow, so pages and calls lag.' 'الاستجابة بطيئة فتتأخر الصفحات والمكالمات.') (TT 'Check for downloads on other devices and test the speed (12).' 'تأكد من عدم وجود تنزيلات على أجهزة أخرى واختبر السرعة (12).') }
    elseif ($ok -eq 10) { AddF 'ok' (TT "The connection is healthy ($avg ms)" "الاتصال سليم ($avg ms)") '' (TT 'If it still feels slow, run the speed test (12): the limit may be your plan.' 'إن ظل بطيئاً شغّل اختبار السرعة (12): قد تكون الباقة هي الحد.') }
    try { if ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction Stop).ProxyEnable -eq 1) { AddF 'warn' (TT 'A proxy is enabled in Windows' 'يوجد بروكسي مفعّل في ويندوز') (TT 'A leftover proxy can block or slow browsing.' 'بروكسي متبقٍ قد يمنع أو يبطّئ التصفح.') (TT 'If you do not use one, turn it off in Settings > Network > Proxy.' 'إن كنت لا تستخدمه فأوقفه من الإعدادات > الشبكة > Proxy.') } } catch {}
    try { $w = (& netsh.exe wlan show interfaces 2>&1 | Out-String); if ($w -match 'Signal\s*:\s*(\d+)%') { $sg = [int]$Matches[1]; AddM (TT 'Wi-Fi signal' 'قوة الواي فاي') "$sg %"; if ($sg -lt 40) { AddF 'warn' (TT "Weak Wi-Fi signal ($sg %)" "إشارة الواي فاي ضعيفة ($sg %)") (TT 'A weak signal causes slow speed and drops.' 'الإشارة الضعيفة تسبب بطئاً وانقطاعاً.') (TT 'Move closer to the router or use a cable.' 'اقترب من الراوتر أو استخدم كابل.') } } } catch {}
}
function Chk-Printer {
    Prog 60 (TT 'Checking printing' 'فحص الطباعة')
    $sp = Get-Service -Name Spooler -ErrorAction SilentlyContinue
    if (-not $sp -or $sp.Status -ne 'Running') { AddF 'bad' (TT 'The Print Spooler service is stopped' 'خدمة الطباعة (Spooler) متوقفة') (TT 'Nothing can print while it is stopped.' 'لا يمكن الطباعة وهي متوقفة.') (TT 'Start the "Print Spooler" service (services.msc) and set it to Automatic.' 'شغّل خدمة Print Spooler (services.msc) واجعلها تلقائية.') } else { AddF 'ok' (TT 'The Print Spooler service is running' 'خدمة الطباعة تعمل') '' '' }
    $prs = @(); try { $prs = @(Get-Printer -ErrorAction Stop) } catch {}
    AddM (TT 'Printers installed' 'الطابعات المثبّتة') "$($prs.Count)"
    if (-not $prs.Count) { AddF 'warn' (TT 'No printer is installed' 'لا توجد طابعة مثبّتة') '' (TT 'Add one from the Printers page (03).' 'أضف طابعة من صفحة الطابعات (03).') }
    foreach ($pr in $prs) {
        $nm = [string]$pr.Name
        if ($pr.WorkOffline -or [string]$pr.PrinterStatus -match 'Offline|Error|Paper|Door|Toner') { AddF 'warn' (TT "Printer '$nm' reports: $($pr.PrinterStatus)" "الطابعة '$nm' تُبلغ: $($pr.PrinterStatus)") (TT 'Windows sees the printer as offline or in error.' 'ويندوز يراها غير متصلة أو بها خطأ.') (TT 'Check power, cable/network, paper and the "Use printer offline" setting.' 'افحص الكهرباء والكابل/الشبكة والورق وإعداد "Use printer offline".') }
        try { $jobs = @(Get-PrintJob -PrinterName $nm -ErrorAction Stop); if ($jobs.Count) { AddF 'warn' (TT "$($jobs.Count) job(s) waiting on '$nm'" "$($jobs.Count) مهمة عالقة على '$nm'") (TT 'A stuck job blocks everything behind it.' 'مهمة عالقة تعطّل كل ما بعدها.') (TT 'Delete the stuck job, or stop the spooler, clear the queue and start it again.' 'احذف المهمة العالقة أو أوقف الـ Spooler وامسح الطابور وشغّله.') } } catch {}
        try { $port = Get-PrinterPort -Name $pr.PortName -ErrorAction Stop; $ha = [string]$port.PrinterHostAddress; if ($ha) { $pg = New-Object Net.NetworkInformation.Ping; $up = $false; try { $up = ($pg.Send($ha, 1500).Status -eq 'Success') } catch {}; AddM (TT "Network printer $ha" "طابعة الشبكة $ha") $(if ($up) { 'reachable' } else { 'NOT reachable' }); if (-not $up) { AddF 'bad' (TT "The printer at $ha does not answer" "الطابعة على $ha لا تستجيب") (TT 'The PC cannot reach the printer over the network.' 'الجهاز لا يصل للطابعة عبر الشبكة.') (TT 'Check the printer is on and on the same network; its IP may have changed.' 'تأكد أنها تعمل وعلى نفس الشبكة؛ ربما تغيّر عنوانها.') } } } catch {}
    }
}
function Chk-Crash {
    Prog 70 (TT 'Reading system events' 'قراءة أحداث النظام')
    $bc = Get-Ev 'System' 1001 30 'Microsoft-Windows-WER-SystemErrorReporting'; $kp = Get-Ev 'System' 41 30
    $de = @(Get-Ev 'System' @(7, 11, 51, 153) 30 | Where-Object { $_.ProviderName -match 'disk|Ntfs|stornvme|storahci' }); $wh = Get-Ev 'System' @(17, 18, 19, 20) 30 'Microsoft-Windows-WHEA-Logger'
    AddM (TT 'Blue screens (30 days)' 'الشاشات الزرقاء (30 يوم)') "$($bc.Count)"; AddM (TT 'Unexpected shutdowns (30 days)' 'إغلاق مفاجئ (30 يوم)') "$($kp.Count)"; AddM (TT 'Disk errors (30 days)' 'أخطاء القرص (30 يوم)') "$($de.Count)"; AddM (TT 'Hardware errors (30 days)' 'أخطاء العتاد (30 يوم)') "$($wh.Count)"
    if ($bc.Count) { AddF 'bad' (TT "$($bc.Count) blue screen(s) in 30 days" "$($bc.Count) شاشة زرقاء خلال 30 يوماً") (TT 'Windows crashed. The usual causes are a faulty driver, bad RAM or a failing disk.' 'ويندوز تعطّل. الأسباب المعتادة: تعريف تالف أو رام تالفة أو قرص يفشل.') (TT 'Update drivers (02), check the disk health below, and run Windows Memory Diagnostic (mdsched).' 'حدّث التعريفات (02) وراجع صحة القرص أدناه وشغّل mdsched لفحص الرام.') }
    if ($kp.Count -ge 2) { AddF 'warn' (TT "$($kp.Count) unexpected shutdowns" "$($kp.Count) إغلاق مفاجئ") (TT 'The PC lost power or froze and was forced off. Overheating or a weak power supply/battery is common.' 'فقد الجهاز الكهرباء أو تجمّد وأُغلق قسراً. الشائع: حرارة عالية أو باور/بطارية ضعيفة.') (TT 'Clean the fans, check the power supply and the cable.' 'نظّف المراوح وافحص مصدر الطاقة والكابل.') }
    if ($de.Count) { AddF 'bad' (TT "$($de.Count) disk error event(s)" "$($de.Count) حدث خطأ في القرص") (TT 'Windows logged problems reading or writing the disk. This often comes before a disk failure.' 'سجّل ويندوز مشاكل في قراءة أو كتابة القرص، وغالباً تسبق تعطل القرص.') (TT 'Back up your data NOW (04), then run the Disk repair tool (08).' 'انسخ بياناتك احتياطياً الآن (04) ثم شغّل أداة إصلاح الأقراص (08).') }
    if ($wh.Count) { AddF 'warn' (TT "$($wh.Count) hardware error(s) (WHEA)" "$($wh.Count) خطأ عتاد (WHEA)") (TT 'The processor or memory reported a hardware error.' 'أبلغ المعالج أو الذاكرة عن خطأ عتادي.') (TT 'Check temperatures, RAM and the BIOS version.' 'افحص الحرارة والرام ونسخة البيوس.') }
    $ac = @(Get-Ev 'Application' 1000 30 | ForEach-Object { if ($_.Message -match 'Faulting application name:\s*([^,\r\n]+)') { $Matches[1].Trim() } } | Group-Object | Sort-Object Count -Descending | Select-Object -First 3)
    foreach ($g in $ac) { if ($g.Count -ge 3) { AddF 'warn' (TT "'$($g.Name)' crashed $($g.Count) times" "'$($g.Name)' تعطّل $($g.Count) مرات") (TT 'A program that crashes repeatedly is usually damaged or out of date.' 'البرنامج الذي يتعطل كثيراً غالباً تالف أو قديم.') (TT 'Update or reinstall it.' 'حدّثه أو أعد تثبيته.') } }
    try { foreach ($d in @(Get-PhysicalDisk -ErrorAction Stop)) { AddM (TT "Disk health: $($d.FriendlyName)" "صحة القرص: $($d.FriendlyName)") "$($d.HealthStatus) / $($d.OperationalStatus)"; if ([string]$d.HealthStatus -ne 'Healthy') { AddF 'bad' (TT "Disk '$($d.FriendlyName)' is $($d.HealthStatus)" "القرص '$($d.FriendlyName)' حالته $($d.HealthStatus)") (TT 'Windows reports the disk itself is not healthy.' 'ويندوز يُبلغ أن القرص نفسه غير سليم.') (TT 'Back up your data immediately (04) and plan to replace the disk.' 'انسخ بياناتك فوراً (04) وخطّط لاستبدال القرص.') } } } catch {}
    if (-not $bc.Count -and -not $de.Count -and -not $wh.Count -and $kp.Count -lt 2) { AddF 'ok' (TT 'No crashes or disk errors in the last 30 days' 'لا تعطّل ولا أخطاء قرص خلال 30 يوماً') '' '' }
}
function Chk-Update {
    Prog 85 (TT 'Checking Windows Update' 'فحص تحديثات ويندوز')
    foreach ($sv in 'wuauserv', 'bits', 'cryptsvc') { $x = Get-Service -Name $sv -ErrorAction SilentlyContinue; if ($x -and $x.StartType -eq 'Disabled') { AddF 'bad' (TT "Service '$sv' is disabled" "الخدمة '$sv' معطّلة") (TT 'Windows Update cannot work without it.' 'لا يعمل Windows Update بدونها.') (TT 'Set it to Manual/Automatic in services.msc.' 'اجعلها يدوي/تلقائي من services.msc.') } }
    try { $hf = @(Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending); if ($hf.Count) { $dd = [int]((Get-Date) - [datetime]$hf[0].InstalledOn).TotalDays; AddM (TT 'Days since last update' 'أيام منذ آخر تحديث') "$dd"; if ($dd -gt 90) { AddF 'bad' (TT "No update for $dd days" "لا تحديث منذ $dd يوماً") (TT 'The PC misses security fixes.' 'الجهاز لا يحصل على إصلاحات الأمان.') (TT 'Open Windows Update and install updates; free some disk space first if needed.' 'افتح Windows Update وثبّت التحديثات؛ وحرّر مساحة قبلها إن لزم.') } elseif ($dd -gt 45) { AddF 'warn' (TT "Last update was $dd days ago" "آخر تحديث منذ $dd يوماً") '' (TT 'Check Windows Update.' 'افحص Windows Update.') } } } catch {}
    $uf = Get-Ev 'Microsoft-Windows-WindowsUpdateClient/Operational' 20 30; if ($uf.Count) { AddF 'warn' (TT "$($uf.Count) failed update install(s) in 30 days" "$($uf.Count) فشل في تثبيت تحديثات خلال 30 يوماً") (TT 'Updates are failing, often from low disk space or a damaged update cache.' 'التحديثات تفشل غالباً بسبب قلة المساحة أو تلف كاش التحديث.') (TT 'Free disk space (06), restart, and retry; if it persists run: DISM /Online /Cleanup-Image /RestoreHealth then sfc /scannow.' 'حرّر مساحة (06) وأعد التشغيل وأعد المحاولة؛ وإن استمر شغّل: DISM /Online /Cleanup-Image /RestoreHealth ثم sfc /scannow.') }
    if (Pending-Reboot) { AddF 'warn' (TT 'A restart is pending' 'هناك إعادة تشغيل معلّقة') '' (TT 'Restart, then check updates again.' 'أعد التشغيل ثم افحص التحديثات.') }
}
switch -Regex ($symptom) {
    '^slow$'    { Chk-Perf; Chk-Disk }
    '^net$'     { Chk-Net }
    '^printer$' { Chk-Printer }
    '^disk$'    { Chk-Disk }
    '^crash$'   { Chk-Crash }
    '^update$'  { Chk-Update }
    default     { Chk-Perf; Chk-Disk; Chk-Crash; Chk-Update; Chk-Net }
}
Prog 95 (TT 'Preparing the report' 'تجهيز التقرير')
$order = @{ bad = 0; warn = 1; info = 2; ok = 3 }
$sevTxt = @{ bad = (TT 'Problem' 'مشكلة'); warn = (TT 'Warning' 'تنبيه'); info = (TT 'Info' 'معلومة'); ok = (TT 'OK' 'سليم') }
$rows = @($script:fx | Sort-Object { $order[$_.sev] } | ForEach-Object { , @($sevTxt[$_.sev], $_.t, $(if ($_.why) { $_.why } else { '-' }), $(if ($_.todo) { $_.todo } else { '-' })) })
Add-Section (TT 'Findings' 'النتائج') @((TT 'Status' 'الحالة'), (TT 'Finding' 'الملاحظة'), (TT 'What it means' 'معناها'), (TT 'What to do' 'المطلوب')) $rows
if ($script:ms.Count) { Add-Section (TT 'Measurements' 'القياسات') @((TT 'Item' 'البند'), (TT 'Value' 'القيمة')) $script:ms }
$bads = @($script:fx | Where-Object { $_.sev -eq 'bad' }); $warns = @($script:fx | Where-Object { $_.sev -eq 'warn' })
if ($bads.Count) { Add-Verdict (TT 'Most likely cause' 'السبب الأرجح') 'bad' (($bads | Select-Object -First 2 | ForEach-Object { $_.t }) -join ' | ') }
elseif ($warns.Count) { Add-Verdict (TT 'Most likely cause' 'السبب الأرجح') 'warn' (($warns | Select-Object -First 2 | ForEach-Object { $_.t }) -join ' | ') }
else { Add-Verdict (TT 'Result' 'النتيجة') 'ok' (TT 'No obvious problem was found by these checks.' 'لم تجد هذه الفحوصات مشكلة واضحة.') }
Add-Verdict (TT 'Note' 'ملاحظة') 'info' (TT 'This is a rule-based diagnosis: it checks known causes. It does not replace a hands-on check of the hardware.' 'هذا تشخيص قائم على قواعد: يفحص الأسباب المعروفة، ولا يغني عن فحص الجهاز عملياً.')
'@
$tb_license = @'
$res.title = 'Windows & Office Licensing'
$action = [string]$opts.action
$slmgr = Join-Path $env:SystemRoot 'System32\slmgr.vbs'
function Cs([string]$script, $arguments) { try { return ((& cscript.exe //nologo $script @arguments 2>&1 | Out-String) -replace '\s+', ' ').Trim() } catch { return $_.Exception.Message } }
$ospp = $null
foreach ($b in $env:ProgramFiles, ${env:ProgramFiles(x86)}) { foreach ($v in 'Office16', 'Office15', 'Office14') { foreach ($sub in "Microsoft Office\$v", "Microsoft Office\root\$v") { $p = Join-Path $b "$sub\OSPP.VBS"; if (-not $ospp -and (Test-Path -LiteralPath $p)) { $ospp = $p } } } }
$keyRx = '^[A-Z0-9]{5}(-[A-Z0-9]{5}){4}$'
$out = @()
function Need-Key { $k = ([string]$opts.key).Trim().ToUpper(); if ($k -notmatch $keyRx) { throw 'The product key must look like XXXXX-XXXXX-XXXXX-XXXXX-XXXXX.' }; return $k }
Prog 15 'Working'
switch ($action) {
    'install_key'     { $k = Need-Key; $out += ,@('Install Windows key', (Cs $slmgr @('/ipk', $k))); Prog 50 'Activating online'; $out += ,@('Activate', (Cs $slmgr @('/ato'))) }
    'activate'        { $out += ,@('Activate Windows', (Cs $slmgr @('/ato'))) }
    'set_kms'         { $h = ([string]$opts.host).Trim(); if ($h -notmatch '^[A-Za-z0-9][A-Za-z0-9.\-]*(:\d{2,5})?$') { throw 'Enter a valid KMS host name or IP (optionally with :port).' }; $out += ,@("Use KMS host $h", (Cs $slmgr @('/skms', $h))); Prog 50 'Activating'; $out += ,@('Activate', (Cs $slmgr @('/ato'))) }
    'clear_kms'       { $out += ,@('Clear KMS host', (Cs $slmgr @('/ckms'))) }
    'office_key'      { if (-not $ospp) { throw 'Office (OSPP.VBS) was not found on this PC.' }; $k = Need-Key; $out += ,@('Install Office key', (Cs $ospp @("/inpkey:$k"))); Prog 50 'Activating'; $out += ,@('Activate Office', (Cs $ospp @('/act'))) }
    'office_activate' { if (-not $ospp) { throw 'Office (OSPP.VBS) was not found on this PC.' }; $out += ,@('Activate Office', (Cs $ospp @('/act'))) }
    'office_host'     { if (-not $ospp) { throw 'Office (OSPP.VBS) was not found on this PC.' }; $h = ([string]$opts.host).Trim(); if ($h -notmatch '^[A-Za-z0-9][A-Za-z0-9.\-]*$') { throw 'Enter a valid KMS host name or IP.' }; $out += ,@("Use KMS host $h for Office", (Cs $ospp @("/sethst:$h"))); $out += ,@('Activate Office', (Cs $ospp @('/act'))) }
}
if ($out.Count) { Add-Section 'Command output' @('Action', 'Result') $out }

Prog 65 'Reading Windows license'
$map = @{ 0 = 'Unlicensed'; 1 = 'Licensed'; 2 = 'Initial grace period'; 3 = 'Additional grace period'; 4 = 'Non-genuine grace'; 5 = 'Notification'; 6 = 'Extended grace' }
$rows = @(); $licensed = $false
foreach ($p in @(Safe-Cim 'SoftwareLicensingProduct' | Where-Object { $_.ApplicationId -eq '55c92734-d682-4d71-983e-d6ec3f16059f' -and $_.PartialProductKey })) {
    $st1 = $map[[int]$p.LicenseStatus]; if ($p.LicenseStatus -eq 1) { $licensed = $true }
    $rows += ,@('Edition', (S $p.Name)); $rows += ,@('Status', (S $st1)); $rows += ,@('Channel', (S $p.ProductKeyChannel)); $rows += ,@('Key (last 5)', (S $p.PartialProductKey))
    if ($p.KeyManagementServiceMachine) { $rows += ,@('KMS host', "$($p.KeyManagementServiceMachine):$($p.KeyManagementServicePort)") }
    if ($p.GracePeriodRemaining -gt 0) { $rows += ,@('Grace remaining', ("{0} days" -f [math]::Round($p.GracePeriodRemaining / 1440, 0))) }
}
$xpr = Cs $slmgr @('/xpr'); if ($xpr) { $rows += ,@('Expiry', (Trunc $xpr 160)) }
if ($rows.Count) { Add-Section 'Windows license' @('Item', 'Value') $rows }
if ($licensed) { Add-Verdict 'Windows' 'ok' 'Windows is permanently or currently licensed and activated.' } elseif ($rows.Count) { Add-Verdict 'Windows' 'warn' 'Windows is not activated. Enter a valid product key or point to your organization KMS server.' } else { Add-Verdict 'Windows' 'info' 'The Windows license state could not be read.' }

Prog 85 'Reading Office license'
if ($ospp) {
    $txt = & cscript.exe //nologo $ospp /dstatus 2>&1 | Out-String
    $orows = @(); $cur = @{}
    foreach ($line in ($txt -split "`r?`n")) {
        if ($line -match '^LICENSE NAME:\s*(.+)$') { if ($cur.n) { $orows += ,@($cur.n, (S $cur.s), (S $cur.k)) }; $cur = @{ n = $matches[1].Trim() } }
        elseif ($line -match '^LICENSE STATUS:\s*-+(.+?)-+$') { $cur.s = $matches[1].Trim() }
        elseif ($line -match 'Last 5 characters of installed product key:\s*(\S+)') { $cur.k = $matches[1] }
    }
    if ($cur.n) { $orows += ,@($cur.n, (S $cur.s), (S $cur.k)) }
    if ($orows.Count) { Add-Section 'Office licenses' @('Product', 'Status', 'Key (last 5)') $orows; $okOffice = @($orows | Where-Object { $_[1] -match 'LICENSED' -and $_[1] -notmatch 'UNLICENSED' }).Count; if ($okOffice) { Add-Verdict 'Office' 'ok' 'Office is licensed.' } else { Add-Verdict 'Office' 'warn' 'Office is not activated.' } }
    else { Add-Verdict 'Office' 'info' 'No Office license information was returned.' }
} else { Add-Verdict 'Office' 'info' 'Microsoft Office (volume / retail via OSPP) was not detected. Microsoft 365 apps activate by signing in.' }
'@
$tb_drivers = @'
$res.title = 'Drivers'
$action = [string]$opts.action
if (-not $action) { $action = 'scan' }
$buildNo = [int][Environment]::OSVersion.Version.Build

$errMap = @{ 1 = 'Not configured correctly'; 3 = 'Driver corrupted'; 10 = 'Device cannot start'; 12 = 'Resource conflict'; 14 = 'Restart required'; 18 = 'Reinstall the driver'; 19 = 'Registry problem'; 21 = 'Being removed'; 22 = 'Disabled'; 24 = 'Not present or not working'; 28 = 'Driver not installed'; 31 = 'Not working properly'; 32 = 'Driver disabled'; 33 = 'Resources cannot be determined'; 34 = 'Manual configuration needed'; 35 = 'Firmware table problem'; 37 = 'Driver failed to initialize'; 38 = 'Previous instance still in memory'; 39 = 'Driver corrupted or missing'; 40 = 'Registry access problem'; 41 = 'Loaded but hardware not found'; 42 = 'Duplicate device'; 43 = 'Stopped after reporting problems'; 44 = 'Stopped by an app or service'; 45 = 'Device not connected'; 46 = 'Windows is shutting down'; 47 = 'Prepared for safe removal'; 48 = 'Driver blocked'; 49 = 'Registry too large'; 52 = 'Unsigned driver' }
$ignoreCodes = @(22, 24, 45, 47)

function To-Date($v) {
    if ($v -is [datetime]) { return $v }
    if ($v) { try { return [Management.ManagementDateTimeConverter]::ToDateTime([string]$v) } catch {} }
    return $null
}
function Get-ProblemDevices {
    $out = @()
    foreach ($d in @(Safe-Cim 'Win32_PnPEntity')) {
        $c = 0; try { $c = [int]$d.ConfigManagerErrorCode } catch {}
        if ($c -ne 0) { $out += $d }
    }
    return $out
}
function Search-WuDrivers {
    $sess = New-Object -ComObject Microsoft.Update.Session
    try { $sess.ClientApplicationID = 'JupiterOX' } catch {}
    $sr = $sess.CreateUpdateSearcher()
    try { $sr.ServerSelection = 2 } catch {}
    $r = $sr.Search("IsInstalled=0 and Type='Driver' and IsHidden=0")
    $list = @(); foreach ($x in $r.Updates) { $list += $x }
    return @{ session = $sess; updates = $list }
}
function Scan-Hardware {
    if ($buildNo -ge 10240) { $o = & pnputil.exe /scan-devices 2>&1 | Out-String; return ($LASTEXITCODE -eq 0) }
    return $false
}

if ($action -eq 'scan') {
    Prog 4 'Reading system'
    $os = Safe-Cim 'Win32_OperatingSystem' | Select-Object -First 1
    $cs = Safe-Cim 'Win32_ComputerSystem' | Select-Object -First 1
    $bios = Safe-Cim 'Win32_BIOS' | Select-Object -First 1
    $bb = Safe-Cim 'Win32_BaseBoard' | Select-Object -First 1
    $bd = To-Date $bios.ReleaseDate
    $rows = @()
    if ($os) { $rows += ,@('Windows', "$($os.Caption) (build $($os.BuildNumber), $($os.OSArchitecture))") }
    if ($cs) { $rows += ,@('Computer', ("$($cs.Manufacturer) $($cs.Model)").Trim()) }
    if ($bb) { $rows += ,@('Motherboard', ("$($bb.Manufacturer) $($bb.Product)").Trim()) }
    if ($bios) { $rows += ,@('BIOS / UEFI', ("$($bios.SMBIOSBIOSVersion)" + $(if ($bd) { '  (' + $bd.ToString('yyyy-MM-dd') + ')' } else { '' }))) }
    if ($rows.Count) { Add-Section 'System' @('Item', 'Value') $rows 'Use the model and motherboard names above when downloading drivers from the manufacturer website.' }

    Prog 18 'Looking for devices with driver problems'
    $probRows = @(); $ignRows = @(); $badCount = 0
    foreach ($d in @(Get-ProblemDevices)) {
        $c = [int]$d.ConfigManagerErrorCode
        $nm = $d.Name; if (-not $nm) { $nm = 'Unknown device' }
        $hw = ''; if ($d.HardwareID) { $hw = @($d.HardwareID)[0] }
        $meaning = $errMap[$c]; if (-not $meaning) { $meaning = 'See Device Manager' }
        $row = @($nm, (S $d.PNPClass), (S $hw), "$c", $meaning)
        if ($ignoreCodes -contains $c) { $ignRows += ,$row } else { $probRows += ,$row; $badCount++ }
    }
    if ($probRows.Count) { Add-Section 'Devices with driver problems' @('Device', 'Class', 'Hardware ID', 'Code', 'Meaning') $probRows 'Search the hardware ID on the Microsoft Update Catalog or the manufacturer site, or run Install from Windows Update.'
        Add-Verdict 'Missing / faulty drivers' 'bad' "$badCount device(s) have a driver problem." }
    else { Add-Verdict 'Missing / faulty drivers' 'ok' 'All devices work. No missing drivers were detected.' }
    if ($ignRows.Count) { Add-Section 'Disabled or disconnected devices' @('Device', 'Class', 'Hardware ID', 'Code', 'Meaning') $ignRows }

    Prog 38 'Reading installed drivers (this can take a moment)'
    $inv = @(); $oldCount = 0; $seen = @{}
    $important = 'DISPLAY|NET|MEDIA|BLUETOOTH|SCSIADAPTER|HDC|USB|HIDCLASS|FIRMWARE|BIOS|SYSTEM|CAMERA|IMAGE|PRINTQUEUE|BATTERY|SENSOR'
    $now = Get-Date
    foreach ($d in @(Safe-Cim 'Win32_PnPSignedDriver')) {
        if (-not $d.DeviceName -or -not $d.DriverVersion) { continue }
        if ("$($d.DriverProviderName)" -match '^Microsoft') { continue }
        $key = "$($d.DeviceName)|$($d.DriverVersion)"; if ($seen.ContainsKey($key)) { continue }; $seen[$key] = 1
        $dt = To-Date $d.DriverDate
        $age = $null; if ($dt) { $age = [math]::Round(($now - $dt).TotalDays / 365.25, 1) }
        $flag = '-'; $sortAge = 0
        if ($age -ne $null) { $sortAge = $age; $flag = "$age y"; if ($age -ge 3 -and "$($d.DeviceClass)" -match $important) { $flag = "$age y  (old)"; $oldCount++ } }
        $inv += [pscustomobject]@{ Age = $sortAge; Row = @((S $d.DeviceName), (S $d.DeviceClass), (S $d.DriverProviderName), (S $d.DriverVersion), $(if ($dt) { $dt.ToString('yyyy-MM-dd') } else { '-' }), $flag) }
    }
    $invRows = @(); foreach ($x in @($inv | Sort-Object Age -Descending | Select-Object -First 80)) { $invRows += ,$x.Row }
    if ($invRows.Count) { Add-Section 'Third-party drivers (oldest first)' @('Device', 'Class', 'Provider', 'Version', 'Date', 'Age') $invRows 'Showing the 80 oldest non-Microsoft drivers. Drivers older than 3 years in key device classes are marked (old).' }
    if ($oldCount) { Add-Verdict 'Driver age' 'warn' "$oldCount important driver(s) are 3 years old or older. Check the manufacturer for newer versions." } else { Add-Verdict 'Driver age' 'ok' 'No outdated drivers found in the key device classes.' }

    Prog 70 'Checking Windows Update for drivers'
    try {
        $w = Search-WuDrivers
        $wr = @(); foreach ($u in $w.updates) {
            $vd = ''; try { $vd = ([datetime]$u.DriverVerDate).ToString('yyyy-MM-dd') } catch {}
            $wr += ,@((Trunc $u.Title 100), (S $u.DriverClass), (S $u.DriverManufacturer), (S $vd), (Fmt-Size ([double]$u.MaxDownloadSize)))
        }
        if ($wr.Count) { Add-Section 'Drivers available on Windows Update' @('Title', 'Class', 'Provider', 'Version date', 'Size') $wr; Add-Verdict 'Windows Update' 'info' "$($wr.Count) driver(s) are ready to install from Windows Update." }
        else { Add-Verdict 'Windows Update' 'ok' 'Windows Update has no pending drivers for this PC.' }
    } catch { Add-Verdict 'Windows Update' 'info' ('Could not query Windows Update: ' + $_.Exception.Message) }
}
elseif ($action -eq 'install_wu') {
    Prog 2 'Preparing'
    $svc = Get-Service -Name wuauserv -ErrorAction SilentlyContinue
    if ($svc -and "$($svc.StartType)" -eq 'Disabled') { throw 'The Windows Update service (wuauserv) is disabled. Enable it, then run this again.' }
    if ($svc -and "$($svc.Status)" -ne 'Running') { Start-Service -Name wuauserv -ErrorAction SilentlyContinue }
    $before = @(Get-ProblemDevices | Where-Object { $ignoreCodes -notcontains [int]$_.ConfigManagerErrorCode }).Count

    if ($opts.restorePoint -and (Get-Command Checkpoint-Computer -ErrorAction SilentlyContinue)) {
        Prog 5 'Creating a restore point'
        try { Enable-ComputerRestore -Drive ($env:SystemDrive + '\') -ErrorAction Stop } catch {}
        try { Checkpoint-Computer -Description 'JupiterOX - before driver install' -RestorePointType MODIFY_SETTINGS -ErrorAction Stop; Add-Verdict 'Restore point' 'ok' 'A system restore point was requested before installing drivers.' }
        catch { Add-Verdict 'Restore point' 'info' ('No restore point was created: ' + (Trunc $_.Exception.Message 120)) }
    }

    Prog 10 'Searching Windows Update for drivers'
    $w = Search-WuDrivers; $sess = $w.session; $list = @($w.updates)
    if ($list.Count -eq 0) { Add-Verdict 'Windows Update' 'ok' 'No pending drivers were found. Everything is up to date.' }
    else {
        $n = $list.Count; $i = 0; $rows = @(); $okCount = 0; $reboot = $false
        foreach ($u in $list) {
            if (Test-Cancel) { break }
            $i++; $base = 12 + 78.0 * ($i - 1) / $n; $stepSz = 78.0 / $n
            Prog $base "Downloading ($i of $n)" (Trunc $u.Title 90)
            try {
                if (-not $u.EulaAccepted) { $u.AcceptEula() }
                $coll = New-Object -ComObject Microsoft.Update.UpdateColl
                [void]$coll.Add($u)
                $dl = $sess.CreateUpdateDownloader(); $dl.Updates = $coll; [void]$dl.Download()
                Prog ($base + $stepSz * 0.5) "Installing ($i of $n)" (Trunc $u.Title 90)
                $inst = $sess.CreateUpdateInstaller(); $inst.Updates = $coll
                $ir = $inst.Install()
                $code = [int]$ir.ResultCode
                $txt = switch ($code) { 2 { 'Installed' } 3 { 'Installed with errors' } 4 { 'Failed' } 5 { 'Aborted' } default { "Result code $code" } }
                if ($code -eq 2 -or $code -eq 3) { $okCount++ }
                $rb = 'No'; if ($ir.RebootRequired) { $rb = 'Yes'; $reboot = $true }
                $rows += ,@((Trunc $u.Title 90), $txt, $rb)
            } catch { $rows += ,@((Trunc $u.Title 90), ('Error: ' + (Trunc $_.Exception.Message 80)), '-') }
        }
        Add-Section 'Driver installation results' @('Driver', 'Result', 'Restart needed') $rows
        if ($okCount -eq $n) { Add-Verdict 'Installation' 'ok' "All $n driver(s) were installed." }
        elseif ($okCount -gt 0) { Add-Verdict 'Installation' 'warn' "$okCount of $n driver(s) were installed. Review the table below." }
        else { Add-Verdict 'Installation' 'bad' 'No driver could be installed. Review the table below.' }
        if ($reboot) { Add-Verdict 'Restart' 'warn' 'A restart is required to finish installing the drivers.' }
        $res.extra.reboot = $reboot
    }
    Prog 94 'Scanning for hardware changes'
    [void](Scan-Hardware)
    $after = @(Get-ProblemDevices | Where-Object { $ignoreCodes -notcontains [int]$_.ConfigManagerErrorCode }).Count
    Add-Verdict 'Devices with problems' $(if ($after -eq 0) { 'ok' } else { 'warn' }) "Before: $before   After: $after"
}
elseif ($action -eq 'backup') {
    $stamp = 'Drivers-Backup-' + (Get-Date -Format 'yyyyMMdd-HHmm')
    $root = ([string]$opts.dest).Trim().Trim('"'); if (-not $root) { $root = $dataDir }
    $dest = Join-Path $root $stamp
    [void][IO.Directory]::CreateDirectory($dest)
    if (-not (Test-Path -LiteralPath $dest)) { throw "Cannot create the destination folder: $dest" }
    Prog 6 'Exporting drivers' $dest
    $ok = $false
    if ($buildNo -ge 9200) {
        $total = [math]::Max(1, @(Get-ChildItem -LiteralPath (Join-Path $env:SystemRoot 'INF') -Filter 'oem*.inf' -ErrorAction SilentlyContinue).Count)
        $pr = Start-Process -FilePath dism.exe -ArgumentList @('/online', '/export-driver', ('/destination:"{0}"' -f $dest)) -WindowStyle Hidden -PassThru
        while ($pr -and -not $pr.HasExited) {
            if (Test-Cancel) { try { $pr.Kill() } catch {}; break }
            $cnt = @(Get-ChildItem -LiteralPath $dest -Directory -ErrorAction SilentlyContinue).Count
            Prog (8 + [math]::Min(80, 80.0 * $cnt / $total)) 'Exporting drivers' "$cnt of about $total packages"
            Start-Sleep -Milliseconds 600
        }
        if ($pr -and $pr.HasExited -and $pr.ExitCode -eq 0) { $ok = $true }
        if (-not $ok -and -not $script:cancelled -and (Get-Command Export-WindowsDriver -ErrorAction SilentlyContinue)) {
            Prog 40 'Retrying with Export-WindowsDriver'
            try { [void](Export-WindowsDriver -Online -Destination $dest -ErrorAction Stop); $ok = $true } catch {}
        }
    }
    if (-not $ok -and -not $script:cancelled) {
        Prog 40 'Copying the driver store' 'FileRepository'
        robocopy (Join-Path $env:SystemRoot 'System32\DriverStore\FileRepository') $dest /E /R:0 /W:0 /NFL /NDL /NJH /NJS | Out-Null
        if ($LASTEXITCODE -lt 8) { $ok = $true }
    }
    if (-not $script:cancelled) {
        $pk = @(Get-ChildItem -LiteralPath $dest -Directory -ErrorAction SilentlyContinue).Count
        $bytes = 0; $m = Get-ChildItem -LiteralPath $dest -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum; if ($m.Sum) { $bytes = [double]$m.Sum }
        $zipNote = 'No'
        if ($opts.zip -and $pk -gt 0) {
            Prog 90 'Compressing the backup'
            try { Add-Type -AssemblyName System.IO.Compression.FileSystem; $zp = $dest + '.zip'; [IO.Compression.ZipFile]::CreateFromDirectory($dest, $zp); $zipNote = $zp } catch { $zipNote = 'Failed: ' + (Trunc $_.Exception.Message 80) }
        }
        Add-Section 'Backup' @('Item', 'Value') @(@('Location', $dest), @('Driver packages', "$pk"), @('Size', (Fmt-Size $bytes)), @('ZIP file', $zipNote)) 'Restore this folder later with the Restore action, or with: pnputil /add-driver "folder\*.inf" /subdirs /install'
        if ($ok -and $pk -gt 0) { Add-Verdict 'Driver backup' 'ok' "$pk driver package(s) exported ($(Fmt-Size $bytes))." } else { Add-Verdict 'Driver backup' 'bad' 'The export finished without any driver package. Check that you are running as administrator.' }
        $res.extra.dest = $dest
    }
}
elseif ($action -eq 'restore') {
    $p = ([string]$opts.path).Trim().Trim('"')
    if (-not $p -or -not (Test-Path -LiteralPath $p)) { throw 'Choose a folder that contains the drivers (.inf files).' }
    Prog 3 'Searching for driver files' $p
    $infs = @(Get-ChildItem -LiteralPath $p -Filter *.inf -Recurse -File -ErrorAction SilentlyContinue)
    if ($infs.Count -eq 0) { throw 'No .inf driver files were found in that folder.' }
    $n = $infs.Count; $i = 0; $okCount = 0; $fail = @(); $reboot = $false
    foreach ($f in $infs) {
        if (Test-Cancel) { break }
        $i++; Prog (5 + 90.0 * $i / $n) 'Installing drivers' ("$i of $n   " + $f.Name)
        if ($buildNo -ge 10240) { $o = & pnputil.exe /add-driver $f.FullName /install 2>&1 | Out-String } else { $o = & pnputil.exe -i -a $f.FullName 2>&1 | Out-String }
        $ec = $LASTEXITCODE
        if ($ec -eq 0 -or $ec -eq 259) { $okCount++ } elseif ($ec -eq 3010) { $okCount++; $reboot = $true } else { $fail += ,@($f.Name, "exit code $ec", (Trunc $o 90)) }
    }
    Add-Section 'Restore summary' @('Item', 'Value') @(@('Folder', $p), @('Driver files found', "$n"), @('Installed / added', "$okCount"), @('Failed', "$($fail.Count)"))
    if ($fail.Count) { Add-Section 'Drivers that failed' @('File', 'Result', 'Details') ($fail | Select-Object -First 60) 'Failures are common for drivers that do not match any hardware in this PC.' }
    if ($okCount -gt 0) { Add-Verdict 'Driver restore' $(if ($fail.Count -eq 0) { 'ok' } else { 'warn' }) "$okCount of $n driver package(s) were added to Windows." } else { Add-Verdict 'Driver restore' 'bad' 'No driver package could be installed.' }
    if ($reboot) { Add-Verdict 'Restart' 'warn' 'A restart is required to finish the installation.' }
    Prog 97 'Scanning for hardware changes'
    [void](Scan-Hardware)
}
elseif ($action -eq 'rescan') {
    Prog 30 'Scanning for hardware changes'
    $okScan = Scan-Hardware
    $left = @(Get-ProblemDevices | Where-Object { $ignoreCodes -notcontains [int]$_.ConfigManagerErrorCode }).Count
    if ($okScan) { Add-Verdict 'Hardware scan' 'ok' "Scan completed. Devices still with problems: $left." } else { Add-Verdict 'Hardware scan' 'info' 'This Windows version does not support an automatic scan. Open Device Manager and choose Action > Scan for hardware changes.' }
}
else { throw 'Unknown driver action.' }
'@

$eraserCs = @'
using System;
using System.Collections.Generic;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using Microsoft.Win32.SafeHandles;

namespace SF
{
    public static class Eraser
    {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct FindData
        {
            public uint Attr;
            public uint CLo, CHi, ALo, AHi, WLo, WHi;
            public uint SizeHigh, SizeLow, Res0, Res1;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 260)] public string Name;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 14)] public string Alt;
        }
        [StructLayout(LayoutKind.Sequential)]
        struct RmUnique { public int Pid; public System.Runtime.InteropServices.ComTypes.FILETIME Start; }
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        struct RmInfo
        {
            public RmUnique Process;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 256)] public string AppName;
            [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 64)] public string Service;
            public int AppType;
            public uint AppStatus;
            public uint SessionId;
            [MarshalAs(UnmanagedType.Bool)] public bool Restartable;
        }

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern IntPtr FindFirstFileExW(string name, int infoLevel, out FindData data, int searchOp, IntPtr filter, int flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool FindNextFileW(IntPtr h, out FindData data);
        [DllImport("kernel32.dll")]
        static extern bool FindClose(IntPtr h);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool DeleteFileW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool RemoveDirectoryW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool SetFileAttributesW(string path, uint attr);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern uint GetFileAttributesW(string path);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern bool MoveFileExW(string src, string dst, uint flags);
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern SafeFileHandle CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr tmpl);
        [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
        static extern int RmStartSession(out uint h, int flags, string key);
        [DllImport("rstrtmgr.dll")]
        static extern int RmEndSession(uint h);
        [DllImport("rstrtmgr.dll", CharSet = CharSet.Unicode)]
        static extern int RmRegisterResources(uint h, uint nFiles, string[] files, uint nApps, RmUnique[] apps, uint nSvc, string[] svc);
        [DllImport("rstrtmgr.dll")]
        static extern int RmGetList(uint h, out uint needed, ref uint count, [In, Out] RmInfo[] info, out uint reasons);

        static readonly IntPtr Invalid = new IntPtr(-1);
        public static volatile bool Cancel;
        public static volatile bool Busy;
        public static long Bytes, Files, Dirs, FailedCount, Reparse;
        public static string Current = "";
        static List<string> failures = new List<string>();

        static string LP(string p)
        {
            if (p.StartsWith("\\\\?\\")) return p;
            if (p.StartsWith("\\\\")) return "\\\\?\\UNC\\" + p.Substring(2);
            return "\\\\?\\" + p;
        }

        public static void Reset()
        {
            Bytes = 0; Files = 0; Dirs = 0; FailedCount = 0; Reparse = 0; Cancel = false; Current = "";
            lock (failures) { failures.Clear(); }
        }

        public static string[] Failures() { lock (failures) { return failures.ToArray(); } }

        static void Fail(string path, int err)
        {
            lock (failures) { FailedCount++; if (failures.Count < 5000) failures.Add(err.ToString() + "|" + path); }
        }

        // 0 = not found, 1 = file, 2 = folder
        public static int Exists(string p)
        {
            uint a = GetFileAttributesW(LP(p));
            if (a == 0xFFFFFFFFu) return 0;
            return (a & 0x10u) != 0 ? 2 : 1;
        }

        public static void MeasureAll(string[] roots)
        {
            foreach (string r in roots) { if (Cancel) break; Measure(r); }
        }

        static void Measure(string root)
        {
            uint a = GetFileAttributesW(LP(root));
            if (a == 0xFFFFFFFFu) return;
            if ((a & 0x10u) == 0)
            {
                FindData fd;
                IntPtr fh = FindFirstFileExW(LP(root), 1, out fd, 0, IntPtr.Zero, 0);
                if (fh != Invalid) { FindClose(fh); Bytes += ((long)fd.SizeHigh << 32) | fd.SizeLow; Files++; }
                return;
            }
            if ((a & 0x400u) != 0) { Reparse++; return; }
            Stack<string> stack = new Stack<string>();
            stack.Push(root.TrimEnd('\\'));
            while (stack.Count > 0 && !Cancel)
            {
                string dir = stack.Pop();
                Dirs++;
                FindData d;
                IntPtr h = FindFirstFileExW(LP(dir) + "\\*", 1, out d, 0, IntPtr.Zero, 2);
                if (h == Invalid) continue;
                do
                {
                    string n = d.Name;
                    if (n == "." || n == "..") continue;
                    if ((d.Attr & 0x10u) != 0)
                    {
                        if ((d.Attr & 0x400u) != 0) { Reparse++; continue; }
                        stack.Push(dir + "\\" + n);
                    }
                    else { Bytes += ((long)d.SizeHigh << 32) | d.SizeLow; Files++; }
                } while (FindNextFileW(h, out d));
                FindClose(h);
            }
        }

        public static void StartDelete(string[] roots, int passes)
        {
            Busy = true;
            Thread t = new Thread(delegate()
            {
                try { foreach (string r in roots) { if (Cancel) break; DeleteOne(r, passes); } }
                catch (Exception ex) { Fail("engine: " + ex.GetType().Name + ": " + ex.Message, -1); }
                finally { Busy = false; }
            });
            t.IsBackground = true; t.Start();
        }

        // Deletes a file, a folder tree, or a link (a link is removed, never followed). 0 = done
        public static int DeleteOne(string path, int passes)
        {
            string p = path;
            if (p.Length > 3) p = p.TrimEnd('\\');
            uint a = GetFileAttributesW(LP(p));
            if (a == 0xFFFFFFFFu) return 2;
            if ((a & 0x10u) == 0)
            {
                long size = 0;
                FindData fd;
                IntPtr h = FindFirstFileExW(LP(p), 1, out fd, 0, IntPtr.Zero, 0);
                if (h != Invalid) { FindClose(h); size = ((long)fd.SizeHigh << 32) | fd.SizeLow; }
                if (DelFile(p, size, passes)) { Bytes += size; Files++; return 0; }
                return -1;
            }
            if ((a & 0x400u) != 0)
            {
                if (RemoveDir(p)) { Dirs++; return 0; }
                Fail(p, Marshal.GetLastWin32Error());
                return -1;
            }
            return DeleteDir(p, passes, true) ? 0 : 1;
        }

        static bool DelFile(string full, long size, int passes)
        {
            string lp = LP(full);
            string orig = full;
            SetFileAttributesW(lp, 0x80);
            if (passes > 0 && size > 0) { try { Shred(lp, size, passes); } catch { } }
            if (passes > 0)
            {
                int cut = full.LastIndexOf('\\');
                if (cut > 0)
                {
                    string rn = full.Substring(0, cut) + "\\" + Guid.NewGuid().ToString("N");
                    if (MoveFileExW(lp, LP(rn), 0u)) { lp = LP(rn); full = rn; }
                }
            }
            if (DeleteFileW(lp)) return true;
            int werr = Marshal.GetLastWin32Error();
            if (full != orig && MoveFileExW(lp, LP(orig), 0u)) full = orig;
            Fail(full, werr);
            return false;
        }

        static void Shred(string lp, long size, int passes)
        {
            using (SafeFileHandle h = CreateFileW(lp, 0x40000000u, 0u, IntPtr.Zero, 3u, 0x80000000u, IntPtr.Zero))
            {
                if (h.IsInvalid) return;
                using (FileStream fs = new FileStream(h, FileAccess.Write, 1, false))
                {
                    byte[] buf = new byte[1048576];
                    RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider();
                    for (int p = 0; p < passes && !Cancel; p++)
                    {
                        fs.Position = 0;
                        long left = size;
                        while (left > 0 && !Cancel)
                        {
                            int n = (int)Math.Min((long)buf.Length, left);
                            if (p % 2 == 0) rng.GetBytes(buf); else Array.Clear(buf, 0, buf.Length);
                            fs.Write(buf, 0, n);
                            left -= n;
                        }
                        fs.Flush();
                    }
                }
            }
        }

        static bool RemoveDir(string p)
        {
            string lp = LP(p);
            if (RemoveDirectoryW(lp)) return true;
            SetFileAttributesW(lp, 0x80);
            return RemoveDirectoryW(lp);
        }

        static bool DeleteDir(string dir, int passes, bool removeSelf)
        {
            bool allGone = true;
            List<string> subdirs = new List<string>();
            List<string> links = new List<string>();
            FindData d;
            IntPtr h = FindFirstFileExW(LP(dir) + "\\*", 1, out d, 0, IntPtr.Zero, 2);
            if (h != Invalid)
            {
                do
                {
                    if (Cancel) break;
                    string n = d.Name;
                    if (n == "." || n == "..") continue;
                    string full = dir + "\\" + n;
                    if ((d.Attr & 0x10u) != 0)
                    {
                        if ((d.Attr & 0x400u) != 0) links.Add(full); else subdirs.Add(full);
                    }
                    else
                    {
                        long size = ((long)d.SizeHigh << 32) | d.SizeLow;
                        Current = n;
                        if (DelFile(full, size, passes)) { Bytes += size; Files++; } else allGone = false;
                    }
                } while (FindNextFileW(h, out d));
                FindClose(h);
            }
            foreach (string l in links)
            {
                if (RemoveDir(l)) Dirs++;
                else { allGone = false; Fail(l, Marshal.GetLastWin32Error()); }
            }
            foreach (string s in subdirs)
            {
                if (Cancel) break;
                if (!DeleteDir(s, passes, true)) allGone = false;
            }
            if (removeSelf && allGone && !Cancel)
            {
                if (RemoveDir(dir)) Dirs++;
                else { allGone = false; Fail(dir, Marshal.GetLastWin32Error()); }
            }
            else if (removeSelf) allGone = false;
            return allGone;
        }

        // ---- Overwrite the free space of a drive (replaces cipher /w: real progress, cancel, always cleans up)
        public static volatile bool WipeBusy;
        public static long WipeDone, WipeTotal;
        public static string WipeErr = "";

        static void RemoveWipeDir(string dir)
        {
            try
            {
                foreach (string f in Directory.GetFiles(dir)) { string lf = LP(f); SetFileAttributesW(lf, 0x80); DeleteFileW(lf); }
                RemoveDirectoryW(LP(dir));
            }
            catch { }
        }

        public static void StartWipe(string drive)
        {
            WipeBusy = true; WipeDone = 0; WipeTotal = 0; WipeErr = "";
            Thread t = new Thread(delegate()
            {
                string dir = null;
                try
                {
                    string root = drive.Substring(0, 1).ToUpper() + ":\\";
                    DriveInfo di = new DriveInfo(root);
                    try { foreach (string old in Directory.GetDirectories(root, "JupiterOX_wipe_*")) RemoveWipeDir(old); } catch { }
                    long reserve = Math.Max(64L * 1048576L, di.TotalSize / 200L);
                    long free = di.AvailableFreeSpace;
                    WipeTotal = Math.Max(0L, free - reserve);
                    if (WipeTotal <= 0) return;
                    dir = root + "JupiterOX_wipe_" + Guid.NewGuid().ToString("N");
                    Directory.CreateDirectory(dir);
                    byte[] buf = new byte[4 * 1048576];
                    RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider();
                    int idx = 0;
                    bool full = false;
                    while (!Cancel && !full && WipeDone < WipeTotal)
                    {
                        long limit = Math.Min(1073741824L, WipeTotal - WipeDone);
                        long w = 0;
                        using (FileStream fs = new FileStream(dir + "\\w" + (idx++).ToString() + ".tmp", FileMode.Create, FileAccess.Write, FileShare.None, 1048576))
                        {
                            while (w < limit && !Cancel)
                            {
                                int n = (int)Math.Min((long)buf.Length, limit - w);
                                rng.GetBytes(buf);
                                try { fs.Write(buf, 0, n); }
                                catch (IOException) { full = true; break; }
                                w += n; WipeDone += n;
                            }
                            try { fs.Flush(); } catch (IOException) { full = true; }
                        }
                        try { if (di.AvailableFreeSpace <= reserve) full = true; } catch { }
                    }
                }
                catch (Exception ex) { WipeErr = ex.GetType().Name + ": " + ex.Message; }
                finally
                {
                    if (dir != null) RemoveWipeDir(dir);
                    WipeBusy = false;
                }
            });
            t.IsBackground = true; t.Start();
        }

        // Delete at the next restart (files first, then empty folders)
        public static bool ScheduleDelete(string path)
        {
            string p = path.Length >= 240 ? LP(path) : path;
            return MoveFileExW(p, null, 4u);
        }

        // Which programs hold these files open (Windows Restart Manager). Lines: pid|name|type|service
        public static string Lockers(string[] paths)
        {
            uint h;
            string key = Guid.NewGuid().ToString();
            if (RmStartSession(out h, 0, key) != 0) return "";
            StringBuilder sb = new StringBuilder();
            try
            {
                if (RmRegisterResources(h, (uint)paths.Length, paths, 0u, null, 0u, null) != 0) return "";
                uint need = 0, cnt = 0, reasons = 0;
                int r = RmGetList(h, out need, ref cnt, null, out reasons);
                if (r == 234 && need > 0)
                {
                    RmInfo[] info = new RmInfo[need];
                    cnt = need;
                    r = RmGetList(h, out need, ref cnt, info, out reasons);
                    if (r == 0)
                    {
                        for (int i = 0; i < cnt; i++)
                            sb.Append(info[i].Process.Pid).Append('|').Append(info[i].AppName).Append('|').Append(info[i].AppType).Append('|').Append(info[i].Service).Append('\n');
                    }
                }
            }
            finally { RmEndSession(h); }
            return sb.ToString();
        }
    }
}
'@

$diskCs = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Threading;
using Microsoft.Win32.SafeHandles;

namespace SF
{
    // Read-only surface scan of a volume or a physical disk. Nothing is ever written.
    public static class DiskScan
    {
        [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        static extern SafeFileHandle CreateFileW(string name, uint access, uint share, IntPtr sec, uint disp, uint flags, IntPtr tmpl);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern bool ReadFile(SafeFileHandle h, IntPtr buf, uint n, out uint read, IntPtr ov);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern bool SetFilePointerEx(SafeFileHandle h, long dist, out long np, uint method);
        [DllImport("kernel32.dll", SetLastError = true)]
        static extern bool DeviceIoControl(SafeFileHandle h, uint code, IntPtr inb, uint insz, out long outb, uint outsz, out uint ret, IntPtr ov);

        public static volatile bool Cancel;
        public static volatile bool Busy;
        public static long Total, Done, BadBytes, BadAreas, SlowAreas;
        public static long[] Buckets = new long[6];
        public static string Error = "";
        static List<string> bad = new List<string>();

        public static string GetBad() { lock (bad) { return string.Join("\n", bad.ToArray()); } }

        public static void Start(string dev, int block)
        {
            Cancel = false; Busy = true; Total = 0; Done = 0; BadBytes = 0; BadAreas = 0; SlowAreas = 0; Error = "";
            Buckets = new long[6];
            lock (bad) { bad.Clear(); }
            Thread t = new Thread(delegate()
            {
                try { Run(dev, block); }
                catch (Exception ex) { Error = ex.Message; }
                finally { Busy = false; }
            });
            t.IsBackground = true; t.Start();
        }

        static void Run(string dev, int block)
        {
            IntPtr raw = Marshal.AllocHGlobal(block + 4096);
            try
            {
                IntPtr buf = new IntPtr((raw.ToInt64() + 4095L) & ~4095L);
                using (SafeFileHandle h = CreateFileW(dev, 0x80000000u, 3u, IntPtr.Zero, 3u, 0x20000000u, IntPtr.Zero))
                {
                    if (h.IsInvalid) { Error = "Cannot open " + dev + " (error " + Marshal.GetLastWin32Error() + ")"; return; }
                    long len; uint ret;
                    if (!DeviceIoControl(h, 0x0007405Cu, IntPtr.Zero, 0u, out len, 8u, out ret, IntPtr.Zero)) { Error = "Cannot read the size of " + dev + " (error " + Marshal.GetLastWin32Error() + ")"; return; }
                    Total = len;
                    long pos = 0;
                    while (pos < len && !Cancel)
                    {
                        int want = (int)Math.Min((long)block, len - pos);
                        long np;
                        SetFilePointerEx(h, pos, out np, 0u);
                        Stopwatch sw = Stopwatch.StartNew();
                        uint rd = 0;
                        bool ok = ReadFile(h, buf, (uint)want, out rd, IntPtr.Zero);
                        sw.Stop();
                        double ms = sw.Elapsed.TotalMilliseconds;
                        int bk = ms < 10 ? 0 : (ms < 50 ? 1 : (ms < 150 ? 2 : (ms < 500 ? 3 : (ms < 1500 ? 4 : 5))));
                        Buckets[bk]++;
                        if (bk >= 4) SlowAreas++;
                        if (!ok || rd != (uint)want)
                        {
                            long badHere = 0;
                            for (int o = 0; o < want && !Cancel; o += 4096)
                            {
                                int piece = Math.Min(4096, want - o);
                                uint r2 = 0;
                                SetFilePointerEx(h, pos + o, out np, 0u);
                                if (!ReadFile(h, buf, (uint)piece, out r2, IntPtr.Zero) || r2 != (uint)piece) badHere += piece;
                            }
                            if (badHere > 0)
                            {
                                BadBytes += badHere; BadAreas++;
                                lock (bad) { if (bad.Count < 200) bad.Add(pos.ToString() + "|" + badHere.ToString()); }
                            }
                        }
                        pos += want;
                        Done = pos;
                    }
                }
            }
            finally { Marshal.FreeHGlobal(raw); }
        }
    }
}
'@

$tb_eraser = @'
$res.title = 'Force Delete and Trace Wipe'
#ERASER_CS#
$action = [string]$opts.action
$sysDrive = $env:SystemDrive
$sysRoot = $env:SystemRoot.TrimEnd('\')

function Fix-Path([string]$p) {
    $p = $p.Trim().Trim('"')
    if (-not $p) { return $null }
    if ($p.StartsWith('\\?\UNC\')) { return ('\\' + $p.Substring(8)).TrimEnd('\') }
    if ($p.StartsWith('\\?\')) { $p = $p.Substring(4) }
    if ($p -match '(^|\\)\.\.(\\|$)') { return $null }
    if ($p -match '^[A-Za-z]:\\') { if ($p.Length -gt 3) { return $p.TrimEnd('\') } else { return $p } }
    if ($p -match '^\\\\[^\\]+\\[^\\]+') { return $p.TrimEnd('\') }
    return $null
}
function Test-Protected([string]$p) {
    $r = $p.TrimEnd('\')
    if ($r -match '^[A-Za-z]:$' -or $p -match '^[A-Za-z]:\\$') { return 'a drive root' }
    if ($r -match '^\\\\[^\\]+\\[^\\]+$') { return 'a network share root' }
    $bad = @($sysRoot, "$sysDrive\Windows", $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:ProgramData, "$sysDrive\Users", $env:USERPROFILE, "$sysDrive\Boot", "$sysDrive\EFI", "$sysDrive\Recovery", "$sysDrive\System Volume Information", ($sysDrive + '\$Recycle.Bin'), "$sysDrive\Program Files", "$sysDrive\Program Files (x86)")
    foreach ($b in $bad) { if ($b -and $r -ieq $b.TrimEnd('\')) { return 'a protected system folder' } }
    if ($r -match '(?i)^[A-Za-z]:\\(System Volume Information|\$Recycle\.Bin|Recovery|Boot|EFI)(\\|$)' -and $r -notmatch '(?i)\$Recycle\.Bin\\.+') { return 'a protected system folder' }
    if ($r.StartsWith($sysRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
        foreach ($a in @("$sysRoot\Temp", "$sysRoot\Prefetch", "$sysRoot\SoftwareDistribution\Download", "$sysRoot\Logs", "$sysRoot\Minidump")) { if ($r.StartsWith($a, [StringComparison]::OrdinalIgnoreCase)) { return $null } }
        return 'inside the Windows folder'
    }
    if ($r -match '^[A-Za-z]:\\Users\\[^\\]+$') { return 'a user profile folder' }
    $leaf = (Split-Path $r -Leaf).ToLower(); $par = (Split-Path $r -Parent)
    if ($par -match '^[A-Za-z]:\\?$' -and @('pagefile.sys', 'hiberfil.sys', 'swapfile.sys', 'bootmgr', 'bootnxt', 'ntldr', '$mft', '$logfile') -contains $leaf) { return 'a system file' }
    $dd = $dataDir.TrimEnd('\')
    if ($r -ieq $dd -or $dd.StartsWith($r + '\', [StringComparison]::OrdinalIgnoreCase)) { return 'the folder JupiterOX is using' }
    return $null
}

function Get-Id([string]$s) { $md = [Security.Cryptography.MD5]::Create(); return ([BitConverter]::ToString($md.ComputeHash([Text.Encoding]::UTF8.GetBytes($s.ToLower()))).Replace('-', '')).Substring(0, 12) }
$protectedProcs = @('system', 'idle', 'smss', 'csrss', 'wininit', 'winlogon', 'services', 'lsass', 'svchost', 'explorer', 'dwm', 'fontdrvhost', 'msmpeng', 'securityhealthservice', 'taskhostw', 'sihost', 'ctfmon', 'runtimebroker', 'registry', 'memory compression', 'powershell', 'pwsh', 'jupiterox', 'cmd', 'conhost', 'wmiprvse', 'spoolsv', 'audiodg')
# ================================================================ installed programs: inventory, plan, uninstall
$pgGeneric = @('bin', 'data', 'app', 'apps', 'tools', 'files', 'temp', 'tmp', 'cache', 'logs', 'program', 'programs', 'software', 'common', 'shared', 'microsoft', 'windows', 'system', 'users', 'documents', 'downloads', 'desktop', 'pictures', 'music', 'videos', 'local', 'roaming', 'packages', 'setup', 'install', 'installer', 'update', 'updates', 'runtime', 'runtimes', 'library', 'libraries', 'resources', 'assets', 'plugins', 'drivers', 'driver', 'service', 'services', 'client', 'server', 'launcher', 'intel', 'amd', 'nvidia', 'google', 'mozilla', 'adobe', 'apple', 'oracle', 'java', 'python', 'nodejs', 'office', 'edge', 'chrome')
$pgSysDirs = @('common files', 'windowsapps', 'windows nt', 'windows defender', 'windows defender advanced threat protection', 'internet explorer', 'dotnet', 'microsoft.net', 'reference assemblies', 'msbuild', 'uninstall information', 'modifiablewindowsapps', 'windowspowershell', 'windows mail', 'windows media player', 'windows photo viewer', 'windows portable devices', 'windows security', 'windows sidebar', 'microsoft update health tools', 'windows kits', 'application verifier', 'iis', 'iis express')
$pgRegSkip = @('microsoft', 'classes', 'policies', 'wow6432node', 'clients', 'registeredapplications', 'odbc', 'windows', 'javasoft', 'khronos', 'partner', 'intel', 'amd', 'nvidia', 'realtek')
$script:pgDirCache = @{}; $script:pgKeyCache = @{}

function PG-Norm([string]$s) { if (-not $s) { return '' }; return [regex]::Replace($s.ToLower(), '[^\p{L}\p{N}]', '') }
function PG-Name([string]$n, [bool]$stripVer) {
    if (-not $n) { return '' }
    $n = [regex]::Replace($n, '\s*[\(\[][^\)\]]*[\)\]]', '')
    $n = [regex]::Replace($n, '(?i)[\s\-_]+(x64|x86|amd64|win64|win32|64-bit|32-bit|64bit|32bit)\b', '')
    if ($stripVer) { $n = [regex]::Replace($n, '(?i)[\s\-_]+(version\s*|ver\.?\s*|v)?\d+([\.\-_]\d+)*[\w\.\-]*\s*$', '') }
    return $n.Trim(' ', '-', '_', '.')
}
function PG-Pack([string]$g) {
    $h = ([string]$g).Trim().Trim('{', '}').Replace('-', '')
    if ($h -notmatch '^[0-9A-Fa-f]{32}$') { return $null }
    $o = ''
    foreach ($seg in @($h.Substring(0, 8), $h.Substring(8, 4), $h.Substring(12, 4))) { $a = $seg.ToCharArray(); [array]::Reverse($a); $o += (-join $a) }
    $tail = $h.Substring(16)
    for ($i = 0; $i -lt 16; $i += 2) { $o += ($tail[$i + 1].ToString() + $tail[$i].ToString()) }
    return $o.ToUpper()
}
function PG-ExePath([string]$s) {
    if (-not $s) { return $null }
    if ($s -match '(?i)^\s*"?([A-Za-z]:\\.*?\.(?:exe|ico|dll|msi|cpl))') { return $matches[1] }
    return $null
}
function PG-SysDir([string]$p) {
    foreach ($b in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if (-not $b) { continue }
        $bb = $b.TrimEnd('\') + '\'
        if ($p.StartsWith($bb, [StringComparison]::OrdinalIgnoreCase)) {
            $seg = $p.Substring($bb.Length).Split('\')[0].ToLower()
            if ($pgSysDirs -contains $seg) { return $true }
        }
    }
    return $false
}
function PG-Top([string]$path) {
    foreach ($b in @("$env:LOCALAPPDATA\Programs", $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA, $env:APPDATA, $env:ProgramData)) {
        if (-not $b) { continue }
        $bb = $b.TrimEnd('\') + '\'
        if ($path.StartsWith($bb, [StringComparison]::OrdinalIgnoreCase)) {
            $rest = $path.Substring($bb.Length)
            if (-not $rest.Contains('\')) { return $null }
            $seg = $rest.Split('\')[0]
            if (-not $seg -or $pgGeneric -contains (PG-Norm $seg)) { return $null }
            $top = $bb + $seg
            if ((Test-Protected $top) -or (PG-SysDir $top)) { return $null }
            return $top
        }
    }
    return $null
}
$script:pgSvc = $null; $script:pgTsk = $null
function PG-Services { if ($null -eq $script:pgSvc) { $script:pgSvc = @(Safe-Cim 'Win32_Service') }; return $script:pgSvc }
function PG-Tasks { if ($null -eq $script:pgTsk) { $script:pgTsk = @(); try { if (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue) { $script:pgTsk = @(Get-ScheduledTask -ErrorAction SilentlyContinue) } } catch {} }; return $script:pgTsk }
function PG-Children([string]$base) {
    if (-not $script:pgDirCache.ContainsKey($base)) {
        $l = @()
        foreach ($d in @(Get-ChildItem -LiteralPath $base -Directory -Force -ErrorAction SilentlyContinue)) { $l += ,@{ name = $d.Name; norm = (PG-Norm $d.Name); path = $d.FullName } }
        $script:pgDirCache[$base] = $l
    }
    return $script:pgDirCache[$base]
}
function PG-SubKeys([string]$key) {
    if (-not $script:pgKeyCache.ContainsKey($key)) {
        $l = @()
        foreach ($k in @(Get-ChildItem -LiteralPath $key -ErrorAction SilentlyContinue)) { $l += ,@{ name = $k.PSChildName; norm = (PG-Norm $k.PSChildName); path = ($key + '\' + $k.PSChildName) } }
        $script:pgKeyCache[$key] = $l
    }
    return $script:pgKeyCache[$key]
}
function PG-Bases {
    $b = @()
    foreach ($x in @($env:APPDATA, $env:LOCALAPPDATA, "$env:LOCALAPPDATA\Programs", "$env:USERPROFILE\AppData\LocalLow", $env:ProgramData, $env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:APPDATA\Microsoft\Windows\Start Menu\Programs", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs")) {
        if ($x -and (Test-Path -LiteralPath $x -PathType Container)) { $b += $x.TrimEnd('\') }
    }
    return @($b | Select-Object -Unique)
}
function PG-IsShared([string]$nm) { return [bool]($nm -match '(?i)(visual c\+\+|\.net |windows desktop runtime|redistributable|runtime|driver|framework|directx|vulkan|webview2|vcredist)') }
function PG-Shared([string]$path, $others) {
    foreach ($o in @($others)) {
        if (-not $o) { continue }
        if ($path -ieq $o -or $o.StartsWith($path + '\', [StringComparison]::OrdinalIgnoreCase) -or $path.StartsWith($o + '\', [StringComparison]::OrdinalIgnoreCase)) { return $true }
    }
    return $false
}

# ---- installed programs (registry + Store apps + leftover folders)
function PG-Inventory([bool]$withStore, [bool]$withOrphans) {
    $out = @(); $seen = @{}
    $roots = @(
        @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'machine'),
        @('HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'machine'),
        @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall', 'user'),
        @('HKCU:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'user'))
    foreach ($r in $roots) {
        if (-not (Test-Path -LiteralPath $r[0])) { continue }
        foreach ($k in @(Get-ChildItem -LiteralPath $r[0] -ErrorAction SilentlyContinue)) {
            try {
                $p = Get-ItemProperty -LiteralPath $k.PSPath -ErrorAction Stop
                $nm = ([string]$p.DisplayName).Trim(); if (-not $nm) { continue }
                if ([int]$p.SystemComponent -eq 1) { continue }
                if ($p.ParentKeyName -or $p.ParentDisplayName) { continue }
                if (([string]$p.ReleaseType) -match '(?i)update|hotfix|security|service pack') { continue }
                if ($nm -match '(?i)^(security update|update for|hotfix for|service pack)' -or $nm -match '\bKB\d{6,}\b') { continue }
                $ver = [string]$p.DisplayVersion
                $dk = (PG-Norm $nm) + '|' + $ver; if ($seen.ContainsKey($dk)) { continue }; $seen[$dk] = $true
                $us = [string]$p.UninstallString; $qs = [string]$p.QuietUninstallString
                $guid = ''
                if ($k.PSChildName -match '^\{[0-9A-Fa-f\-]{36}\}$') { $guid = $k.PSChildName }
                elseif ($us -match '(?i)msiexec') { if ($us -match '\{[0-9A-Fa-f\-]{36}\}') { $guid = $matches[0] } }
                $date = ''; $d = [string]$p.InstallDate; if ($d -match '^\d{8}$') { $date = $d.Substring(0, 4) + '-' + $d.Substring(4, 2) + '-' + $d.Substring(6, 2) }
                $sz = 0; try { $sz = [long]$p.EstimatedSize * 1024 } catch { $sz = 0 }
                $loc = ([string]$p.InstallLocation).Trim().Trim('"').TrimEnd('\')
                $type = 'exe'; if ($guid) { $type = 'msi' }
                $shared = PG-IsShared $nm
                $key = $r[0] + '\' + $k.PSChildName
                $out += ,@{ id = (Get-Id ('prog|' + $key)); name = $nm; publisher = ([string]$p.Publisher).Trim(); version = $ver; date = $date; size = [long]$sz; location = $loc; type = $type; scope = $r[1]; key = $key; pkg = ''; guid = $guid; quiet = [bool]$qs; uninst = (Trunc $us 220); shared = $shared; path = '' }
            } catch {}
        }
    }
    if ($withStore) {
        Prog 40 'Reading Microsoft Store apps'
        $names = @{}
        try { foreach ($sa in @(Get-StartApps -ErrorAction Stop)) { $id = [string]$sa.AppID; $i = $id.IndexOf('!'); if ($i -gt 0) { $names[$id.Substring(0, $i)] = [string]$sa.Name } } } catch {}
        $seenP = @{}
        foreach ($ap in @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue)) {
            try {
                if ($ap.IsFramework -or $ap.NonRemovable -or ([string]$ap.SignatureKind) -eq 'System' -or $ap.ResourceId) { continue }
                $full = [string]$ap.PackageFullName; if (-not $full -or $seenP.ContainsKey($full)) { continue }; $seenP[$full] = $true
                $fn = [string]$names[[string]$ap.PackageFamilyName]; if (-not $fn) { $fn = [string]$ap.Name }
                $pub = [string]$ap.Publisher; if ($pub -match 'CN=([^,]+)') { $pub = $matches[1] }
                $out += ,@{ id = (Get-Id ('store|' + $full)); name = $fn; publisher = $pub; version = [string]$ap.Version; date = ''; size = [long]0; location = ''; type = 'store'; scope = 'machine'; key = ''; pkg = $full; guid = ''; quiet = $true; uninst = ''; shared = $false; path = '' }
            } catch {}
        }
    }
    if ($withOrphans) {
        Prog 72 'Looking for leftover folders of removed programs'
        $nameSet = @{}; $locs = @()
        foreach ($o in $out) { foreach ($x in @((PG-Norm (PG-Name $o.name $false)), (PG-Norm (PG-Name $o.name $true)), (PG-Norm $o.publisher))) { if ($x) { $nameSet[$x] = $true } }; if ($o.location) { $locs += $o.location } }
        foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs")) {
            if (-not $base -or -not (Test-Path -LiteralPath $base -PathType Container)) { continue }
            foreach ($d in @(PG-Children $base.TrimEnd('\'))) {
                $nl = $d.name.ToLower()
                if ($pgSysDirs -contains $nl -or $nl -match '^(microsoft|windows|nvidia|intel|amd|realtek|\$|desktop\.ini)') { continue }
                if ($nameSet.ContainsKey($d.norm)) { continue }
                if (PG-Shared $d.path $locs) { continue }
                if ((Test-Protected $d.path)) { continue }
                Prog 72 'Looking for leftover folders of removed programs' $d.name
                [SF.Eraser]::Reset(); [SF.Eraser]::MeasureAll([string[]]@($d.path))
                $dt = ''; try { $dt = (Get-Item -LiteralPath $d.path -Force).LastWriteTime.ToString('yyyy-MM-dd') } catch {}
                $out += ,@{ id = (Get-Id ('orphan|' + $d.path)); name = $d.name; publisher = ''; version = ''; date = $dt; size = [long][SF.Eraser]::Bytes; location = $d.path; type = 'orphan'; scope = 'machine'; key = ''; pkg = ''; guid = ''; quiet = $false; uninst = ''; shared = $false; path = $d.path }
            }
        }
    }
    return @($out | Sort-Object { $_.name.ToLower() })
}

# ---- re-read one program from what the user picked (never trust paths or commands from the page)
function PG-Resolve($sel) {
    $type = [string]$sel.type
    $pr = @{ id = [string]$sel.id; type = $type; shared = $false; name = ''; publisher = ''; version = ''; key = ''; pkg = ''; appxName = ''; pfn = ''; uninst = ''; quiet = ''; guid = ''; locs = @(); exes = @(); orphanPath = '' }
    if ($type -eq 'store') {
        $full = [string]$sel.pkg
        if ($full -notmatch '^[A-Za-z0-9._~\-]+$') { return $null }
        $ap = @(Get-AppxPackage -AllUsers -ErrorAction SilentlyContinue | Where-Object { $_.PackageFullName -eq $full }) | Select-Object -First 1
        if (-not $ap) { return $null }
        $pr.pkg = $full; $pr.appxName = [string]$ap.Name; $pr.pfn = [string]$ap.PackageFamilyName; $pr.version = [string]$ap.Version
        $pr.name = [string]$sel.name; if (-not $pr.name) { $pr.name = $pr.appxName }
        $pr.publisher = [string]$ap.Publisher; if ($pr.publisher -match 'CN=([^,]+)') { $pr.publisher = $matches[1] }
        return $pr
    }
    if ($type -eq 'orphan') {
        $p = Fix-Path ([string]$sel.path)
        if (-not $p -or (Test-Protected $p) -or (PG-SysDir $p)) { return $null }
        $okBase = $false
        foreach ($b in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, "$env:LOCALAPPDATA\Programs")) { if ($b -and $p.StartsWith($b.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { $okBase = $true } }
        if (-not $okBase -or [SF.Eraser]::Exists($p) -ne 2) { return $null }
        $pr.name = Split-Path $p -Leaf; $pr.locs = @($p); $pr.orphanPath = $p
        return $pr
    }
    $k = [string]$sel.key
    if ($k -notmatch '(?i)^HK(LM|CU):\\SOFTWARE\\(WOW6432Node\\)?Microsoft\\Windows\\CurrentVersion\\Uninstall\\[^\\]+$') { return $null }
    if (-not (Test-Path -LiteralPath $k)) { return $null }
    $p = Get-ItemProperty -LiteralPath $k -ErrorAction SilentlyContinue
    if (-not $p) { return $null }
    $pr.key = $k; $pr.shared = PG-IsShared ([string]$p.DisplayName); $pr.name = ([string]$p.DisplayName).Trim(); $pr.publisher = ([string]$p.Publisher).Trim(); $pr.version = [string]$p.DisplayVersion
    $pr.uninst = [string]$p.UninstallString; $pr.quiet = [string]$p.QuietUninstallString
    $leaf = $k.Substring($k.LastIndexOf('\') + 1)
    if ($leaf -match '^\{[0-9A-Fa-f\-]{36}\}$') { $pr.guid = $leaf }
    elseif ($pr.uninst -match '(?i)msiexec') { if ($pr.uninst -match '\{[0-9A-Fa-f\-]{36}\}') { $pr.guid = $matches[0] } }
    $locs = @()
    $il = ([string]$p.InstallLocation).Trim().Trim('"')
    if ($il) {
        $n = Fix-Path $il
        if ($n -and -not (Test-Protected $n) -and -not (PG-SysDir $n) -and [SF.Eraser]::Exists($n) -eq 2) { $locs += $n }
    }
    if (-not $locs.Count) {
        foreach ($src in @([string]$p.DisplayIcon, $pr.quiet, $pr.uninst)) {
            $ex = PG-ExePath $src
            if ($ex) { $top = PG-Top $ex; if ($top -and $locs -notcontains $top -and [SF.Eraser]::Exists($top) -eq 2) { $locs += $top } }
        }
    }
    $pr.locs = @($locs | Select-Object -Unique)
    return $pr
}

# ---- everything that belongs to a program: folders, registry, services, tasks
function PG-Method($pr) {
    if ($pr.type -eq 'store') { return 'Store app removal' }
    if ($pr.type -eq 'orphan') { return 'No uninstaller - folder cleanup' }
    if ($pr.guid) { return 'Windows Installer (silent)' }
    if ($pr.quiet) { return 'Uninstaller (quiet command)' }
    if ($pr.uninst) { return 'Uninstaller (its own window may appear)' }
    return 'No uninstaller - forced removal'
}
function PG-CleanEmpty($cands) {
    $bases = @(PG-Bases); $n = 0
    foreach ($cd in @($cands)) {
        if ($cd.kind -eq 'Folder') {
            $par = Split-Path $cd.path -Parent
            if (-not $par) { continue }
            $gp = Split-Path $par -Parent
            if ($gp -and ($bases -contains $gp.TrimEnd('\')) -and -not ($bases -contains $par.TrimEnd('\')) -and (Test-Path -LiteralPath $par)) {
                if (-not (Get-ChildItem -LiteralPath $par -Force -ErrorAction SilentlyContinue | Select-Object -First 1)) { try { Remove-Item -LiteralPath $par -Force -ErrorAction Stop; $n++ } catch {} }
            }
        }
        elseif ($cd.kind -eq 'Registry key') {
            $par = $cd.path.Substring(0, $cd.path.LastIndexOf('\'))
            if ($par -match '(?i)^(HKCU:\\Software|HKLM:\\SOFTWARE|HKLM:\\SOFTWARE\\WOW6432Node)\\[^\\]+$' -and (Test-Path -LiteralPath $par)) {
                $k = Get-Item -LiteralPath $par
                if ($k.SubKeyCount -eq 0 -and $k.ValueCount -eq 0 -and ($pgRegSkip -notcontains (PG-Norm $k.PSChildName))) { try { Remove-Item -LiteralPath $par -Force -ErrorAction Stop; $n++ } catch {} }
            }
        }
    }
    return $n
}
function PG-C([string]$kind, [string]$path, [string]$label, [string]$conf) { return @{ id = (Get-Id ("c|$kind|$path")); kind = $kind; path = $path; label = $label; conf = $conf; bytes = [long]0 } }
function PG-Candidates($pr, $others) {
    $c = @(); $ids = @{}
    $add = $null
    $pubClean = [regex]::Replace([string]$pr.publisher, '(?i)\b(inc|llc|ltd|corp|corporation|co|gmbh|limited|software|team|foundation|technologies|systems|s\.a\.)\b\.?', '').Trim(' ', ',', '.')
    $pubs = @(); foreach ($x in @((PG-Norm ([string]$pr.publisher)), (PG-Norm $pubClean), (PG-Norm (($pubClean -split '\s+')[0])))) { if ($x -and $x.Length -ge 3 -and $pubs -notcontains $x) { $pubs += $x } }
    $variants = @()
    $nm1 = PG-Name $pr.name $false; $nm2 = PG-Name $pr.name $true
    foreach ($n in @($nm1, $nm2)) {
        $nn = PG-Norm $n; if ($nn.Length -ge 4 -and $pgGeneric -notcontains $nn -and $variants -notcontains $nn) { $variants += $nn }
        $fw = ($pubClean -split '\s+')[0]
        if ($fw -and $n.StartsWith($fw + ' ', [StringComparison]::OrdinalIgnoreCase)) {
            $np = PG-Norm ($n.Substring($fw.Length + 1)); if ($np.Length -ge 4 -and $pgGeneric -notcontains $np -and $variants -notcontains $np) { $variants += $np }
        }
    }
    foreach ($l in $pr.locs) { $ln = PG-Norm (Split-Path $l -Leaf); if ($ln.Length -ge 4 -and $pgGeneric -notcontains $ln -and $variants -notcontains $ln) { $variants += $ln } }
    $mine = @($pr.locs)
    $push = {
        param($cand)
        if ($cand -and -not $ids.ContainsKey($cand.id)) { $ids[$cand.id] = $true; $script:pgTmp += ,$cand }
    }
    $script:pgTmp = @()
    # folders
    foreach ($l in $pr.locs) {
        if ([SF.Eraser]::Exists($l) -eq 2 -and -not (PG-Shared $l $others)) { & $push (PG-C 'Folder' $l $(if ($pr.type -eq 'orphan') { 'Leftover folder' } else { 'Install folder' }) 'sure') }
    }
    if ($pr.type -ne 'store' -and $variants.Count) {
        foreach ($base in (PG-Bases)) {
            foreach ($ch in @(PG-Children $base)) {
                $cand = $null
                if ($variants -contains $ch.norm) { $cand = $ch.path }
                elseif ($pubs -contains $ch.norm) {
                    foreach ($c2 in @(PG-Children $ch.path)) { if ($variants -contains $c2.norm) { $cand = $c2.path } }
                }
                if (-not $cand) { continue }
                if (Test-Protected $cand) { continue }
                if (PG-Shared $cand $others) { continue }
                $isMine = $false; foreach ($m in $mine) { if ($cand -ieq $m -or $cand.StartsWith($m + '\', [StringComparison]::OrdinalIgnoreCase)) { $isMine = $true } }
                if ($isMine) { continue }
                $lab = 'Program data'
                if ($base -like '*Start Menu*') { $lab = 'Start menu folder' }
                elseif ($base -like '*Program Files*') { $lab = 'Program Files folder' }
                & $push (PG-C 'Folder' $cand $lab 'sure')
            }
        }
    }
    if ($pr.type -eq 'store' -and $pr.pfn) {
        foreach ($pp in @("$env:LOCALAPPDATA\Packages\$($pr.pfn)", "$env:ProgramData\Packages\$($pr.pfn)")) { if ([SF.Eraser]::Exists($pp) -eq 2) { & $push (PG-C 'Folder' $pp 'Store app data' 'sure') } }
    }
    # registry
    if ($pr.key -and (Test-Path -LiteralPath $pr.key)) { & $push (PG-C 'Registry key' $pr.key 'Programs and Features entry' 'sure') }
    if ($pr.guid) {
        $pk = PG-Pack $pr.guid
        if ($pk) {
            foreach ($mk in @("HKLM:\SOFTWARE\Classes\Installer\Products\$pk", "HKLM:\SOFTWARE\Classes\Installer\Features\$pk", "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Installer\UserData\S-1-5-18\Products\$pk", "HKCU:\Software\Microsoft\Installer\Products\$pk")) {
                if (Test-Path -LiteralPath $mk) { & $push (PG-C 'Registry key' $mk 'Windows Installer record' 'sure') }
            }
        }
    }
    if ($variants.Count) {
        foreach ($hive in @('HKCU:\Software', 'HKLM:\SOFTWARE', 'HKLM:\SOFTWARE\WOW6432Node')) {
            if (-not (Test-Path -LiteralPath $hive)) { continue }
            foreach ($ch in @(PG-SubKeys $hive)) {
                if ($pgRegSkip -contains $ch.norm) { continue }
                $cand = $null
                if ($variants -contains $ch.norm) { $cand = $ch.path }
                elseif ($pubs -contains $ch.norm) { foreach ($c2 in @(PG-SubKeys $ch.path)) { if ($variants -contains $c2.norm) { $cand = $c2.path } } }
                if ($cand) { & $push (PG-C 'Registry key' $cand 'Application settings' 'sure') }
            }
        }
        foreach ($sv in @(PG-Services)) {
            if (($variants -contains (PG-Norm ([string]$sv.Name))) -or ($variants -contains (PG-Norm ([string]$sv.DisplayName)))) { $cc = PG-C 'Service' ([string]$sv.Name) ([string]$sv.DisplayName) 'maybe'; & $push $cc }
        }
        foreach ($tk in @(PG-Tasks)) {
            $tn = PG-Norm ([string]$tk.TaskName); $hitT = $false
            foreach ($v in $variants) { if ($tn -eq $v -or ($v.Length -ge 6 -and $tn.StartsWith($v))) { $hitT = $true } }
            if ($hitT) { $cc = PG-C 'Scheduled task' (([string]$tk.TaskPath) + ([string]$tk.TaskName)) ([string]$tk.TaskName) 'maybe'; $cc.taskName = [string]$tk.TaskName; $cc.taskPath = [string]$tk.TaskPath; & $push $cc }
        }
    }
    return @($script:pgTmp)
}

# ---- run the program's own uninstaller (silent when possible), then confirm it really went
function PG-Kill-Under($dirs) {
    $n = 0
    foreach ($pr in @(Safe-Cim 'Win32_Process')) {
        $ep = [string]$pr.ExecutablePath; if (-not $ep -or [int]$pr.ProcessId -eq $PID) { continue }
        $in = $false; foreach ($d in $dirs) { if ($ep.StartsWith($d.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)) { $in = $true } }
        if (-not $in) { continue }
        if ($protectedProcs -contains ([string]$pr.Name).ToLower().Replace('.exe', '')) { continue }
        try { Stop-Process -Id ([int]$pr.ProcessId) -Force -ErrorAction SilentlyContinue; $n++ } catch {}
    }
    return $n
}
function PG-Uninstall($pr, [bool]$silent, [double]$p0, [double]$p1) {
    $r = @{ method = ''; result = ''; ok = $false }
    if ($pr.type -eq 'orphan') { $r.method = 'None'; $r.result = 'Leftover folder (no uninstaller)'; $r.ok = $true; return $r }
    if ($pr.type -eq 'store') {
        $r.method = 'Store app removal'
        Prog $p0 'Removing the Store app' $pr.name
        try { Get-AppxPackage -AllUsers -Name $pr.appxName -ErrorAction SilentlyContinue | Remove-AppxPackage -AllUsers -ErrorAction Stop } catch { try { Remove-AppxPackage -Package $pr.pkg -ErrorAction SilentlyContinue } catch {} }
        try { Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq $pr.appxName } | ForEach-Object { Remove-AppxProvisionedPackage -Online -PackageName $_.PackageName -ErrorAction SilentlyContinue | Out-Null } } catch {}
        $still = @(Get-AppxPackage -AllUsers -Name $pr.appxName -ErrorAction SilentlyContinue).Count
        if ($still -eq 0) { $r.ok = $true; $r.result = 'Removed' } else { $r.result = 'Windows kept the package (it may be protected)' }
        return $r
    }
    $exeFile = $env:ComSpec; $argLine = ''; $line = ''
    if ($pr.guid) {
        $exeFile = "$env:SystemRoot\System32\msiexec.exe"
        if ($silent) { $argLine = '/x ' + $pr.guid + ' /qn /norestart' } else { $argLine = '/x ' + $pr.guid + ' /passive /norestart' }
        $r.method = 'Windows Installer (msiexec)'
    }
    elseif ($silent -and $pr.quiet) { $line = $pr.quiet; $r.method = 'Uninstaller (quiet command)' }
    elseif ($pr.uninst) {
        $line = $pr.uninst; $r.method = 'Uninstaller'
        $ex = PG-ExePath $line
        if ($silent -and $ex -and ([IO.Path]::GetFileName($ex) -match '(?i)^unins\d{3}\.exe$') -and $line -notmatch '(?i)/(very)?silent') { $line += ' /VERYSILENT /SUPPRESSMSGBOXES /NORESTART /SP-'; $r.method = 'Uninstaller (Inno Setup, silent)' }
    }
    else { $r.method = 'None'; $r.result = 'No uninstaller registered - forced removal'; return $r }
    if ($line) { $argLine = '/d /s /c "' + $line + '"' }
    $to = 600; if (-not $silent) { $to = 1200 }
    $code = $null; $timedOut = $false
    try {
        $proc = Start-Process -FilePath $exeFile -ArgumentList $argLine -WindowStyle Hidden -PassThru -ErrorAction Stop
        $t0 = [Diagnostics.Stopwatch]::StartNew()
        while (-not $proc.HasExited) {
            if (Test-Cancel) { break }
            if ($t0.Elapsed.TotalSeconds -gt $to) { $timedOut = $true; & taskkill.exe /PID $proc.Id /T /F 2>&1 | Out-Null; break }
            Prog $p0 'Running the uninstaller' ("{0} - {1}s" -f $pr.name, [int]$t0.Elapsed.TotalSeconds)
            Start-Sleep -Milliseconds 700
        }
        if ($proc.HasExited) { $code = [int]$proc.ExitCode }
    } catch { $r.result = 'Could not start the uninstaller: ' + $_.Exception.Message; return $r }
    if ($script:cancelled) { $r.result = 'Cancelled'; return $r }
    # some uninstallers hand over to another process and exit at once: wait until the entry disappears
    if ($pr.key) {
        $w = 0; while ((Test-Path -LiteralPath $pr.key) -and $w -lt 45 -and -not (Test-Cancel)) { Prog $p0 'Waiting for the uninstaller to finish' $pr.name; Start-Sleep -Seconds 1; $w++ }
    }
    $gone = $true; if ($pr.key) { $gone = -not (Test-Path -LiteralPath $pr.key) }
    $okCodes = @(0, 3010, 1641, 1605, 1614)
    if ($timedOut) { $r.result = 'Timed out - forced removal' }
    elseif ($gone -and ($null -eq $code -or $okCodes -contains $code)) { $r.ok = $true; $r.result = 'Uninstalled' ; if ($code -eq 3010 -or $code -eq 1641) { $r.result = 'Uninstalled (restart needed)' } }
    elseif ($gone) { $r.ok = $true; $r.result = "Uninstaller reported $code but the entry is gone" }
    else { $r.result = "The uninstaller left the program registered (exit $code) - forced removal" }
    return $r
}

# ---- selected programs: resolve, find what belongs to them, and (for the real run) uninstall them first
$srcPaths = @($opts.paths)
$isProg = ($action -eq 'pgplan' -or $action -eq 'pgerase')
$pgProgs = @(); $pgPaths = @(); $pgHit = @(); $pgExes = @(); $pgCands = @(); $pgRows = @(); $pgPre = @(); $pgNoted = @(); $script:extraLeft = @()
if ($action -eq 'programs') { $srcPaths = @() }
if ($isProg) {
    $srcPaths = @()
    Prog 2 'Reading the selected programs'
    $pgInv = @(PG-Inventory $false $false)
    foreach ($sel in @($opts.progs)) {
        $pr = PG-Resolve $sel
        if ($pr) { $pgProgs += ,$pr } else { $pgNoted += ,@([string]$sel.name, 'Could not be read (already removed or not valid)') }
    }
    $selKeys = @($pgProgs | ForEach-Object { $_.key } | Where-Object { $_ })
    $others = @(); foreach ($o in $pgInv) { if ($o.location -and $selKeys -notcontains $o.key) { $others += $o.location } }
    $ix = 0
    foreach ($pr in $pgProgs) {
        $ix++
        Prog (3 + 7 * $ix / [math]::Max(1, $pgProgs.Count)) 'Looking for everything tied to the program' $pr.name
        foreach ($cd in @(PG-Candidates $pr $others)) {
            if (@($pgCands | Where-Object { $_.id -eq $cd.id }).Count -eq 0) { $cd.prog = $pr.id; $pgCands += ,$cd }
        }
    }
    foreach ($pr in $pgProgs) { foreach ($l in $pr.locs) { if ($pgPaths -notcontains $l) { $pgPaths += $l } } }
}
if ($action -eq 'pgerase') {
    $selIds = @($opts.leftIds | ForEach-Object { [string]$_ })
    $pgPaths = @()
    foreach ($cd in @($pgCands | Where-Object { $selIds -contains $_.id })) {
        if ($cd.kind -eq 'Folder') { if ($pgPaths -notcontains $cd.path) { $pgPaths += $cd.path } } else { $script:extraLeft += ,$cd }
    }
    $pgHit = @($pgPaths)
    foreach ($pr in $pgProgs) {
        foreach ($l in $pr.locs) {
            if ($pgHit -notcontains $l) { $pgHit += $l }
            if ([SF.Eraser]::Exists($l) -eq 2) { try { $pgExes += @(Get-ChildItem -LiteralPath $l -Recurse -Filter *.exe -File -ErrorAction SilentlyContinue | Select-Object -First 300 -ExpandProperty Name) } catch {} }
        }
    }
    $pgExes = @($pgExes | Select-Object -Unique)
    if ([bool]$opts.restore -and $pgProgs.Count) {
        Prog 10 'Creating a restore point' 'This can take up to a minute'
        try {
            $wv = $null; Checkpoint-Computer -Description 'JupiterOX - before uninstall' -RestorePointType APPLICATION_UNINSTALL -ErrorAction Stop -WarningVariable wv -WarningAction SilentlyContinue
            if ($wv) { $pgPre += ,@('Restore point', ('Skipped: ' + (([string]($wv -join ' ')) -replace '\s+', ' '))) } else { $pgPre += ,@('Restore point', 'Created') }
        }
        catch { $pgPre += ,@('Restore point', ('Not created: ' + ($_.Exception.Message -replace '\s+', ' '))) }
    }
    if ([bool]$opts.kill -and $pgPaths.Count) {
        Prog 13 'Closing the programs that are running'
        $kn = PG-Kill-Under @($pgHit); if ($kn) { $pgPre += ,@('Running programs closed', [string]$kn); Start-Sleep -Milliseconds 700 }
    }
    $un = 0; $utot = [math]::Max(1, $pgProgs.Count)
    foreach ($pr in $pgProgs) {
        if (Test-Cancel) { break }
        $ur = @(PG-Uninstall $pr ([bool]$opts.silent) (14 + 16 * $un / $utot) (14 + 16 * ($un + 1) / $utot)) | Where-Object { $_ -is [hashtable] } | Select-Object -Last 1
        if (-not $ur) { $ur = @{ method = '-'; result = 'No result from the uninstaller'; ok = $false } }
        $pgRows += ,@{ name = $pr.name; key = $pr.key; type = $pr.type; appxName = $pr.appxName; method = $ur.method; result = $ur.result }
        $un++
    }
    # the cleanup that follows reports on a 30-100 scale
    function Prog([double]$p, [string]$phase, [string]$detail = '') { $st.percent = [math]::Round(30 + 0.7 * [math]::Min(100, $p), 1); $st.phase = $phase; $st.detail = $detail; Save }
}
if ($isProg) { $srcPaths = @($pgPaths) }

$targets = @(); $skipped = @()
foreach ($p0 in $srcPaths) {
    $n = Fix-Path ([string]$p0)
    if (-not $n) { $skipped += ,@([string]$p0, 'Not a valid full path'); continue }
    $why = Test-Protected $n
    if ($why) { $skipped += ,@($n, "Refused: $why"); continue }
    if ([SF.Eraser]::Exists($n) -eq 0) { if (-not $isProg) { $skipped += ,@($n, 'Not found') }; continue }
    $targets += $n
}
$targets = @($targets | Select-Object -Unique)

$rxFull = @(@($targets) + @($pgHit) | Select-Object -Unique | ForEach-Object { '(?i)' + [regex]::Escape($_) + '(?=$|[\\"\s;,])' })
$rxNoDrive = @(@($targets) + @($pgHit) | Select-Object -Unique | Where-Object { $_.Length -gt 3 -and $_ -match '^[A-Za-z]:' } | ForEach-Object { '(?i)' + [regex]::Escape($_.Substring(2)) + '(?=$|[\\"\s;,])' })
function Hit([string]$text, [bool]$nodrive = $false) {
    if (-not $text) { return $false }
    $set = $rxFull; if ($nodrive) { $set = $rxNoDrive }
    foreach ($r in $set) { if ($text -match $r) { return $true } }
    return $false
}
function Rot13([string]$s) {
    $o = New-Object Text.StringBuilder
    foreach ($c in $s.ToCharArray()) {
        $i = [int]$c
        if ($i -ge 97 -and $i -le 122) { [void]$o.Append([char]((($i - 97 + 13) % 26) + 97)) }
        elseif ($i -ge 65 -and $i -le 90) { [void]$o.Append([char]((($i - 65 + 13) % 26) + 65)) }
        else { [void]$o.Append($c) }
    }
    return $o.ToString()
}

# ---------------------------------------------------------------- what is tied to the targets
function Get-Context {
    $c = @{ exes = @(); procs = @(); services = @(); tasks = @(); lnks = @(); jump = @(); prefetch = @(); run = @(); uninst = @(); fw = @(); mru = @() }
    foreach ($t in $targets) {
        if ([SF.Eraser]::Exists($t) -eq 1) { if ($t -match '\.exe$') { $c.exes += [IO.Path]::GetFileName($t) } }
        else { try { $c.exes += @(Get-ChildItem -LiteralPath $t -Recurse -Filter *.exe -File -ErrorAction SilentlyContinue | Select-Object -First 300 -ExpandProperty Name) } catch {} }
    }
    $c.exes = @(@($c.exes) + @($pgExes) | Where-Object { $_ } | Select-Object -Unique)
    try { foreach ($pr in @(Safe-Cim 'Win32_Process')) { if ($pr.ExecutablePath -and (Hit $pr.ExecutablePath) -and [int]$pr.ProcessId -ne $PID) { $c.procs += ,@([int]$pr.ProcessId, [string]$pr.Name) } } } catch {}
    try { foreach ($sv in @(Safe-Cim 'Win32_Service')) { if ($sv.PathName -and (Hit ([string]$sv.PathName))) { $c.services += ,@([string]$sv.Name, [string]$sv.DisplayName) } } } catch {}
    try { if (Get-Command Get-ScheduledTask -ErrorAction SilentlyContinue) { foreach ($tk in @(Get-ScheduledTask -ErrorAction SilentlyContinue)) { foreach ($ac in @($tk.Actions)) { if (Hit ([string]$ac.Execute + ' ' + [string]$ac.Arguments)) { $c.tasks += ,@(($tk.TaskPath + $tk.TaskName), $tk.TaskName, $tk.TaskPath); break } } } } } catch {}
    # shortcuts: recent, start menu, desktop, startup
    try {
        $wsh = New-Object -ComObject WScript.Shell
        $dirs = @(@('recent', "$env:APPDATA\Microsoft\Windows\Recent", $false), @('startmenu', "$env:APPDATA\Microsoft\Windows\Start Menu", $true), @('startmenu', "$env:ProgramData\Microsoft\Windows\Start Menu", $true), @('startmenu', [Environment]::GetFolderPath('Desktop'), $false), @('startmenu', "$env:PUBLIC\Desktop", $false))
        foreach ($d in $dirs) {
            if (-not (Test-Path -LiteralPath $d[1])) { continue }
            $files = @(Get-ChildItem -LiteralPath $d[1] -Filter *.lnk -File -Recurse:([bool]$d[2]) -ErrorAction SilentlyContinue | Select-Object -First 4000)
            foreach ($f in $files) {
                $tp = ''; $wd = ''
                try { $sc = $wsh.CreateShortcut($f.FullName); $tp = [string]$sc.TargetPath; $wd = [string]$sc.WorkingDirectory } catch {}
                if ((Hit $tp) -or (Hit $wd)) { $c.lnks += ,@($d[0], $f.FullName) }
            }
        }
    } catch {}
    # jump lists (binary): matched by the full path stored inside
    try {
        foreach ($jd in @("$env:APPDATA\Microsoft\Windows\Recent\AutomaticDestinations", "$env:APPDATA\Microsoft\Windows\Recent\CustomDestinations")) {
            if (-not (Test-Path -LiteralPath $jd)) { continue }
            foreach ($jf in @(Get-ChildItem -LiteralPath $jd -File -ErrorAction SilentlyContinue)) {
                if ($jf.Length -gt 8MB) { continue }
                $txt = [Text.Encoding]::Unicode.GetString([IO.File]::ReadAllBytes($jf.FullName))
                foreach ($t in $targets) { if ($txt.IndexOf($t, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $c.jump += $jf.FullName; break } }
            }
        }
    } catch {}
    try {
        $pf = "$sysRoot\Prefetch"
        if (Test-Path -LiteralPath $pf) { foreach ($e in $c.exes) { $c.prefetch += @(Get-ChildItem -LiteralPath $pf -Filter ($e.ToUpper() + '-*.pf') -File -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName }) } }
    } catch {}
    # startup registry
    foreach ($rk in @('HKCU:\Software\Microsoft\Windows\CurrentVersion\Run', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\RunOnce', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\RunOnce', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\RunOnce')) {
        try { if (Test-Path -LiteralPath $rk) { $k = Get-Item -LiteralPath $rk; foreach ($vn in $k.GetValueNames()) { if (Hit ([string]$k.GetValue($vn))) { $c.run += ,@($rk, $vn) } } } } catch {}
    }
    # program registrations
    foreach ($uk in @('HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths')) {
        try {
            if (-not (Test-Path -LiteralPath $uk)) { continue }
            foreach ($sub in @(Get-ChildItem -LiteralPath $uk -ErrorAction SilentlyContinue)) {
                $hit = $false
                foreach ($vn in @($sub.GetValueNames())) { $v = $sub.GetValue($vn); if ($v -is [string] -and (Hit $v)) { $hit = $true; break } }
                if ($hit) { $c.uninst += $sub.PSPath }
            }
        } catch {}
    }
    try {
        $fwk = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules'
        if (Test-Path -LiteralPath $fwk) { $k = Get-Item -LiteralPath $fwk; foreach ($vn in $k.GetValueNames()) { if (Hit ([string]$k.GetValue($vn))) { $c.fw += $vn } } }
    } catch {}
    # usage history: MUICache, compatibility store, FeatureUsage, BAM, UserAssist, run box, typed paths, recent-file lists
    $hx = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer'
    foreach ($nk in @('HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\Shell\MuiCache', 'HKCU:\Software\Microsoft\Windows\ShellNoRoam\MUICache', 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Compatibility Assistant\Store', 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers', 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers', "$hx\FeatureUsage\AppSwitched", "$hx\FeatureUsage\AppLaunch")) {
        try { if (Test-Path -LiteralPath $nk) { $k = Get-Item -LiteralPath $nk; foreach ($vn in $k.GetValueNames()) { if (Hit $vn) { $c.mru += ,@($nk, $vn, 'del') } } } } catch {}
    }
    foreach ($bk in @('HKLM:\SYSTEM\CurrentControlSet\Services\bam\State\UserSettings', 'HKLM:\SYSTEM\CurrentControlSet\Services\dam\State\UserSettings')) {
        try { if (Test-Path -LiteralPath $bk) { foreach ($sk in @(Get-ChildItem -LiteralPath $bk -ErrorAction SilentlyContinue)) { foreach ($vn in $sk.GetValueNames()) { if (Hit $vn $true) { $c.mru += ,@($sk.PSPath, $vn, 'del') } } } } } catch {}
    }
    try {
        $ua = "$hx\UserAssist"
        if (Test-Path -LiteralPath $ua) { foreach ($g in @(Get-ChildItem -LiteralPath $ua -ErrorAction SilentlyContinue)) { $ck = "$($g.PSPath)\Count"; if (Test-Path -LiteralPath $ck) { $k = Get-Item -LiteralPath $ck; foreach ($vn in $k.GetValueNames()) { $dec = Rot13 $vn; if ((Hit $dec) -or (Hit $dec $true)) { $c.mru += ,@($ck, $vn, 'del') } } } } }
    } catch {}
    foreach ($sk in @("$hx\RunMRU", "$hx\TypedPaths")) {
        try { if (Test-Path -LiteralPath $sk) { $k = Get-Item -LiteralPath $sk; foreach ($vn in $k.GetValueNames()) { $v = $k.GetValue($vn); if ($v -is [string] -and (Hit ($v -replace '\\1$', ''))) { $c.mru += ,@($sk, $vn, 'str') } } } } catch {}
    }
    $leaves = @($targets | ForEach-Object { Split-Path $_ -Leaf }) + $c.exes
    $leaves = @($leaves | Where-Object { $_ -and $_.Length -ge 3 } | Select-Object -Unique)
    foreach ($mk in @("$hx\RecentDocs", "$hx\ComDlg32\OpenSavePidlMRU", "$hx\ComDlg32\LastVisitedPidlMRU", "$hx\ComDlg32\OpenSaveMRU")) {
        try {
            if (-not (Test-Path -LiteralPath $mk)) { continue }
            $keys = @(Get-Item -LiteralPath $mk) + @(Get-ChildItem -LiteralPath $mk -Recurse -ErrorAction SilentlyContinue)
            foreach ($k in $keys) {
                foreach ($vn in $k.GetValueNames()) {
                    if ($vn -eq 'MRUListEx' -or $vn -eq 'MRUList' -or $vn -eq '') { continue }
                    $v = $k.GetValue($vn); $txt = ''
                    if ($v -is [byte[]]) { $txt = [Text.Encoding]::Unicode.GetString($v) + ' ' + [Text.Encoding]::Default.GetString($v) } elseif ($v -is [string]) { $txt = $v }
                    if (-not $txt) { continue }
                    foreach ($lf in $leaves) { if ($txt.IndexOf($lf, [StringComparison]::OrdinalIgnoreCase) -ge 0) { $c.mru += ,@($k.PSPath, $vn, 'mru'); break } }
                }
            }
        } catch {}
    }
    return $c
}

function Find-Leftovers {
    if ($action -eq 'pgerase') { return @($script:extraLeft) }
    $out = @()
    $generic = @('bin', 'data', 'app', 'apps', 'tools', 'files', 'temp', 'tmp', 'cache', 'logs', 'program', 'programs', 'software', 'common', 'shared', 'microsoft', 'windows', 'system', 'users', 'documents', 'downloads', 'desktop', 'pictures', 'music', 'videos', 'local', 'roaming', 'packages')
    $names = @()
    foreach ($t in $targets) { if ([SF.Eraser]::Exists($t) -eq 2) { $nm = Split-Path $t -Leaf; if ($nm -and $nm.Length -ge 4 -and $generic -notcontains $nm.ToLower()) { $names += $nm } } }
    $names = @($names | Select-Object -Unique)
    foreach ($nm in $names) {
        foreach ($base in @($env:APPDATA, $env:LOCALAPPDATA, "$env:LOCALAPPDATA\Programs", $env:ProgramData, "$env:APPDATA\Microsoft\Windows\Start Menu\Programs", "$env:ProgramData\Microsoft\Windows\Start Menu\Programs")) {
            if (-not $base) { continue }
            $cand = Join-Path $base $nm
            if ((Test-Path -LiteralPath $cand -PathType Container) -and -not (Test-Protected $cand)) {
                $isT = $false; foreach ($t in $targets) { if ($cand -ieq $t) { $isT = $true } }
                if (-not $isT) { [SF.Eraser]::Reset(); [SF.Eraser]::MeasureAll([string[]]@($cand)); $out += @{ id = (Get-Id ('dir|' + $cand)); kind = 'Folder'; path = $cand; bytes = [long][SF.Eraser]::Bytes } }
            }
        }
        foreach ($rk in @("HKCU:\Software\$nm", "HKLM:\SOFTWARE\$nm", "HKLM:\SOFTWARE\WOW6432Node\$nm")) {
            if (Test-Path -LiteralPath $rk) { $out += @{ id = (Get-Id ('reg|' + $rk)); kind = 'Registry key'; path = $rk; bytes = 0 } }
        }
    }
    return $out
}

function Describe-Item([string]$p) {
    [SF.Eraser]::Reset(); [SF.Eraser]::MeasureAll([string[]]@($p))
    $e = [SF.Eraser]::Exists($p); $type = 'File'; if ($e -eq 2) { $type = 'Folder' }
    return @($p, $type, [string][SF.Eraser]::Files, [string][SF.Eraser]::Dirs, (Fmt-Size ([double][SF.Eraser]::Bytes)))
}

if ($action -eq 'programs') {
    Prog 6 'Reading installed programs'
    $inv = @(PG-Inventory $true $true)
    $nApps = @($inv | Where-Object { $_.type -eq 'exe' -or $_.type -eq 'msi' }).Count
    $nStore = @($inv | Where-Object { $_.type -eq 'store' }).Count
    $nLeft = @($inv | Where-Object { $_.type -eq 'orphan' }).Count
    $res.extra = @{ programs = @($inv) }
    Add-Verdict 'Programs found' 'info' ("$nApps desktop program(s), $nStore Store app(s), $nLeft leftover folder(s).")
}
elseif ($action -eq 'pgplan') {
    if (-not $pgProgs.Count) {
        Add-Verdict 'Nothing to remove' 'bad' 'None of the selected programs could be read. Scan again and retry.'
        if ($pgNoted.Count) { Add-Section 'Not readable' @('Program', 'Reason') $pgNoted }
    }
    else {
        Prog 12 'Measuring what was found'
        $k = 0
        foreach ($cd in $pgCands) {
            $k++
            if ($cd.kind -eq 'Folder') { [SF.Eraser]::Reset(); [SF.Eraser]::MeasureAll([string[]]@($cd.path)); $cd.bytes = [long][SF.Eraser]::Bytes }
            if (($k % 4) -eq 0) { Prog (12 + 28 * $k / [math]::Max(1, $pgCands.Count)) 'Measuring what was found' $cd.path }
        }
        $outP = @()
        foreach ($pr in $pgProgs) {
            $psz = [long]0; foreach ($cd in @($pgCands | Where-Object { $_.prog -eq $pr.id -and $_.kind -eq 'Folder' })) { $psz += [long]$cd.bytes }
            $outP += ,@{ id = $pr.id; name = $pr.name; publisher = $pr.publisher; version = $pr.version; type = $pr.type; method = (PG-Method $pr); locs = @($pr.locs); key = $pr.key; pkg = $pr.pkg; path = $pr.orphanPath; shared = [bool]$pr.shared; size = $psz }
        }
        Prog 45 'Looking for programs that use them'
        $ctx = Get-Context
        $lk = @(); foreach ($p in $ctx.procs) { $lk += ,@('Running program', "$($p[1]) (PID $($p[0]))") }
        foreach ($s in $ctx.services) { $lk += ,@('Windows service', "$($s[1]) [$($s[0])]") }
        foreach ($tk in $ctx.tasks) { $lk += ,@('Scheduled task', $tk[0]) }
        if ($lk.Count) { Add-Section 'Programs that use these items' @('Kind', 'Name') $lk 'They are closed first if you allow it; otherwise the delete is finished at the next restart.' }
        Prog 75 'Looking for traces'
        $tr = @()
        $tr += ,@('Recent-items shortcuts', [string](@($ctx.lnks | Where-Object { $_[0] -eq 'recent' }).Count))
        $tr += ,@('Jump-list files', [string]$ctx.jump.Count)
        $tr += ,@('Prefetch files', [string]$ctx.prefetch.Count)
        $tr += ,@('Usage-history registry entries', [string]$ctx.mru.Count)
        $tr += ,@('Start menu / desktop / startup shortcuts', [string](@($ctx.lnks | Where-Object { $_[0] -eq 'startmenu' }).Count))
        $tr += ,@('Startup registry entries', [string]$ctx.run.Count)
        $tr += ,@('Install / uninstall registrations', [string]$ctx.uninst.Count)
        $tr += ,@('Firewall rules', [string]$ctx.fw.Count)
        Add-Section 'Traces found on this PC' @('Kind', 'Count') $tr
        if ($pgNoted.Count) { Add-Section 'Not readable' @('Program', 'Reason') $pgNoted }
        $res.extra = @{ programs = @($outP); cands = @($pgCands) }
        Add-Verdict 'Ready' 'info' ("$($pgProgs.Count) program(s) and $($pgCands.Count) related item(s) found. Review the list, then confirm.")
    }
}
elseif ($targets.Count -eq 0 -and $action -ne 'pgerase') {
    if ($skipped.Count) { Add-Section 'Refused / not found' @('Path', 'Reason') $skipped }
    Add-Verdict 'Nothing to delete' 'bad' 'None of the paths can be deleted. Check the list below.'
}
elseif ($action -eq 'analyze') {
    Prog 10 'Measuring the targets'
    $rows = @(); foreach ($t in $targets) { $rows += ,(Describe-Item $t) }
    Add-Section 'Targets' @('Path', 'Type', 'Files', 'Folders', 'Size') $rows
    if ($skipped.Count) { Add-Section 'Refused / not found' @('Path', 'Reason') $skipped }
    Prog 35 'Looking for programs that use them'
    $ctx = Get-Context
    $lk = @(); foreach ($p in $ctx.procs) { $lk += ,@('Running program', "$($p[1]) (PID $($p[0]))") }
    foreach ($s in $ctx.services) { $lk += ,@('Windows service', "$($s[1]) [$($s[0])]") }
    foreach ($tk in $ctx.tasks) { $lk += ,@('Scheduled task', $tk[0]) }
    foreach ($t in $targets) { if ([SF.Eraser]::Exists($t) -eq 1) { $l = [SF.Eraser]::Lockers([string[]]@($t)); foreach ($ln in ($l -split "`n" | Where-Object { $_ })) { $pp = $ln -split '\|'; $lk += ,@('Holding the file open', "$($pp[1]) (PID $($pp[0]))") } } }
    if ($lk.Count) { Add-Section 'Programs that use these items' @('Kind', 'Name') $lk 'They are closed first if you allow it; otherwise the delete is finished at the next restart.' }
    Prog 65 'Looking for traces'
    $tr = @()
    $tr += ,@('Recent-items shortcuts', [string](@($ctx.lnks | Where-Object { $_[0] -eq 'recent' }).Count))
    $tr += ,@('Jump-list files', [string]$ctx.jump.Count)
    $tr += ,@('Prefetch files', [string]$ctx.prefetch.Count)
    $tr += ,@('Usage-history registry entries', [string]$ctx.mru.Count)
    $tr += ,@('Start menu / desktop / startup shortcuts', [string](@($ctx.lnks | Where-Object { $_[0] -eq 'startmenu' }).Count))
    $tr += ,@('Startup registry entries', [string]$ctx.run.Count)
    $tr += ,@('Install / uninstall registrations', [string]$ctx.uninst.Count)
    $tr += ,@('Firewall rules', [string]$ctx.fw.Count)
    Add-Section 'Traces found on this PC' @('Kind', 'Count') $tr
    $left = @(Find-Leftovers)
    $res.extra = @{ targets = @($targets); leftovers = @($left) }
    Add-Verdict 'Ready' 'info' ("$($targets.Count) item(s) can be deleted. Choose the options below, then confirm.")
    if ($left.Count) { Add-Verdict 'Leftovers' 'warn' ("$($left.Count) possible leftover(s) with the same name were found. Tick only the ones you are sure about.") }
}
elseif ($action -eq 'erase' -or $action -eq 'pgerase') {
    $kill = [bool]$opts.kill; $passes = [int]$opts.shred; if ($passes -notin 0, 1, 3) { $passes = 0 }
    $doTraces = [bool]$opts.traces; $doStartup = [bool]$opts.startup; $doReg = [bool]$opts.reg; $doThumbs = [bool]$opts.thumbs; $doWipe = [bool]$opts.wipe
    $leftIds = @($opts.leftIds | ForEach-Object { [string]$_ })
    Prog 3 'Collecting what is tied to the targets'
    $ctx = Get-Context
    $notes = @()

    # 1) the targets' own services, tasks and running programs
    if ($doReg -or $kill) {
        Prog 8 'Stopping services and tasks of the targets'
        foreach ($s in $ctx.services) { try { Stop-Service -Name $s[0] -Force -ErrorAction SilentlyContinue; if ($doReg) { & sc.exe delete $s[0] 2>&1 | Out-Null; $notes += ,@('Service removed', $s[0]) } } catch {} }
        if ($doReg) { foreach ($tk in $ctx.tasks) { try { Unregister-ScheduledTask -TaskName $tk[1] -TaskPath $tk[2] -Confirm:$false -ErrorAction SilentlyContinue; $notes += ,@('Scheduled task removed', $tk[0]) } catch {} } }
    }
    if ($kill) {
        Prog 12 'Closing programs that run from the targets'
        foreach ($pr in $ctx.procs) { if ($protectedProcs -notcontains ([string]$pr[1]).ToLower().Replace('.exe', '')) { try { Stop-Process -Id $pr[0] -Force -ErrorAction SilentlyContinue; $notes += ,@('Program closed', "$($pr[1]) (PID $($pr[0]))") } catch {} } }
        Start-Sleep -Milliseconds 600
    }

    # 2) delete
    Prog 15 'Measuring'
    [SF.Eraser]::Reset(); [SF.Eraser]::MeasureAll([string[]]$targets)
    $totBytes = [double][SF.Eraser]::Bytes; $totFiles = [double][SF.Eraser]::Files
    [SF.Eraser]::Reset()
    [SF.Eraser]::StartDelete([string[]]$targets, $passes)
    while ([SF.Eraser]::Busy) {
        if (Test-Cancel) { [SF.Eraser]::Cancel = $true }
        $pc = 0; if ($totFiles -gt 0) { $pc = 100.0 * [double][SF.Eraser]::Files / $totFiles }
        Prog (18 + 0.5 * $pc) 'Deleting' ("{0} files | {1}" -f [SF.Eraser]::Files, [SF.Eraser]::Current)
        Start-Sleep -Milliseconds 400
    }
    $delFiles = [long][SF.Eraser]::Files; $delBytes = [double][SF.Eraser]::Bytes

    # 3) whatever refused: take ownership, close the locking programs, retry, then schedule for restart
    $fails = @([SF.Eraser]::Failures()); $sched = @(); $stillBad = @()
    $leftT = @($targets | Where-Object { [SF.Eraser]::Exists($_) -ne 0 })
    if (($fails.Count -or $leftT.Count) -and -not $script:cancelled) {
        Prog 70 'Forcing the items that refused to go' "$($fails.Count) item(s)"
        $items = @(); foreach ($f in $fails) { $i = $f.IndexOf('|'); if ($i -gt 0) { $items += ,@([int]$f.Substring(0, $i), $f.Substring($i + 1)) } }
        $files = @($items | Where-Object { [SF.Eraser]::Exists($_[1]) -eq 1 } | Select-Object -First 3000)
        $dirs = @($items | Where-Object { [SF.Eraser]::Exists($_[1]) -eq 2 } | Sort-Object { $_[1].Length } -Descending)
        foreach ($it in @($files) + @($dirs)) {
            if (Test-Cancel) { break }
            $p = $it[1]
            if ([SF.Eraser]::Exists($p) -eq 0) { continue }
            if ($it[0] -in 5, 1314, 1346) {
                & takeown.exe /f $p /a 2>&1 | Out-Null
                & icacls.exe $p /grant '*S-1-5-32-544:F' /c /q 2>&1 | Out-Null
                [void][SF.Eraser]::DeleteOne($p, 0)
                if ([SF.Eraser]::Exists($p) -eq 0) { continue }
            }
            if ([SF.Eraser]::Exists($p) -eq 1) {
                $lockers = [SF.Eraser]::Lockers([string[]]@($p))
                foreach ($ln in ($lockers -split "`n" | Where-Object { $_ })) {
                    $pp = $ln -split '\|'
                    $pn = ([string]$pp[1]).ToLower().Replace('.exe', '')
                    if ($kill -and $pp[2] -ne '3' -and $pp[2] -ne '4' -and $pp[2] -ne '1000' -and [int]$pp[0] -ne $PID -and [int]$pp[0] -gt 4 -and $protectedProcs -notcontains $pn) {
                        try { Stop-Process -Id ([int]$pp[0]) -Force -ErrorAction SilentlyContinue; $notes += ,@('Program closed (it held a file open)', "$($pp[1]) (PID $($pp[0]))") } catch {}
                    }
                }
                Start-Sleep -Milliseconds 300
            }
            [void][SF.Eraser]::DeleteOne($p, 0)
            if ([SF.Eraser]::Exists($p) -ne 0) {
                if ([SF.Eraser]::ScheduleDelete($p)) { $sched += $p } else { $stillBad += $p }
            }
        }
        # final sweep: the targets themselves (a folder is only removed once everything inside it is gone)
        foreach ($t in @($targets | Sort-Object { $_.Length } -Descending)) {
            if (Test-Cancel) { break }
            if ([SF.Eraser]::Exists($t) -eq 0) { continue }
            Prog 74 'Finishing the remaining items' $t
            [void][SF.Eraser]::DeleteOne($t, 0)
            if ([SF.Eraser]::Exists($t) -ne 0) {
                if ([SF.Eraser]::Exists($t) -eq 2) { & takeown.exe /f $t /r /d y 2>&1 | Out-Null; & icacls.exe $t /grant '*S-1-5-32-544:F' /t /c /q 2>&1 | Out-Null }
                else { & takeown.exe /f $t /a 2>&1 | Out-Null; & icacls.exe $t /grant '*S-1-5-32-544:F' /c /q 2>&1 | Out-Null }
                [void][SF.Eraser]::DeleteOne($t, 0)
            }
            if ([SF.Eraser]::Exists($t) -ne 0) {
                if ([SF.Eraser]::ScheduleDelete($t)) { if ($sched -notcontains $t) { $sched += $t } } elseif ($stillBad -notcontains $t) { $stillBad += $t }
            }
            elseif ($sched -contains $t) { $sched = @($sched | Where-Object { $_ -ne $t }) }
        }
    }

    # 4) traces
    $removed = @()
    function Del-File([string]$f) { try { Remove-Item -LiteralPath $f -Force -ErrorAction Stop; return $true } catch { return $false } }
    if ($doTraces -and -not $script:cancelled) {
        Prog 78 'Removing usage traces'
        $n = 0; foreach ($l in @($ctx.lnks | Where-Object { $_[0] -eq 'recent' })) { if (Del-File $l[1]) { $n++ } }; $removed += ,@('Recent-items shortcuts', [string]$n)
        $n = 0; foreach ($f in $ctx.jump) { if (Del-File $f) { $n++ } }; $removed += ,@('Jump-list files', [string]$n)
        $n = 0; foreach ($f in $ctx.prefetch) { if (Del-File $f) { $n++ } }; $removed += ,@('Prefetch files', [string]$n)
        $n = 0
        foreach ($m in $ctx.mru) {
            try {
                Remove-ItemProperty -LiteralPath $m[0] -Name $m[1] -ErrorAction Stop; $n++
                if ($m[2] -eq 'mru') {
                    $idx = 0
                    if ([int]::TryParse($m[1], [ref]$idx)) {
                        $ml = (Get-ItemProperty -LiteralPath $m[0] -Name MRUListEx -ErrorAction SilentlyContinue).MRUListEx
                        if ($ml) {
                            $ints = @(); for ($i = 0; $i + 3 -lt $ml.Length; $i += 4) { $ints += [BitConverter]::ToInt32($ml, $i) }
                            $ints = @($ints | Where-Object { $_ -ne $idx -and $_ -ne -1 })
                            $nb = New-Object 'System.Collections.Generic.List[byte]'
                            foreach ($x in $ints) { $nb.AddRange([BitConverter]::GetBytes([int]$x)) }
                            $nb.AddRange([BitConverter]::GetBytes([int]-1))
                            Set-ItemProperty -LiteralPath $m[0] -Name MRUListEx -Value ([byte[]]$nb.ToArray()) -Type Binary -ErrorAction SilentlyContinue
                        }
                    }
                }
            } catch {}
        }
        $removed += ,@('Usage-history registry entries', [string]$n)
    }
    if ($doStartup -and -not $script:cancelled) {
        Prog 84 'Removing startup entries and shortcuts'
        $n = 0; foreach ($l in @($ctx.lnks | Where-Object { $_[0] -eq 'startmenu' })) { if (Del-File $l[1]) { $n++ } }; $removed += ,@('Start menu / desktop / startup shortcuts', [string]$n)
        $n = 0; foreach ($r in $ctx.run) { try { Remove-ItemProperty -LiteralPath $r[0] -Name $r[1] -ErrorAction Stop; $n++ } catch {} }; $removed += ,@('Startup registry entries', [string]$n)
    }
    if ($doReg -and -not $script:cancelled) {
        Prog 88 'Removing program registrations'
        $n = 0; foreach ($u in $ctx.uninst) { try { Remove-Item -LiteralPath $u -Recurse -Force -ErrorAction Stop; $n++ } catch {} }; $removed += ,@('Install / uninstall registrations', [string]$n)
        $n = 0; $fwk = 'HKLM:\SYSTEM\CurrentControlSet\Services\SharedAccess\Parameters\FirewallPolicy\FirewallRules'
        foreach ($f in $ctx.fw) { try { Remove-ItemProperty -LiteralPath $fwk -Name $f -ErrorAction Stop; $n++ } catch {} }; $removed += ,@('Firewall rules', [string]$n)
    }

    # 5) leftovers the user ticked
    if ($leftIds.Count -and -not $script:cancelled) {
        Prog 91 'Removing the selected leftovers'
        $lrows = @()
        foreach ($lo in @(Find-Leftovers)) {
            if ($leftIds -notcontains $lo.id) { continue }
            if ($lo.kind -eq 'Folder') { [SF.Eraser]::Reset(); $rc = [SF.Eraser]::DeleteOne($lo.path, $passes); $ok = ([SF.Eraser]::Exists($lo.path) -eq 0) }
            elseif ($lo.kind -eq 'Service') { try { Stop-Service -Name $lo.path -Force -ErrorAction SilentlyContinue; & sc.exe delete $lo.path 2>&1 | Out-Null; $ok = (@(0, 1060, 1072) -contains $LASTEXITCODE) } catch { $ok = $false } }
            elseif ($lo.kind -eq 'Scheduled task') { try { Unregister-ScheduledTask -TaskName $lo.taskName -TaskPath $lo.taskPath -Confirm:$false -ErrorAction Stop; $ok = $true } catch { $ok = $false } }
            elseif (-not (Test-Path -LiteralPath $lo.path)) { $ok = $true }
            else { try { Remove-Item -LiteralPath $lo.path -Recurse -Force -ErrorAction Stop; $ok = $true } catch { $ok = $false } }
            $st2 = 'Removed'; if (-not $ok) { $st2 = 'Could not remove' }
            $lrows += ,@($lo.kind, $lo.path, $st2)
        }
        if ($lrows.Count) { Add-Section 'Leftovers' @('Kind', 'Path', 'Result') $lrows }
    }
    if ($doThumbs -and -not $script:cancelled) {
        Prog 94 'Clearing the thumbnail and icon cache'
        try {
            Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue; Start-Sleep -Milliseconds 800
            $n = 0; foreach ($f in @(Get-ChildItem -LiteralPath "$env:LOCALAPPDATA\Microsoft\Windows\Explorer" -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^(thumbcache|iconcache)_.*\.db$' })) { if (Del-File $f.FullName) { $n++ } }
            if (Del-File "$env:LOCALAPPDATA\IconCache.db") { $n++ }
            Start-Process explorer.exe
            $removed += ,@('Thumbnail / icon cache files', [string]$n)
        } catch { try { Start-Process explorer.exe } catch {} }
    }
    if ($doWipe -and -not $script:cancelled) {
        $drives = @($targets | Where-Object { $_ -match '^[A-Za-z]:' } | ForEach-Object { $_.Substring(0, 1).ToUpper() } | Select-Object -Unique)
        $leftNow = @($targets | Where-Object { [SF.Eraser]::Exists($_) -ne 0 }).Count
        foreach ($dv in $drives) {
            Prog 95 "Overwriting the free space on ${dv}:" ('Deleted files: {0} | items still present: {1}' -f $delFiles, $leftNow)
            [SF.Eraser]::StartWipe($dv)
            while ([SF.Eraser]::WipeBusy) {
                if (Test-Cancel) { [SF.Eraser]::Cancel = $true }
                $wt = [double][SF.Eraser]::WipeTotal; $wd = [double][SF.Eraser]::WipeDone
                $wp = 0; if ($wt -gt 0) { $wp = $wd / $wt }
                Prog (95 + 4 * $wp) "Overwriting the free space on ${dv}:" (('{0} of {1} ({2:N0}%) | deleted files: {3} | items still present: {4}') -f (Fmt-Size $wd), (Fmt-Size $wt), (100 * $wp), $delFiles, $leftNow)
                Start-Sleep -Milliseconds 500
            }
            if ([SF.Eraser]::WipeErr) { $removed += ,@("Free space on ${dv}:", ('Stopped: ' + [SF.Eraser]::WipeErr)) }
            elseif ($script:cancelled) { $removed += ,@("Free space on ${dv}:", 'Cancelled') }
            else { $removed += ,@("Free space overwritten on ${dv}:", ('Done (' + (Fmt-Size ([double][SF.Eraser]::WipeDone)) + ')')) }
        }
    }

    if ($action -eq 'pgerase' -and -not $script:cancelled) {
        Prog 97 'Tidying empty vendor folders'
        $tidy = PG-CleanEmpty @($pgCands | Where-Object { $selIds -contains $_.id })
        if ($tidy) { $removed += ,@('Empty vendor folders / keys', [string]$tidy) }
    }

    # 6) verify
    Prog 99 'Checking the result'
    $remain = @(); foreach ($t in $targets) { if ([SF.Eraser]::Exists($t) -ne 0) { $remain += $t } }
    $sum = @(@('Files deleted', [string]$delFiles), @('Size deleted', (Fmt-Size $delBytes)), @('Overwrite passes', [string]$passes), @('Items scheduled for the next restart', [string]$sched.Count), @('Items that could not be removed', [string]$stillBad.Count))
    if ($action -eq 'pgerase') {
        $prow = @(); $anyListed = $false
        foreach ($u in $pgRows) {
            $listed = 'No'
            if ($u.type -eq 'store') { if (@(Get-AppxPackage -AllUsers -Name $u.appxName -ErrorAction SilentlyContinue).Count) { $listed = 'Yes' } }
            elseif ($u.key -and (Test-Path -LiteralPath $u.key)) { $listed = 'Yes' }
            if ($listed -eq 'Yes') { $anyListed = $true }
            $prow += ,@($u.name, $u.method, $u.result, $listed)
        }
        if ($prow.Count) { Add-Section 'Programs' @('Program', 'Method', 'Result', 'Still installed') $prow }
        if ($pgPre.Count) { Add-Section 'Before the uninstall' @('Step', 'Result') $pgPre }
        if ($pgNoted.Count) { Add-Section 'Not readable' @('Program', 'Reason') $pgNoted }
        if (-not $script:cancelled) {
            if ($prow.Count -and -not $anyListed) { Add-Verdict 'Uninstalled' 'ok' 'The selected programs are no longer installed.' }
            elseif ($anyListed) { Add-Verdict 'Still installed' 'bad' 'At least one program is still registered. Close any window the uninstaller opened and run the scan again.' }
        }
    }
    Add-Section 'Result' @('Item', 'Value') $sum
    if ($notes.Count) { Add-Section 'Programs and services stopped' @('Action', 'Name') $notes }
    if ($removed.Count) { Add-Section 'Traces removed' @('Kind', 'Count') $removed }
    if ($sched.Count) { Add-Section 'Will be deleted at the next restart' @('Path') @($sched | ForEach-Object { ,@($_) }) }
    if ($stillBad.Count) { Add-Section 'Could not be removed' @('Path') @($stillBad | ForEach-Object { ,@($_) }) }
    if ($skipped.Count) { Add-Section 'Refused / not found' @('Path', 'Reason') $skipped }
    if ($script:cancelled) { Add-Verdict 'Cancelled' 'warn' 'The job was cancelled. Some items may remain.' }
    elseif ($remain.Count -eq 0) { Add-Verdict 'Deleted' 'ok' 'The selected items are gone from the disk.' }
    elseif ($sched.Count -ge $remain.Count -and $stillBad.Count -eq 0) { Add-Verdict 'Restart needed' 'warn' 'Some items are locked by Windows. They are scheduled for deletion at the next restart.' }
    else { Add-Verdict 'Some items remain' 'bad' 'A few items could not be removed. They may be protected by Windows or a security driver.' }
    if ($passes -gt 0) { Add-Verdict 'Overwrite' 'info' 'File contents were overwritten before deletion. On SSDs and flash drives the controller may keep old copies; encrypt the drive or use the free-space overwrite option for better cover.' }
    else { Add-Verdict 'Recoverable?' 'info' 'Files were deleted without overwriting. Recovery tools may still find them until the space is reused. Use overwrite passes or the free-space overwrite to prevent that.' }
    Add-Verdict 'Limits' 'info' 'Windows may still keep copies in System Restore points, backups, cloud sync, or the search index. This tool cannot reach other computers or external backups.'
}
else { throw 'Unknown action.' }
'@

$tb_diskfix = @'
$res.title = 'Disk Repair'
#DISK_CS#
$action = [string]$opts.action
$hasStorage = [bool](Get-Command Get-Disk -ErrorAction SilentlyContinue)

function Read-Shared([string]$f) {
    try { $fs = [IO.File]::Open($f, 'Open', 'Read', [IO.FileShare]'ReadWrite,Delete'); $sr = New-Object IO.StreamReader($fs, [Text.Encoding]::Default); $t = $sr.ReadToEnd(); $sr.Close(); return $t } catch { return '' }
}
function To-GB([double]$b) { return [math]::Round($b / 1GB, 1) }

# ---------------------------------------------------------------- inventory (read-only)
function Get-Inventory {
    $items = @(); $global:hwAny = $false
    $smartBad = $false
    try { foreach ($f in @(Get-CimInstance -Namespace root\wmi -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop)) { if ($f.PredictFailure) { $smartBad = $true } } } catch {}
    if ($hasStorage) {
        $pds = @(); try { $pds = @(Get-PhysicalDisk -ErrorAction Stop) } catch {}
        foreach ($d in @(Get-Disk -ErrorAction SilentlyContinue | Sort-Object Number)) {
            $n = [int]$d.Number
            $bus = [string]$d.BusType
            $removable = ($bus -in 'USB', 'SD', 'MMC')
            $pd = $pds | Where-Object { [string]$_.DeviceId -eq [string]$n } | Select-Object -First 1
            $dIssues = @(); $hw = $false
            if ($d.IsOffline) { $dIssues += 'offline' }
            if ($d.IsReadOnly) { $dIssues += 'readonly' }
            if ($pd -and [string]$pd.HealthStatus -ne 'Healthy' -and [string]$pd.HealthStatus -ne '') { $hw = $true }
            try { $rc = Get-StorageReliabilityCounter -PhysicalDisk $pd -ErrorAction Stop; if ($rc -and ([int64]$rc.ReadErrorsUncorrected -gt 0)) { $hw = $true } } catch {}
            if ($smartBad -and -not $removable) { $hw = $true }
            if ($hw) { $dIssues += 'hw'; $global:hwAny = $true }
            $dTitle = "Disk $n - $($d.FriendlyName) ($bus, $(To-GB $d.Size) GB)"
            $parts = @(); try { $parts = @(Get-Partition -DiskNumber $n -ErrorAction Stop) } catch {}
            $made = 0
            foreach ($p in $parts) {
                $letter = ''; if ($p.DriveLetter) { $letter = ([string]$p.DriveLetter) + ':' }
                $vol = $null; try { $vol = Get-Volume -Partition $p -ErrorAction Stop } catch {}
                $fs = ''; if ($vol) { $fs = [string]$vol.FileSystem }
                $ptype = [string]$p.Type
                if (-not $letter -and ($ptype -in 'Reserved', 'System', 'Recovery', 'Unknown') -or ($p.Size -lt 33554432)) { continue }
                if (-not $letter -and -not $fs) { if ($ptype -ne 'Basic') { continue } }
                $issues = @($dIssues); $steps = @(); $rec = @()
                $title = $dTitle; if ($letter) { $title = "$letter  $([string]$vol.FileSystemLabel)  ($fs, $(To-GB $p.Size) GB)" }
                $sub = $dTitle
                if ($d.IsOffline -or $d.IsReadOnly) { $steps += 'online'; $rec += 'online' }
                if (-not $letter) {
                    if ($fs -and $fs -ne 'RAW' -and -not $d.IsSystem -and -not $d.IsBoot) { $issues += 'noletter'; $steps += 'letter'; $rec += 'letter' }
                    elseif (-not $fs -or $fs -eq 'RAW') { $issues += 'raw' }
                }
                if ($letter -and (-not $fs -or $fs -eq 'RAW')) { $issues += 'raw' }
                if ($letter -and $fs -and $fs -ne 'RAW' -and -not $d.IsOffline) {
                    $health = [string]$vol.HealthStatus
                    $dirty = $false
                    try { $o = (& fsutil.exe dirty query $letter 2>&1 | Out-String); if ($o -match '(?i)\bis Dirty' -and $o -notmatch '(?i)NOT Dirty') { $dirty = $true } } catch {}
                    if ($dirty) { $issues += 'dirty' }
                    if ($health -and $health -ne 'Healthy') { $issues += 'unhealthy' }
                    $steps += 'chkscan'
                    if ($dirty -or ($health -and $health -ne 'Healthy')) { $rec += 'chkscan'; if (-not $hw) { $steps += 'spot', 'chkfix'; $rec += 'chkfix' } else { $steps += 'spot', 'chkfix' } }
                    else { $steps += 'spot', 'chkfix' }
                    $steps += 'chkbad'
                    if ($removable) {
                        try {
                            $hid = @(Get-ChildItem -LiteralPath "$letter\" -Force -ErrorAction Stop | Where-Object { (([int]$_.Attributes -band 6) -eq 6) -and ($_.Name -notin 'System Volume Information', '$RECYCLE.BIN', 'RECYCLER') })
                            $lnks = @(Get-ChildItem -LiteralPath "$letter\" -Force -Filter *.lnk -File -ErrorAction SilentlyContinue)
                            $dn = @(Get-ChildItem -LiteralPath "$letter\" -Force -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name.ToLower() })
                            $fake = @($lnks | Where-Object { $dn -contains $_.BaseName.ToLower() })
                            if ($hid.Count -gt 0) { $issues += 'hidden'; $steps += 'unhide'; $rec += 'unhide' }
                            if ($fake.Count -gt 0 -or (Test-Path -LiteralPath "$letter\autorun.inf")) { $issues += 'lnk'; $steps += 'lnkclean' }
                        } catch {}
                        $steps += 'reset'
                    }
                }
                if ($issues.Count -eq 0) { $issues += 'ok' }
                $status = 'ok'
                foreach ($i in $issues) { if ($i -in 'raw', 'hw', 'unhealthy', 'offline') { $status = 'bad' } elseif ($i -ne 'ok' -and $status -eq 'ok') { $status = 'warn' } }
                $key = 'P' + $n + '-' + $p.PartitionNumber
                $items += @{ key = $key; kind = 'volume'; letter = $letter; disk = $n; title = $title; sub = $sub; status = $status; issues = @($issues | Select-Object -Unique); steps = @($steps | Select-Object -Unique); rec = @($rec | Select-Object -Unique); hw = $hw; fs = $fs; removable = $removable; sizeGB = (To-GB $p.Size); freeGB = $(if ($vol) { To-GB $vol.SizeRemaining } else { 0 }) }
                $made++
            }
            if ($made -eq 0) {
                $issues = @($dIssues); $steps = @('rescan'); $rec = @()
                if ($d.IsOffline -or $d.IsReadOnly) { $steps = @('online', 'rescan'); $rec = @('online') }
                if ([string]$d.PartitionStyle -eq 'RAW') { $issues += 'rawdisk' }
                if ($issues.Count -eq 0) { $issues += 'ok' }
                $status = 'warn'; if ($issues -contains 'hw' -or $issues -contains 'offline') { $status = 'bad' }
                $items += @{ key = ('D' + $n); kind = 'disk'; letter = ''; disk = $n; title = $dTitle; sub = 'No usable partition was found'; status = $status; issues = @($issues | Select-Object -Unique); steps = @($steps); rec = @($rec); hw = $hw; fs = ''; removable = $removable; sizeGB = (To-GB $d.Size); freeGB = 0 }
            }
        }
    }
    else {
        foreach ($ld in @(Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DriveType -in 2, 3 -and $_.Size })) {
            $issues = @('ok'); $steps = @('chkscan', 'chkfix'); $rec = @()
            if (-not $ld.FileSystem) { $issues = @('raw'); $steps = @() }
            $items += @{ key = ('L' + $ld.DeviceID); kind = 'volume'; letter = [string]$ld.DeviceID; disk = -1; title = "$($ld.DeviceID)  $($ld.VolumeName)  ($($ld.FileSystem), $(To-GB $ld.Size) GB)"; sub = 'Windows 7 / 8 compatible mode'; status = $(if ($issues -contains 'raw') { 'bad' } else { 'ok' }); issues = $issues; steps = $steps; rec = $rec; hw = $false; fs = [string]$ld.FileSystem; removable = ($ld.DriveType -eq 2); sizeGB = (To-GB $ld.Size); freeGB = (To-GB $ld.FreeSpace) }
        }
    }
    return $items
}

function Run-Chk([string]$letter, [string[]]$flags, [string]$label, [bool]$feed) {
    $tmp = Join-Path $env:TEMP ('sf_chk_' + [guid]::NewGuid().ToString('N') + '.txt')
    $cmd = 'chkdsk.exe ' + $letter + ' ' + ($flags -join ' ') + ' > "' + $tmp + '" 2>&1'
    if ($feed) { $cmd = 'echo Y| ' + $cmd }
    $p = Start-Process cmd.exe -ArgumentList ('/c ' + $cmd) -WindowStyle Hidden -PassThru
    $pct = 0
    while (-not $p.HasExited) {
        if (Test-Cancel) { & taskkill.exe /T /F /PID $p.Id 2>&1 | Out-Null; break }
        $txt = Read-Shared $tmp
        $m = [regex]::Matches($txt, '(\d{1,3})\s*(?:%|percent)')
        if ($m.Count) { $pct = [int]$m[$m.Count - 1].Groups[1].Value }
        $st.detail = "$label : $pct %"; Save
        Start-Sleep -Seconds 1
    }
    $out = Read-Shared $tmp
    Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    $code = -1; try { $code = [int]$p.ExitCode } catch {}
    $lines = @($out -split "`r?`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -notmatch '^\d{1,3}\s*(%|percent)' })
    if ($lines.Count -gt 14) { $lines = $lines[($lines.Count - 14)..($lines.Count - 1)] }
    return @{ code = $code; lines = $lines }
}

# ================================================================ SCAN
if ($action -eq 'scan') {
    Prog 10 'Reading disks, partitions and volumes'
    $items = @(Get-Inventory)
    Prog 80 'Preparing the report'
    $drows = @()
    foreach ($it in $items) { $drows += ,@($it.title, [string]$it.sizeGB, [string]$it.fs, ($it.issues -join ', '), [string]$it.status) }
    Add-Section 'Disks and volumes' @('Item', 'Size GB', 'File system', 'Findings', 'Status') $drows 'Nothing was changed. Choose what to repair in the next screen.'
    $bad = @($items | Where-Object { $_.status -eq 'bad' }); $warn = @($items | Where-Object { $_.status -eq 'warn' })
    if ($global:hwAny) { Add-Verdict 'Disk hardware' 'bad' 'A disk reports hardware trouble (SMART / health). Copy your files first; heavy repairs can make a failing disk worse.' }
    if ($bad.Count) { Add-Verdict 'Problems' 'bad' "$($bad.Count) item(s) need attention." }
    if ($warn.Count) { Add-Verdict 'Warnings' 'warn' "$($warn.Count) item(s) have minor issues that can be fixed safely." }
    if (-not $bad.Count -and -not $warn.Count) { Add-Verdict 'Disks' 'ok' 'No problems were detected.' }
    if (-not $hasStorage) { Add-Verdict 'Compatibility' 'info' 'This Windows version has no Storage module, so only basic checks are available.' }
    $res.extra = @{ items = @($items) }
}

# ================================================================ SURFACE (read-only)
elseif ($action -eq 'surface') {
    $dev = $null
    if ([string]$opts.kind -eq 'volume' -and [string]$opts.letter -match '^[A-Za-z]:$') { $dev = '\\.\' + ([string]$opts.letter).ToUpper() }
    elseif ([string]$opts.kind -eq 'disk' -and [int]$opts.disk -ge 0) { $dev = '\\.\PhysicalDrive' + [int]$opts.disk }
    elseif ([string]$opts.kind -eq 'volume' -and [int]$opts.disk -ge 0) { $dev = '\\.\PhysicalDrive' + [int]$opts.disk }
    if (-not $dev) { throw 'Choose a disk or a volume to test.' }
    Prog 1 'Starting the read test' $dev
    [SF.DiskScan]::Start($dev, 1048576)
    $last = 0.0; $lastT = $sw.Elapsed.TotalSeconds; $speed = 0.0
    while ([SF.DiskScan]::Busy) {
        if (Test-Cancel) { [SF.DiskScan]::Cancel = $true }
        $tot = [double][SF.DiskScan]::Total; $done = [double][SF.DiskScan]::Done
        $now = $sw.Elapsed.TotalSeconds
        if ($now - $lastT -ge 1) { $speed = ($done - $last) / ($now - $lastT) / 1MB; $last = $done; $lastT = $now }
        $pc = 0; if ($tot -gt 0) { $pc = 100.0 * $done / $tot }
        Prog $pc 'Reading every sector (read-only)' ("{0:N0} MB/s | unreadable areas: {1} | slow areas: {2}" -f $speed, [SF.DiskScan]::BadAreas, [SF.DiskScan]::SlowAreas)
        Start-Sleep -Milliseconds 500
    }
    if ([SF.DiskScan]::Error) { throw [SF.DiskScan]::Error }
    $secs = [math]::Max(1, $sw.Elapsed.TotalSeconds)
    $done = [double][SF.DiskScan]::Done; $bk = [SF.DiskScan]::Buckets
    Add-Section 'Summary' @('Item', 'Value') @(@('Device', $dev), @('Scanned', (Fmt-Size $done)), @('Time', ('{0:N0} s' -f $secs)), @('Average speed', ('{0:N0} MB/s' -f ($done / $secs / 1MB))), @('Unreadable areas', [string][SF.DiskScan]::BadAreas), @('Unreadable size', (Fmt-Size ([double][SF.DiskScan]::BadBytes))), @('Slow areas (over 0.5 s)', [string][SF.DiskScan]::SlowAreas))
    Add-Section 'Read time per 1 MB block' @('Time', 'Blocks') @(@('under 10 ms', [string]$bk[0]), @('10 - 50 ms', [string]$bk[1]), @('50 - 150 ms', [string]$bk[2]), @('150 - 500 ms', [string]$bk[3]), @('0.5 - 1.5 s', [string]$bk[4]), @('over 1.5 s', [string]$bk[5]))
    $badRows = @(); foreach ($ln in ([SF.DiskScan]::GetBad() -split "`n" | Where-Object { $_ } | Select-Object -First 100)) { $pp = $ln -split '\|'; $badRows += ,@(('{0:N2} GB' -f ([double]$pp[0] / 1GB)), (Fmt-Size ([double]$pp[1]))) }
    if ($badRows.Count) { Add-Section 'Unreadable areas (offset)' @('Position', 'Size') $badRows }
    if ($script:cancelled) { Add-Verdict 'Read test' 'warn' 'Cancelled before the end.' }
    elseif ([SF.DiskScan]::BadAreas -gt 0) { Add-Verdict 'Surface' 'bad' 'Unreadable areas were found. Copy your files NOW, then replace the drive. Do not run chkdsk /r on it before you have a copy.' }
    elseif ([SF.DiskScan]::SlowAreas -gt 5) { Add-Verdict 'Surface' 'warn' 'Some areas respond very slowly. The drive is getting weak: make a backup soon.' }
    else { Add-Verdict 'Surface' 'ok' 'Every sector was read without errors.' }
}

# ================================================================ REPAIR (never formats, never deletes data)
elseif ($action -eq 'repair') {
    $letter = [string]$opts.letter; $dn = -1; try { $dn = [int]$opts.disk } catch {}
    if ($letter -and $letter -notmatch '^[A-Za-z]:$') { throw 'Invalid drive letter.' }
    $letter = $letter.ToUpper(); $force = [bool]$opts.force
    $order = @('online', 'rescan', 'letter', 'chkscan', 'unhide', 'lnkclean', 'spot', 'chkfix', 'chkbad', 'reset')
    $want = @($opts.steps | ForEach-Object { [string]$_ })
    $before = @(Get-Inventory | Where-Object { ($letter -and $_.letter -eq $letter) -or (-not $letter -and $_.disk -eq $dn) })
    $hw = $false; $fs = ''
    if ($before.Count) { $hw = [bool]$before[0].hw; $fs = [string]$before[0].fs }
    $isSys = ($letter -and $letter -ieq $env:SystemDrive)
    $rows = @(); $n = 0; $tot = [math]::Max(1, @($want | Where-Object { $order -contains $_ }).Count)
    $ntfs = ($fs -eq 'NTFS')
    foreach ($step in $order) {
        if ($want -notcontains $step) { continue }
        if (Test-Cancel) { break }
        Prog (5 + 85.0 * $n / $tot) "Step: $step" $letter; $n++
        switch ($step) {
            'online' {
                if ($dn -ge 0 -and $hasStorage) {
                    $dk = Get-Disk -Number $dn -ErrorAction SilentlyContinue
                    if ($dk -and $dk.IsOffline) { try { Set-Disk -Number $dn -IsOffline $false -ErrorAction Stop; $rows += ,@('Bring the disk online', 'Done') } catch { $rows += ,@('Bring the disk online', "Failed: $($_.Exception.Message)") } }
                    if ($dk -and $dk.IsReadOnly) { try { Set-Disk -Number $dn -IsReadOnly $false -ErrorAction Stop; $rows += ,@('Clear the read-only flag of the disk', 'Done') } catch { $rows += ,@('Clear the read-only flag of the disk', "Failed: $($_.Exception.Message)") } }
                }
                if ($letter) {
                    $dp = Join-Path $env:TEMP ('sf_dp_' + [guid]::NewGuid().ToString('N') + '.txt')
                    [IO.File]::WriteAllText($dp, "select volume $($letter.Substring(0,1))`r`nattributes volume clear readonly`r`n", [Text.Encoding]::ASCII)
                    $o = (& diskpart.exe /s $dp 2>&1 | Out-String); Remove-Item -LiteralPath $dp -Force -ErrorAction SilentlyContinue
                    $rows += ,@('Clear the read-only flag of the volume', (Trunc $o 160))
                }
            }
            'rescan' {
                try { Update-HostStorageCache -ErrorAction SilentlyContinue } catch {}
                if ($dn -ge 0 -and $hasStorage) { try { Update-Disk -Number $dn -ErrorAction SilentlyContinue } catch {} }
                $rows += ,@('Rescan the storage', 'Done')
            }
            'letter' {
                if ($dn -ge 0 -and $hasStorage) {
                    $assigned = 0
                    foreach ($p in @(Get-Partition -DiskNumber $dn -ErrorAction SilentlyContinue)) {
                        if ($p.DriveLetter -or [string]$p.Type -ne 'Basic' -or $p.Size -lt 33554432) { continue }
                        $v = $null; try { $v = Get-Volume -Partition $p -ErrorAction Stop } catch {}
                        if ($v -and $v.FileSystem -and $v.FileSystem -ne 'RAW') { try { Add-PartitionAccessPath -DiskNumber $dn -PartitionNumber $p.PartitionNumber -AssignDriveLetter -ErrorAction Stop; $assigned++ } catch {} }
                    }
                    $rows += ,@('Assign a drive letter', "$assigned partition(s)")
                }
            }
            'chkscan' {
                if (-not $letter) { $rows += ,@('Check the file system', 'Skipped: no drive letter'); break }
                if ($fs -eq 'RAW' -or -not $fs) { $rows += ,@('Check the file system', 'Skipped: the volume has no recognised file system (RAW). Use the recovery tools; do not format.'); break }
                $fl = @(); if ($ntfs -and [Environment]::OSVersion.Version.Build -ge 9200) { $fl = @('/scan') }
                $r = Run-Chk $letter $fl 'chkdsk (read-only check)' $false
                $v = 'No problems found.'; if ($r.code -eq 1 -or $r.code -eq 2) { $v = 'Problems were found (see the log). Run "Fix file system errors".' } elseif ($r.code -ge 3) { $v = 'chkdsk could not finish.' }
                $rows += ,@('Check the file system (read-only)', $v)
                foreach ($ln in $r.lines) { $rows += ,@('   chkdsk', (Trunc $ln 170)) }
            }
            'unhide' {
                if (-not $letter) { break }
                & attrib.exe -h -s /s /d "$letter\*" 2>&1 | Out-Null
                foreach ($sysn in @('System Volume Information', '$RECYCLE.BIN')) { if (Test-Path -LiteralPath "$letter\$sysn") { & attrib.exe +h +s "$letter\$sysn" 2>&1 | Out-Null } }
                $rows += ,@('Make hidden / system-flagged files visible again', 'Done (your files are not moved or changed)')
            }
            'lnkclean' {
                if (-not $letter) { break }
                $dnames = @(Get-ChildItem -LiteralPath "$letter\" -Force -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name.ToLower() })
                $c2 = 0
                foreach ($lk in @(Get-ChildItem -LiteralPath "$letter\" -Force -Filter *.lnk -File -ErrorAction SilentlyContinue)) { if ($dnames -contains $lk.BaseName.ToLower()) { try { Remove-Item -LiteralPath $lk.FullName -Force -ErrorAction Stop; $c2++ } catch {} } }
                if (Test-Path -LiteralPath "$letter\autorun.inf") { try { & attrib.exe -h -s -r "$letter\autorun.inf" 2>&1 | Out-Null; Remove-Item -LiteralPath "$letter\autorun.inf" -Force -ErrorAction Stop; $c2++ } catch {} }
                $rows += ,@('Remove fake folder shortcuts and autorun.inf', "$c2 item(s)")
            }
            'spot' {
                if ($hw -and -not $force) { $rows += ,@('Spot-fix', 'Skipped to protect your data (the disk reports hardware trouble). Copy your files first.'); break }
                if ($letter -and $ntfs -and (Get-Command Repair-Volume -ErrorAction SilentlyContinue)) { try { $o = (Repair-Volume -DriveLetter $letter.Substring(0, 1) -SpotFix -ErrorAction Stop | Out-String); $rows += ,@('Spot-fix (NTFS, fast)', (Trunc $o 160)) } catch { $rows += ,@('Spot-fix (NTFS, fast)', "Failed: $($_.Exception.Message)") } }
                else { $rows += ,@('Spot-fix', 'Skipped: needs an NTFS volume and Windows 8.1 or newer.') }
            }
            'chkfix' {
                if (-not $letter) { break }
                if ($fs -eq 'RAW' -or -not $fs) { $rows += ,@('Fix file system errors', 'Skipped: RAW volume. chkdsk cannot repair it and formatting would erase your files.'); break }
                if ($hw -and -not $force) { $rows += ,@('Fix file system errors', 'Skipped to protect your data (the disk reports hardware trouble). Copy your files first, or tick "I understand the risk".'); break }
                $r = Run-Chk $letter @('/f') 'chkdsk /f' $true
                $v = 'Finished: no errors.'; if ($r.code -eq 1) { $v = 'Errors were found and fixed.' } elseif ($r.code -eq 2) { $v = 'Disk cleanup was performed.' } elseif ($r.code -ge 3) { $v = 'chkdsk could not fix everything.' }
                if ($isSys) { $v = 'Scheduled: it runs at the next restart.' }
                $rows += ,@('Fix file system errors (chkdsk /f)', $v)
                foreach ($ln in $r.lines) { $rows += ,@('   chkdsk', (Trunc $ln 170)) }
            }
            'chkbad' {
                if (-not $letter) { break }
                if ($fs -eq 'RAW' -or -not $fs) { $rows += ,@('Find bad sectors', 'Skipped: RAW volume.'); break }
                if ($hw -and -not $force) { $rows += ,@('Find bad sectors', 'Skipped to protect your data (the disk reports hardware trouble). Run the read-only surface test instead.'); break }
                $r = Run-Chk $letter @('/r') 'chkdsk /r (can take hours)' $true
                $v = 'Finished.'; if ($isSys) { $v = 'Scheduled: it runs at the next restart.' }
                $rows += ,@('Find and recover bad sectors (chkdsk /r)', $v)
                foreach ($ln in $r.lines) { $rows += ,@('   chkdsk', (Trunc $ln 170)) }
            }
            'reset' {
                if ($dn -ge 0 -and $hasStorage) {
                    $dk = Get-Disk -Number $dn -ErrorAction SilentlyContinue
                    if ($dk -and [string]$dk.BusType -in 'USB', 'SD', 'MMC' -and -not $dk.IsBoot -and -not $dk.IsSystem) {
                        try {
                            $dev = Get-PnpDevice -Class DiskDrive -ErrorAction Stop | Where-Object { $_.FriendlyName -eq $dk.FriendlyName } | Select-Object -First 1
                            if ($dev) { Disable-PnpDevice -InstanceId $dev.InstanceId -Confirm:$false -ErrorAction Stop; Start-Sleep -Seconds 2; Enable-PnpDevice -InstanceId $dev.InstanceId -Confirm:$false -ErrorAction Stop; $rows += ,@('Restart the USB device driver', 'Done') }
                            else { $rows += ,@('Restart the USB device driver', 'Device not found') }
                        } catch { $rows += ,@('Restart the USB device driver', "Failed: $($_.Exception.Message)") }
                    }
                    else { $rows += ,@('Restart the USB device driver', 'Skipped: only removable drives are restarted.') }
                }
            }
        }
    }
    Prog 93 'Checking the result'
    Add-Section 'Steps executed' @('Step', 'Result') $rows
    $after = @(Get-Inventory | Where-Object { ($letter -and $_.letter -eq $letter) -or (-not $letter -and $_.disk -eq $dn) })
    if ($after.Count) { Add-Section 'State after the repair' @('Item', 'Findings', 'Status') @($after | ForEach-Object { ,@($_.title, ($_.issues -join ', '), [string]$_.status) }) }
    if ($script:cancelled) { Add-Verdict 'Repair' 'warn' 'Cancelled. Files that were not touched are unchanged.' }
    elseif ($after.Count -and $after[0].status -eq 'ok') { Add-Verdict 'Repair' 'ok' 'The drive looks healthy now. No file was deleted and nothing was formatted.' }
    elseif ($after.Count -and $after[0].issues -contains 'raw') { Add-Verdict 'Repair' 'bad' 'The volume is still RAW. Do not format it. Use TestDisk or DiskGenius (buttons on the previous screen) to restore the partition or boot sector.' }
    else { Add-Verdict 'Repair' 'warn' 'Some findings remain. Run the surface read test and copy your files before going further.' }
    if ($isSys) { Add-Verdict 'Restart' 'info' 'The system drive can only be repaired fully at the next restart.' }
}
else { throw 'Unknown action.' }
'@

$toolBodies = @{ eraser = $tb_eraser; diskfix = $tb_diskfix; drivers = $tb_drivers; device = $tb_device; upgrade = $tb_upgrade; cleaner = $tb_cleaner; forensic = $tb_forensic; organizer = $tb_organizer; netreset = $tb_netreset; license = $tb_license; security = $tb_security; handover = $tb_handover; offline = $tb_offline; diagnose = $tb_diagnose }

function Start-ToolJob($b) {
    $tool = [string]$b.tool
    if (-not $toolBodies.ContainsKey($tool)) { return @{ ok = $false; message = 'Unknown tool.' } }
    foreach ($j in $script:tjobs.Values) { if ($j.tool -eq $tool -and -not $j.proc.HasExited) { return @{ ok = $false; message = 'This tool is already running.' } } }
    $id = $tool + '-' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
    $jd = Join-Path $outDir 'jobs'; New-Item -ItemType Directory -Path $jd -Force | Out-Null
    $statusF = Join-Path $jd "$id.json"; $resultF = Join-Path $jd "$id.result.json"; $cancelF = Join-Path $jd "$id.cancel"; $optsF = Join-Path $jd "$id.opts.json"
    $jobF = Join-Path $jd "$id.ps1"; $errF = Join-Path $jd "$id.err"
    $optsJson = '{}'; if ($null -ne $b.opts) { $optsJson = ConvertTo-Json -InputObject $b.opts -Depth 6 -Compress }
    [IO.File]::WriteAllText($optsF, $optsJson, (New-Object Text.UTF8Encoding($false)))
    $body = $toolBodies[$tool]
    if ($tool -eq 'cleaner') { $body = $body.Replace('#CLEAN_CS#', ("`$cs = @'`r`n" + $cleanCs + "`r`n'@`r`ntry { Add-Type -TypeDefinition `$cs -Language CSharp -ErrorAction Stop } catch {}`r`n`$script:nativeOk = `$false; try { `$script:nativeOk = ([System.Management.Automation.PSTypeName]'SF.Clean').Type -ne `$null } catch {}")) }
    if ($tool -eq 'eraser') { $body = $body.Replace('#ERASER_CS#', ("`$cs = @'`r`n" + $eraserCs + "`r`n'@`r`ntry { Add-Type -TypeDefinition `$cs -Language CSharp -ErrorAction Stop } catch { throw ('Native engine error: ' + `$_.Exception.Message) }")) }
    if ($tool -eq 'diskfix') { $body = $body.Replace('#DISK_CS#', ("`$cs = @'`r`n" + $diskCs + "`r`n'@`r`ntry { Add-Type -TypeDefinition `$cs -Language CSharp -ErrorAction Stop } catch { throw ('Native engine error: ' + `$_.Exception.Message) }")) }
    $q = { param($v) ([string]$v).Replace("'", "''") }
    $text = $toolHead.Replace('__STATUS__', (& $q $statusF)).Replace('__RESULT__', (& $q $resultF)).Replace('__CANCEL__', (& $q $cancelF)).Replace('__OPTS__', (& $q $optsF)).Replace('__DATA__', (& $q $outDir)).Replace('__TOOL__', $tool).Replace('#BODY#', $body)
    [IO.File]::WriteAllText($jobF, $text, (New-Object Text.UTF8Encoding($true)))
    $p = Start-Process powershell.exe -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', ('"{0}"' -f $jobF)) -WindowStyle Hidden -PassThru -RedirectStandardError $errF
    $script:tjobs[$id] = @{ tool = $tool; status = $statusF; result = $resultF; cancel = $cancelF; proc = $p; err = $errF }
    return @{ ok = $true; id = $id }
}
function Get-ToolStatus([string]$id) {
    if (-not $id -or -not $script:tjobs.ContainsKey($id)) { return '{"state":"error","message":"Unknown job."}' }
    $j = $script:tjobs[$id]; $txt = $null
    try { $fs = [IO.File]::Open($j.status, 'Open', 'Read', [IO.FileShare]'ReadWrite,Delete'); $sr = New-Object IO.StreamReader($fs); $txt = $sr.ReadToEnd(); $sr.Close() } catch {}
    $state = $null; if ($txt -and $txt -match '"state":"([a-z]+)"') { $state = $matches[1] }
    if ($j.proc.HasExited -and @('done', 'error', 'cancelled') -notcontains $state) {
        $m = 'The tool process stopped unexpectedly.'
        try { $e = Get-Content -LiteralPath $j.err -Raw -ErrorAction Stop; if ($e) { $m += ' ' + $e.Substring(0, [math]::Min(600, $e.Length)) } } catch {}
        return (ConvertTo-Json -Compress -InputObject @{ state = 'error'; percent = 0; phase = 'Failed'; detail = ''; elapsed = 0; message = $m })
    }
    if (-not $txt) { return '{"state":"running","percent":0,"phase":"Starting","detail":"","elapsed":0,"message":""}' }
    return $txt
}
function Get-ToolResult([string]$id) {
    if (-not $id -or -not $script:tjobs.ContainsKey($id)) { return '{}' }
    try { return [IO.File]::ReadAllText($script:tjobs[$id].result, [Text.Encoding]::UTF8) } catch { return '{}' }
}
function Set-ToolControl($b) {
    $id = [string]$b.id
    if (-not $script:tjobs.ContainsKey($id)) { return @{ ok = $false; message = 'Unknown job.' } }
    if ([string]$b.action -eq 'cancel') { New-Item -ItemType File -Path $script:tjobs[$id].cancel -Force | Out-Null }
    return @{ ok = $true }
}
function Get-ToolInfo {
    $f = @{ downloads = (Join-Path $env:USERPROFILE 'Downloads'); desktop = [Environment]::GetFolderPath('Desktop'); documents = [Environment]::GetFolderPath('MyDocuments'); pictures = [Environment]::GetFolderPath('MyPictures'); videos = [Environment]::GetFolderPath('MyVideos'); music = [Environment]::GetFolderPath('MyMusic') }
    $logs = @(); $od = Join-Path $outDir 'organizer'
    if (Test-Path -LiteralPath $od) { foreach ($m in @(Get-ChildItem -LiteralPath $od -Filter 'move-*.meta.json' | Sort-Object LastWriteTime -Descending | Select-Object -First 10)) { try { $logs += (Get-Content -LiteralPath $m.FullName -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {} } }
    return @{ ok = $true; folders = $f; logs = $logs }
}

# =========================================================
# INSTALLER GENERATOR
# =========================================================
function Generate-Installer {
    param([string[]]$PackageIds)
    $PackageIds = @($PackageIds | Where-Object { $_ -match '^[A-Za-z0-9.+_\-]+$' } | Select-Object -Unique)
    if ($PackageIds.Count -eq 0) { return @{ ok = $false; message = 'No valid packages selected.' } }
    $timestamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $filename = "InstallApps-$timestamp.bat"
    $filepath = Join-Path $outDir $filename
    $total = $PackageIds.Count

    $L = New-Object System.Collections.Generic.List[string]
    $L.Add('@echo off'); $L.Add('setlocal enabledelayedexpansion'); $L.Add('title JupiterOX Bulk Installer'); $L.Add('chcp 65001 >nul 2>&1')
    $L.Add('net session >nul 2>&1')
    $L.Add('if %errorLevel% NEQ 0 (')
    $L.Add('    powershell -Command "Start-Process ''%~f0'' -Verb RunAs"')
    $L.Add('    exit /b')
    $L.Add(')')
    $L.Add('set "LOG=%~dp0install-log.txt"')
    $L.Add('echo ================================================================')
    $L.Add("echo   JUPITEROX BULK INSTALLER  -  Packages: $total")
    $L.Add('echo ================================================================')
    $L.Add('where winget >nul 2>&1')
    $L.Add('if %errorLevel% NEQ 0 (')
    $L.Add('    echo [FATAL] winget not found. Install App Installer from the Microsoft Store.')
    $L.Add('    pause & exit /b 1')
    $L.Add(')')
    $L.Add('set SUCCESS=0')
    $L.Add('set SKIPPED=0')
    $L.Add('set FAILED=0')
    $L.Add('echo Run %date% %time% >>"%LOG%"')
    $i = 1
    foreach ($id in $PackageIds) {
        $L.Add("echo [$i/$total] Installing $id")
        $L.Add("winget install --id `"$id`" -e --silent --accept-package-agreements --accept-source-agreements --disable-interactivity")
        $L.Add('set RC=!errorLevel!')
        $L.Add("if !RC! EQU 0 (set /a SUCCESS+=1 & echo [OK] $id >>`"%LOG%`") else if !RC! EQU -1978335189 (set /a SKIPPED+=1 & echo [SKIP up-to-date] $id >>`"%LOG%`") else if !RC! EQU -1978335135 (set /a SKIPPED+=1 & echo [SKIP installed] $id >>`"%LOG%`") else (set /a FAILED+=1 & echo [FAIL !RC!] $id >>`"%LOG%`")")
        $i++
    }
    $L.Add('echo ================================================================')
    $L.Add('echo   Success: !SUCCESS!  ^|  Already installed: !SKIPPED!  ^|  Failed: !FAILED!')
    $L.Add('echo   Log: %LOG%')
    $L.Add('echo ================================================================')
    $L.Add('pause')
    ($L -join "`r`n") | Out-File -FilePath $filepath -Encoding ascii -Force
    return @{ ok = $true; path = $filepath; filename = $filename; folder = $outDir; count = $total }
}

# =========================================================
# SERVER
# =========================================================
function Send-Json {
    param($ctx, $data, [int]$status = 200)
    if ($null -eq $data) { $data = @{ ok = $false; message = 'Empty' } }
    $json = ConvertTo-Json -InputObject $data -Depth 10 -Compress
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    $ctx.Response.StatusCode = $status
    $ctx.Response.ContentType = 'application/json; charset=utf-8'
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.Headers.Add('Cache-Control', 'no-store')
    try { $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length) } catch { }
    try { $ctx.Response.OutputStream.Close() } catch { }
}
function Send-JsonText {
    param($ctx, [string]$json)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($json)
    $ctx.Response.StatusCode = 200
    $ctx.Response.ContentType = 'application/json; charset=utf-8'
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.Headers.Add('Cache-Control', 'no-store')
    try { $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length) } catch { }
    try { $ctx.Response.OutputStream.Close() } catch { }
}
function Send-Html {
    param($ctx, [string]$html)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($html)
    $ctx.Response.StatusCode = 200
    $ctx.Response.ContentType = 'text/html; charset=utf-8'
    $ctx.Response.ContentLength64 = $bytes.Length
    $ctx.Response.Headers.Add('Cache-Control', 'no-store')
    try { $ctx.Response.OutputStream.Write($bytes, 0, $bytes.Length) } catch { }
    try { $ctx.Response.OutputStream.Close() } catch { }
}
function Read-Body($ctx) {
    $reader = New-Object System.IO.StreamReader($ctx.Request.InputStream, [System.Text.Encoding]::UTF8)
    $raw = $reader.ReadToEnd(); $reader.Close()
    try { return ($raw | ConvertFrom-Json) } catch { return $null }
}

# ---------- speed test: fast.com (Netflix) server list ----------
$script:speedCache = $null; $script:speedCacheAt = [datetime]::MinValue
function Get-SpeedTargets {
    if ($script:speedCache -and ((Get-Date) - $script:speedCacheAt).TotalMinutes -lt 10) { return $script:speedCache }
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]3072 } catch { }
    $tokens = @()
    try {
        $pg = (Invoke-WebRequest -Uri 'https://fast.com/' -UseBasicParsing -TimeoutSec 8).Content
        $m = [regex]::Match([string]$pg, 'src="(/app-[^"]+\.js)"')
        if ($m.Success) {
            $js = (Invoke-WebRequest -Uri ('https://fast.com' + $m.Groups[1].Value) -UseBasicParsing -TimeoutSec 8).Content
            $tk = [regex]::Match([string]$js, 'token:"([A-Za-z0-9]+)"')
            if ($tk.Success) { $tokens += $tk.Groups[1].Value }
        }
    } catch { }
    $tokens += 'YXNkZmFzZGxmbnNkYWZoYXNkZmhrYWxm'
    foreach ($tok in $tokens) {
        try {
            $r = Invoke-RestMethod -Uri ('https://api.fast.com/netflix/speedtest/v2?https=true&token=' + $tok + '&urlCount=5') -TimeoutSec 8
            if ($r -and $r.targets) {
                $list = @()
                foreach ($x in @($r.targets)) { if ($x.url) { $list += @{ url = [string]$x.url; city = [string]$x.location.city; country = [string]$x.location.country } } }
                if ($list.Count) {
                    $cl = @{ ip = [string]$r.client.ip; isp = [string]$r.client.isp; city = [string]$r.client.location.city; country = [string]$r.client.location.country }
                    $script:speedCache = @{ ok = $true; client = $cl; targets = $list }; $script:speedCacheAt = Get-Date
                    return $script:speedCache
                }
            }
        } catch { }
    }
    return @{ ok = $false; message = 'Speed test servers are unreachable.' }
}

# ---- Agent mode: write this PC status to the shared folder and exit (no UI, no server)
if ($env:JX_AGENT -eq '1') {
    function Safe-Cim([string]$Class, [string]$Ns = 'root\cimv2') { try { return @(Get-CimInstance -Namespace $Ns -ClassName $Class -ErrorAction Stop) } catch { return @() } }
    $code = 0
    try {
        $share = ([string]$env:JX_SHARE).Trim(); if (-not (Test-JxSharePath $share)) { throw "Invalid share path: $share" }
        Invoke-Expression $jxSecFn
        Get-SecChecks; $score = Get-SecScore
        $os = Safe-Cim 'Win32_OperatingSystem' | Select-Object -First 1; $cs = Safe-Cim 'Win32_ComputerSystem' | Select-Object -First 1; $bi = Safe-Cim 'Win32_BIOS' | Select-Object -First 1
        $dk = Safe-Cim 'Win32_LogicalDisk' | Where-Object { $_.DeviceID -eq $env:SystemDrive } | Select-Object -First 1
        $pct = $null; $gb = $null; if ($dk -and $dk.Size) { $pct = [int](100.0 * $dk.FreeSpace / $dk.Size); $gb = [math]::Round($dk.FreeSpace / 1GB, 1) }
        $ip = ''; foreach ($n in @(Safe-Cim 'Win32_NetworkAdapterConfiguration' | Where-Object { $_.IPEnabled })) { $ip = [string]($n.IPAddress | Select-Object -First 1); if ($ip) { break } }
        $o = @{ v = 1; computer = $env:COMPUTERNAME; user = [string]$cs.UserName; os = [string]$os.Caption; build = [string]$os.BuildNumber; model = ((([string]$cs.Manufacturer) + ' ' + ([string]$cs.Model)).Trim()); serial = [string]$bi.SerialNumber
                ramGB = [math]::Round([double]$cs.TotalPhysicalMemory / 1GB, 1); diskFreePct = $pct; diskFreeGB = $gb; ip = $ip; lastBoot = $(if ($os.LastBootUpTime) { ([datetime]$os.LastBootUpTime).ToString('yyyy-MM-dd HH:mm:ss') } else { '' })
                score = $score; fails = @($script:secList | Where-Object { $_.state -eq 'fail' } | ForEach-Object { [string]$_.name }); version = $JX_VERSION; time = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss') }
        $final = Join-Path $share ($env:COMPUTERNAME + '.json'); $tmp = $final + '.tmp'
        [IO.File]::WriteAllText($tmp, (ConvertTo-Json -InputObject $o -Depth 4 -Compress), (New-Object Text.UTF8Encoding($false)))
        Move-Item -LiteralPath $tmp -Destination $final -Force -ErrorAction Stop
        Write-JxLog 'INFO' "Agent report written to $final (score $score)."
    } catch { Write-JxLog 'ERROR' ('Agent failed: ' + $_.Exception.Message); $code = 1 }
    exit $code
}

$port = 7790; $listener = $null; $started = $false
for ($p = 7790; $p -le 7810; $p++) {
    try {
        $listener = New-Object System.Net.HttpListener
        $listener.Prefixes.Add("http://localhost:$p/")
        $listener.Start(); $port = $p; $started = $true; break
    } catch { if ($listener) { try { $listener.Close() } catch { } }; $listener = $null }
}
if (-not $started) { Write-Host "  [FATAL] Could not start HTTP server." -ForegroundColor Red; pause; exit 1 }

$htmlContent = $htmlContent.Replace("PORT = ''", "PORT = '$port'")

Write-Host ""
Write-Host "  ==================================================================" -ForegroundColor Cyan
Write-Host "    [OK] JupiterOX ONLINE  ->  http://localhost:$port/" -ForegroundColor Green
Write-Host "    Output folder: $outDir" -ForegroundColor White
Write-Host "  ==================================================================" -ForegroundColor Cyan
if ($env:SF_PORTFILE) { try { Set-Content -LiteralPath $env:SF_PORTFILE -Value $port -Encoding ASCII } catch {} }
Open-Browser "http://localhost:$port/"

$lastActivity = Get-Date; $shutdown = $false; $async = $null; $lockRounds = 0; Write-JxLog 'INFO' "JupiterOX $JX_VERSION started on port $port."

while (-not $shutdown) {
    try { if (-not $async) { $async = $listener.BeginGetContext($null, $null) } } catch { break }
    if ($async.AsyncWaitHandle.WaitOne(500)) {
        $ctx = $null
        try { $ctx = $listener.EndGetContext($async) } catch { $ctx = $null }
        $async = $null
        if (-not $ctx) { continue }
        $lastActivity = Get-Date
        try {
            $path = $ctx.Request.Url.AbsolutePath; $method = $ctx.Request.HttpMethod
            $hostH = ([string]$ctx.Request.Headers['Host']).ToLower(); $orgH = ([string]$ctx.Request.Headers['Origin']).ToLower()
            if (@("localhost:$port", "127.0.0.1:$port") -notcontains $hostH -or ($orgH -and @("http://localhost:$port", "http://127.0.0.1:$port") -notcontains $orgH)) {
                Write-JxLog 'WARN' "Blocked request: host=$hostH origin=$orgH path=$path"; Send-Json $ctx @{ ok = $false; message = 'Forbidden' } 403; continue
            }
            if ($authed -and ((Get-Date) - $lastAuthAct).TotalMinutes -gt $sessionMin) { $authed = $false; Write-JxLog 'INFO' 'Session expired (idle).' }
            if ($authed -and $path -like '/api/*') { $lastAuthAct = Get-Date }

            if ($path -eq '/' -or $path -eq '/index.html') { if ($authed) { Send-Html $ctx $htmlContent } else { Send-Html $ctx $loginHtml }; continue }

            if ($path -eq '/api/login' -and $method -eq 'POST') {
                $lb = Read-Body $ctx
                if ((Get-Date) -lt $lockUntil) { Send-Json $ctx @{ ok = $false; wait = [int]($lockUntil - (Get-Date)).TotalSeconds + 1 }; continue }
                if (Test-JxPassword ([string]$lb.password)) { $authed = $true; $failCount = 0; $lockRounds = 0; $lastAuthAct = Get-Date; Write-JxLog 'INFO' 'Login OK.'; Send-Json $ctx @{ ok = $true } }
                else {
                    $failCount++; Write-JxLog 'WARN' "Login failed ($failCount)."
                    if ($failCount -ge 5) { $lockRounds++; $lockSec = [math]::Min(900, 30 * [math]::Pow(2, $lockRounds - 1)); $lockUntil = (Get-Date).AddSeconds($lockSec); $failCount = 0; Write-JxLog 'WARN' "Login locked for $lockSec s." }
                    Start-Sleep -Milliseconds 700
                    Send-Json $ctx @{ ok = $false }
                }
                continue
            }

            if ($path -like '/api/*') {
                if (-not $authed -or $method -ne 'POST' -or $ctx.Request.Headers['X-Token'] -ne $token) { Send-Json $ctx @{ ok = $false; message = 'Forbidden' } 403; continue }
                $body = Read-Body $ctx

                switch ($path) {
                    '/api/generate' {
                        if (-not $body -or -not $body.packages) { Send-Json $ctx @{ ok = $false; message = 'Invalid request.' } 400; break }
                        Send-Json $ctx (Generate-Installer -PackageIds @($body.packages)); break }
                    '/api/run' {
                        $full = $null; try { $full = [IO.Path]::GetFullPath([string]$body.path) } catch { }
                        if ($full -and $full.StartsWith($outDir, [StringComparison]::OrdinalIgnoreCase) -and $full -like '*.bat' -and (Test-Path -LiteralPath $full)) {
                            Start-Process -FilePath $full -WindowStyle Normal; Send-Json $ctx @{ ok = $true } }
                        else { Send-Json $ctx @{ ok = $false; message = 'Path not allowed.' } 400 }
                        break }
                    '/api/open-folder' { $of = $outDir; if ($body.path) { $cand = [string]$body.path; if (Test-Path -LiteralPath $cand -PathType Container) { $of = $cand } }; Start-Process explorer.exe -ArgumentList ('"{0}"' -f $of); Send-Json $ctx @{ ok = $true }; break }
                    '/api/open-url' {
                        if ($body.url -match '^https?://[A-Za-z0-9.\-:/_?=&%#]+$') { Open-Browser ([string]$body.url); Send-Json $ctx @{ ok = $true } }
                        else { Send-Json $ctx @{ ok = $false; message = 'Invalid URL.' } 400 }
                        break }
                    '/api/sysinfo' { Send-Json $ctx (Get-SysInfo); break }
                    '/api/driver-action' {
                        $a = [string]$body.action
                        switch ($a) {
                            'wu'      { Start-ToolWindow $script_wu 'DriversWU' }
                            'backup'  { $dest = Join-Path $outDir ('Drivers-Backup-' + (Get-Date -Format 'yyyyMMdd-HHmm')); Start-ToolWindow ($script_backup.Replace('__DEST__', $dest)) 'DriversBackup' }
                            'restore' { Start-ToolWindow $script_restore 'DriversRestore' }
                            'devmgmt' { Start-Process devmgmt.msc }
                            'diskmgmt' { Start-Process diskmgmt.msc }
                            'winget'  {
                                if ([string]$body.id -match '^[A-Za-z0-9.+_\-]+$') { Start-ToolWindow ($script_winget.Replace('__ID__', [string]$body.id)) 'VendorTool' }
                                else { Send-Json $ctx @{ ok = $false; message = 'Invalid id.' } 400; break } }
                            default   { Send-Json $ctx @{ ok = $false; message = 'Unknown action.' } 400; break }
                        }
                        if ($a -in @('wu','backup','restore','devmgmt','diskmgmt','winget')) { Send-Json $ctx @{ ok = $true } }
                        break }
                    '/api/printers/installed' { Send-Json $ctx @{ ok = $true; installed = (Get-InstalledPrinters); drivers = (Get-PrinterDriverNames) }; break }
                    '/api/printers/scan'      { Send-Json $ctx (Scan-Printers); break }
                    '/api/printers/add'       { Send-Json $ctx (Add-NetPrinter -Ip ([string]$body.ip) -Name ([string]$body.name) -Driver ([string]$body.driver) -Ports $body.ports); break }
                    '/api/backup/info'        { Send-Json $ctx (Get-BackupInfo); break }
                    '/api/browse'             { Send-Json $ctx @{ ok = $true; path = (Show-Browse ([string]$body.kind)) }; break }
                    '/api/backup/start'       { Send-Json $ctx (Start-DataBackup $body); break }
                    '/api/backup/status'      { Send-JsonText $ctx (Get-BackupStatus ([string]$body.id)); break }
                    '/api/backup/control'     { Send-Json $ctx (Set-BackupControl $body); break }
                    '/api/speed/targets'      { Send-Json $ctx (Get-SpeedTargets); break }
                    '/api/settings/get'       { Send-Json $ctx (Get-JxSettings); break }
                    '/api/settings/set'       { Send-Json $ctx (Set-JxSettings $body); break }
                    '/api/auth/change'        { Send-Json $ctx (Invoke-JxPwChange $body); break }
                    '/api/update/check'       { Send-Json $ctx (Invoke-JxUpdate $false); break }
                    '/api/update/download'    { Send-Json $ctx (Invoke-JxUpdate $true); break }
                    '/api/log/tail'           { Send-Json $ctx @{ ok = $true; text = (Get-JxLogTail) }; break }
                    '/api/profiles/list'      { Send-Json $ctx (Invoke-JxProfile 'list' $body); break }
                    '/api/profiles/save'      { Send-Json $ctx (Invoke-JxProfile 'save' $body); break }
                    '/api/profiles/delete'    { Send-Json $ctx (Invoke-JxProfile 'delete' $body); break }
                    '/api/fleet/list'         { Send-Json $ctx (Get-JxFleet $body); break }
                    '/api/agent/status'       { Send-Json $ctx (Get-JxAgent); break }
                    '/api/agent/install'      { Send-Json $ctx (Install-JxAgent $body); break }
                    '/api/agent/remove'       { Send-Json $ctx (Remove-JxAgent); break }
                    '/api/agent/run'          { Send-Json $ctx (Start-JxAgent); break }
                    '/api/tool/run'           { Send-Json $ctx (Start-ToolJob $body); break }
                    '/api/tool/status'        { Send-JsonText $ctx (Get-ToolStatus ([string]$body.id)); break }
                    '/api/tool/result'        { Send-JsonText $ctx (Get-ToolResult ([string]$body.id)); break }
                    '/api/tool/control'       { Send-Json $ctx (Set-ToolControl $body); break }
                    '/api/tool/info'          { Send-Json $ctx (Get-ToolInfo); break }
                    default { Send-Json $ctx @{ ok = $false; message = 'Not found' } 404 }
                }
                continue
            }
            Send-Json $ctx @{ ok = $false; message = 'Not found' } 404
        } catch {
            Write-JxLog 'ERROR' ("Request failed: $($ctx.Request.Url.AbsolutePath) - " + $_.Exception.Message)
            try { Send-Json $ctx @{ ok = $false; message = $_.Exception.Message } 500 } catch { }
        }
    } else {
        if (((Get-Date) - $lastActivity).TotalMinutes -gt 60) { $shutdown = $true }
    }
}
try { $listener.Stop(); $listener.Close() } catch { }
