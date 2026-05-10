param(
    [ValidateSet('stop','notification')]
    [string]$Type = 'stop'
)

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32Hwnd {
    [DllImport("user32.dll")] public static extern IntPtr GetAncestor(IntPtr hWnd, uint gaFlags);
}
"@

$stdinContent = [Console]::In.ReadToEnd().Trim()
$eventData = $null
if ($stdinContent) {
    try { $eventData = $stdinContent | ConvertFrom-Json } catch {}
}

# 去重机制：3 秒内只发送一次通知
$lastNotifyFile = "$env:TEMP\claude-notify-last.txt"
$shouldNotify = $true
if (Test-Path $lastNotifyFile) {
    try {
        $lastTimeStr = Get-Content $lastNotifyFile -Raw
        $lastTime = [DateTime]::ParseExact($lastTimeStr.Trim(), 'yyyy-MM-dd HH:mm:ss.fff', $null)
        $elapsed = ([DateTime]::Now - $lastTime).TotalSeconds
        if ($elapsed -lt 3) {
            $shouldNotify = $false
        }
    } catch {}
}

if (-not $shouldNotify) {
    exit
}

# 记录本次通知时间
[DateTime]::Now.ToString('yyyy-MM-dd HH:mm:ss.fff') | Set-Content $lastNotifyFile -Encoding ASCII

# 用 WMI 向上遍历进程树，找到有窗口句柄的祖先进程（终端或 IDE 窗口）
$hwndFile = "$env:TEMP\claude-notify-hwnd.txt"
try {
    $hwnd = [IntPtr]::Zero
    $curPid = $PID
    # 增加遍历层级到 10，以覆盖 IDE 的复杂进程树
    for ($i = 0; $i -lt 10; $i++) {
        $wmiProc = Get-WmiObject Win32_Process -Filter "ProcessId=$curPid" -ErrorAction SilentlyContinue
        if (-not $wmiProc) { break }
        $parentPid = $wmiProc.ParentProcessId
        if (-not $parentPid -or $parentPid -eq 0) { break }
        $parentProc = Get-Process -Id $parentPid -ErrorAction SilentlyContinue
        if (-not $parentProc) { break }

        # 优先选择 IDE 进程（Code, idea64 等）或终端进程
        $procName = $parentProc.ProcessName.ToLower()
        $isIdeOrTerminal = $procName -match '^(trae|cursor|code|idea64|idea|rider64|rider|pycharm64|pycharm|webstorm64|webstorm|windowsterminal|wt)$'

        if ($parentProc.MainWindowHandle -ne [IntPtr]::Zero) {
            $hwnd = $parentProc.MainWindowHandle
            # 如果找到 IDE 或终端进程，立即使用
            if ($isIdeOrTerminal) { break }
        }
        $curPid = $parentPid
    }
    if ($hwnd -ne [IntPtr]::Zero) {
        $hwnd.ToInt64() | Set-Content $hwndFile -Encoding ASCII
    }
} catch {}

if ($Type -eq 'stop') {
    $title = [char]0x2705 + ' 任务完成'
    $body  = 'Claude 已完成任务，等待您的下一步指令。'
    $sound = [System.Media.SystemSounds]::Asterisk
} else {
    # Notification 类型：根据 message 内容判断紧急程度
    $message = ''
    if ($eventData -and $eventData.message) {
        $message = $eventData.message
    }

    # 检查是否包含权限/选择相关关键词（不区分大小写）
    $isUrgent = $message -match '(?i)(permission|approve|confirm|choose|select|allow|deny|grant|authorize|accept|reject)'

    if ($isUrgent) {
        $title = [char]0x26A0 + [char]0xFE0F + ' 需要您的介入'
        $body  = if ($message) { $message } else { 'Claude 需要您的输入才能继续。' }
        $sound = [System.Media.SystemSounds]::Exclamation  # 警示音
    } else {
        # 普通通知（可能是后台任务完成等）
        $title = [char]0x1F514 + ' Claude 通知'
        $body  = if ($message) { $message } else { 'Claude 有新消息。' }
        $sound = [System.Media.SystemSounds]::Asterisk  # 轻柔音
    }
}

Add-Type -AssemblyName System.Windows.Forms
$sound.Play()

try {
    [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
    [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null

    $esc = [System.Security.SecurityElement]::Escape
    $toastXml = @"
<toast launch="claude-focus://" activationType="protocol">
  <visual>
    <binding template="ToastGeneric">
      <text>$($esc.Invoke($title))</text>
      <text>$($esc.Invoke($body))</text>
    </binding>
  </visual>
</toast>
"@
    $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
    $xml.LoadXml($toastXml)
    $toast = [Windows.UI.Notifications.ToastNotification]::new($xml)
    [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier('Claude Code').Show($toast)
} catch {
    $notify = New-Object System.Windows.Forms.NotifyIcon
    $notify.Icon = [System.Drawing.SystemIcons]::Information
    $notify.BalloonTipTitle = $title
    $notify.BalloonTipText  = $body
    $notify.Visible = $true
    $notify.ShowBalloonTip(5000)
    Start-Sleep -Milliseconds 5500
    $notify.Dispose()
}
