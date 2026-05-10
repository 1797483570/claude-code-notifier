Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32Focus {
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);
    [DllImport("user32.dll")] public static extern bool AttachThreadInput(uint idAttach, uint idAttachTo, bool fAttach);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);
}
"@

$hwndFile = "$env:TEMP\claude-notify-hwnd.txt"
$focused = $false

if (Test-Path $hwndFile) {
    try {
        $hwnd = [IntPtr][long](Get-Content $hwndFile -Raw).Trim()
        if ([Win32Focus]::IsWindow($hwnd)) {
            # 方法一：使用 AttachThreadInput 强制置前（绕过 Windows 限制）
            try {
                $foregroundHwnd = [Win32Focus]::GetForegroundWindow()
                $foregroundPid = 0
                $targetPid = 0
                $foregroundThreadId = [Win32Focus]::GetWindowThreadProcessId($foregroundHwnd, [ref]$foregroundPid)
                $targetThreadId = [Win32Focus]::GetWindowThreadProcessId($hwnd, [ref]$targetPid)

                if ($foregroundThreadId -ne 0 -and $targetThreadId -ne 0 -and $foregroundThreadId -ne $targetThreadId) {
                    [Win32Focus]::AttachThreadInput($foregroundThreadId, $targetThreadId, $true) | Out-Null
                }

                [Win32Focus]::ShowWindow($hwnd, 9) | Out-Null  # SW_RESTORE
                [Win32Focus]::BringWindowToTop($hwnd) | Out-Null
                [Win32Focus]::SetForegroundWindow($hwnd) | Out-Null

                # HWND_TOPMOST = -1, SWP_NOMOVE | SWP_NOSIZE = 0x0003
                [Win32Focus]::SetWindowPos($hwnd, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
                Start-Sleep -Milliseconds 100
                # HWND_NOTOPMOST = -2
                [Win32Focus]::SetWindowPos($hwnd, [IntPtr](-2), 0, 0, 0, 0, 0x0003) | Out-Null

                if ($foregroundThreadId -ne 0 -and $targetThreadId -ne 0 -and $foregroundThreadId -ne $targetThreadId) {
                    [Win32Focus]::AttachThreadInput($foregroundThreadId, $targetThreadId, $false) | Out-Null
                }

                $focused = $true
            } catch {}
        }
    } catch {}
}

if (-not $focused) {
    # 回退：查找 IDE 或终端进程
    $processNames = @('Trae', 'Cursor', 'Code', 'idea64', 'idea', 'rider64', 'rider', 'pycharm64', 'pycharm', 'webstorm64', 'webstorm', 'WindowsTerminal', 'wt', 'pwsh', 'powershell', 'cmd')
    foreach ($name in $processNames) {
        $proc = Get-Process -Name $name -ErrorAction SilentlyContinue |
                Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } |
                Select-Object -First 1
        if ($proc) {
            try {
                $hwnd = $proc.MainWindowHandle
                $foregroundHwnd = [Win32Focus]::GetForegroundWindow()
                $foregroundPid = 0
                $targetPid = 0
                $foregroundThreadId = [Win32Focus]::GetWindowThreadProcessId($foregroundHwnd, [ref]$foregroundPid)
                $targetThreadId = [Win32Focus]::GetWindowThreadProcessId($hwnd, [ref]$targetPid)

                if ($foregroundThreadId -ne 0 -and $targetThreadId -ne 0 -and $foregroundThreadId -ne $targetThreadId) {
                    [Win32Focus]::AttachThreadInput($foregroundThreadId, $targetThreadId, $true) | Out-Null
                }

                [Win32Focus]::ShowWindow($hwnd, 9) | Out-Null
                [Win32Focus]::BringWindowToTop($hwnd) | Out-Null
                [Win32Focus]::SetForegroundWindow($hwnd) | Out-Null
                [Win32Focus]::SetWindowPos($hwnd, [IntPtr](-1), 0, 0, 0, 0, 0x0003) | Out-Null
                Start-Sleep -Milliseconds 100
                [Win32Focus]::SetWindowPos($hwnd, [IntPtr](-2), 0, 0, 0, 0, 0x0003) | Out-Null

                if ($foregroundThreadId -ne 0 -and $targetThreadId -ne 0 -and $foregroundThreadId -ne $targetThreadId) {
                    [Win32Focus]::AttachThreadInput($foregroundThreadId, $targetThreadId, $false) | Out-Null
                }

                break
            } catch {}
        }
    }
}
