$ErrorActionPreference = 'Continue'
$exePath = "C:\Users\zhang\Documents\仿真协同平台软件\仿真协同平台.exe"
$targetTitle = "跨学科仿真协同平台 (ISCP)"
Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    public static extern bool SetWindowTextW(IntPtr hWnd, string lpString);
}
"@
$proc = Start-Process -FilePath $exePath -PassThru
$deadline = (Get-Date).AddSeconds(15)
while ((Get-Date) -lt $deadline) {
    $proc.Refresh()
    if ($proc.MainWindowHandle -ne 0) {
        [Win32]::SetWindowTextW($proc.MainWindowHandle, $targetTitle) | Out-Null
    }
    Start-Sleep -Milliseconds 400
}