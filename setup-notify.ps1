# 一次性运行：注册 claude-focus:// 协议处理器
$vbsScript = "C:\Users\Admin\.claude\focus-window.vbs"
$cmd = "wscript.exe `"$vbsScript`""

$base = "HKCU:\Software\Classes\claude-focus"
New-Item -Path $base -Force | Out-Null
Set-ItemProperty -Path $base -Name "(Default)" -Value "URL:Claude Focus Protocol"
New-ItemProperty -Path $base -Name "URL Protocol" -Value "" -PropertyType String -Force | Out-Null
New-Item -Path "$base\shell\open\command" -Force | Out-Null
Set-ItemProperty -Path "$base\shell\open\command" -Name "(Default)" -Value $cmd

Write-Host "claude-focus:// 协议注册成功"
