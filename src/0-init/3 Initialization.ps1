Write-Host 'Initializing...'

Set-StrictMode -Version Latest

Set-Variable -Option Constant ORIGINAL_WINDOW_TITLE ([String]$HOST.UI.RawUI.WindowTitle)
$HOST.UI.RawUI.WindowTitle = "qiiwexc v$VERSION"

try {
    Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing
} catch {
    throw "System not supported: Failed to load WPF assemblies: $_"
}

try {
    Set-Variable -Option Constant OPERATING_SYSTEM ([PSObject](Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, OSArchitecture))
} catch {
    throw "Failed to query operating system information: $_"
}
Set-Variable -Option Constant WindowsBuild ([String]$OPERATING_SYSTEM.Version)

# The system's bitness rather than the process's: a 32-bit PowerShell on 64-bit Windows reports 'x86'
# in PROCESSOR_ARCHITECTURE, and would pick 32-bit downloads and write to the 32-bit registry view
Set-Variable -Option Constant OS_64_BIT ([Bool][Environment]::Is64BitOperatingSystem)

if ([Int]($WindowsBuild.Split('.')[2]) -ge 22000) {
    Set-Variable -Option Constant OS_VERSION ([Int]11)
} elseif ($WindowsBuild -match '^10\.0\.') {
    Set-Variable -Option Constant OS_VERSION ([Int]10)
} else {
    throw "Unsupported Operating System: $($OPERATING_SYSTEM.Caption) (Build $WindowsBuild)"
}

[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
# TLS 1.3 is only defined on newer Windows / .NET builds; keep TLS 1.2 as the floor
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls13 } catch { $Null = $_ }

# All native calls in one type: every Add-Type with C# source starts the compiler, which costs startup time
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;

namespace Qiiwexc {
    public static class NativeMethods {
        [DllImport("kernel32.dll")]
        public static extern IntPtr GetConsoleWindow();

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        public static extern IntPtr LoadLibraryEx(string lpLibFileName, IntPtr hFile, uint dwFlags);

        [DllImport("kernel32.dll")]
        public static extern bool FreeLibrary(IntPtr hLibModule);

        [DllImport("kernel32.dll", CharSet = CharSet.Unicode)]
        public static extern int FormatMessage(uint dwFlags, IntPtr lpSource, uint dwMessageId, uint dwLanguageId, StringBuilder lpBuffer, int nSize, IntPtr Arguments);

        [DllImport("user32.dll")]
        public static extern bool ShowWindow(IntPtr hWnd, Int32 nCmdShow);

        [DllImport("shell32.dll", CharSet = CharSet.Auto)]
        public static extern int ExtractIconEx(string lpszFile, int nIconIndex, IntPtr[] phiconLarge, IntPtr[] phiconSmall, int nIcons);

        [DllImport("user32.dll")]
        public static extern bool DestroyIcon(IntPtr hIcon);
    }
}
'@

if (-not $DevMode) {
    [Void][Qiiwexc.NativeMethods]::ShowWindow([Qiiwexc.NativeMethods]::GetConsoleWindow(), 0)
}

Set-Variable -Option Constant PATH_WORKING_DIR ([String]$WorkingDirectory)
Set-Variable -Option Constant PATH_TEMP_DIR ([IO.Path]::GetTempPath())
Set-Variable -Option Constant PATH_SYSTEM_32 ("$env:SystemRoot\System32")
# Where downloads are checked and run from. A new name on every run: Initialize-AppDirectory creates it so that only
# administrators may change what is in it, and Remove-OldAppDirectory removes it on a later run. Not in the system's temp
# folder: Windows Explorer gives a user full control of that one when they click Continue to open it, and with it the
# right to rename any folder in it and put another in its place
Set-Variable -Option Constant PATH_APP_DIR ([String]"$env:ProgramData\qiiwexc_$($PID)_$([Guid]::NewGuid().ToString('N').Substring(0, 12))")
# For what the signed-in user opens, without elevation. Nothing is run from it
Set-Variable -Option Constant PATH_REPORT_DIR ([String]"$($PATH_TEMP_DIR)qiiwexc")
Set-Variable -Option Constant PATH_OFFICE_C2R_CLIENT_EXE ([String]"$env:CommonProgramFiles\Microsoft Shared\ClickToRun\OfficeC2RClient.exe")
Set-Variable -Option Constant PATH_OOSHUTUP10 ([String]"$env:ProgramData\OOShutUp10++")


Set-Variable -Option Constant IS_LAPTOP ([Bool]((Get-CimInstance -Class Win32_ComputerSystem -Property PCSystemType).PCSystemType -eq 2))
# The language Windows was installed in, from .NET itself: Get-SystemPreferredUILanguage, which reads the same, comes
# from a module that Windows ships only from 11 22H2 on
Set-Variable -Option Constant SYSTEM_LANGUAGE ([String][Globalization.CultureInfo]::InstalledUICulture.Name)
