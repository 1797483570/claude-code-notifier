# Claude Code Notifier

> Windows 系统通知工具，让 Claude Code CLI 在完成任务或需要介入时自动弹出通知并播放提示音，点击通知可直接跳回终端窗口。

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Platform](https://img.shields.io/badge/platform-Windows%2010%2F11-blue.svg)](https://www.microsoft.com/windows)
[![PowerShell](https://img.shields.io/badge/PowerShell-5.1%2B-blue.svg)](https://docs.microsoft.com/powershell/)

## 快速导航

- [效果预览](#效果预览)
- [环境要求](#环境要求与注意事项)
- [快速开始](#方案一直接使用现成脚本)
- [AI 一键配置](#方案二通过-ai-自动实现)
- [常见问题](#常见问题)
- [添加自定义 IDE](#添加其他-ide-支持)

---

## 效果预览

| 场景 | 通知标题 | 提示音 | 触发条件 |
|------|----------|--------|----------|
| Claude 完成任务，等待下一步指令 | ✅ 任务完成 | 轻柔提示音（Asterisk） | Stop hook |
| Claude 需要权限确认或要求做选择 | ⚠️ 需要您的介入 | 警示音（Exclamation） | Notification hook + 关键词检测 |
| Claude 其他通知（如后台任务完成） | 🔔 Claude 通知 | 轻柔提示音（Asterisk） | Notification hook |

### 截图演示

#### 任务完成提示
<img src="imges/任务完成提示.png" width="1200" alt="任务完成提示">

#### 需要介入提示
<img src="imges/需要介入提示.png" width="1200" alt="需要介入提示">

**智能去重**：3 秒内只发送一次通知，避免 Stop 和 Notification 同时触发时重复通知。

点击通知 → 自动聚焦到运行 Claude 的终端窗口。

---

## 环境要求与注意事项

### 支持的系统
- **Windows 10 / Windows 11**（Toast 通知需要 Windows 10 1903 及以上）
- macOS / Linux **不适用**本方案（Toast 通知是 Windows 专属）

### 支持的终端
- Windows Terminal ✅（推荐）
- PowerShell 窗口 ✅
- CMD 窗口 ✅
- **VS Code 内置终端 ✅**（已优化，点击通知会唤起 VS Code 窗口）
- **IntelliJ IDEA / PyCharm / WebStorm / Rider 等 JetBrains IDE 内置终端 ✅**（已优化）
- **Cursor 内置终端 ✅**（AI 编辑器）
- **Trae 内置终端 ✅**（AI 编辑器）

### Claude Code 版本
- 需要支持 Hook 功能的版本（2024 年后的版本均支持）
- Hook 配置文件路径：`%USERPROFILE%\.claude\settings.json`

### PowerShell 版本
- 使用系统自带的 **Windows PowerShell 5.x**（路径：`C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe`）
- **重要**：脚本文件必须保存为 **UTF-8 with BOM** 编码，否则中文和 emoji 会乱码。本教程的脚本已处理好编码，直接使用即可。

### 其他依赖
- 无需安装额外软件
- 无需管理员权限

---

## 方案一：直接使用现成脚本

### 第一步：放置脚本文件

将本目录中的 4 个脚本文件复制到你的 Claude 配置目录：

**目标路径：`C:\Users\你的用户名\.claude\`**

需要复制的文件：
```
notify.ps1          ← 核心通知脚本
focus-window.ps1    ← 点击通知后聚焦终端窗口
focus-window.vbs    ← 无闪窗启动 PowerShell 的包装器
setup-notify.ps1    ← 一次性注册协议（只需运行一次）
```

> 如果你的用户名不是 Admin，需要修改 `setup-notify.ps1` 第 3 行的路径，把 `Admin` 改成你的用户名。

### 第二步：注册点击协议（只需一次）

打开 PowerShell，运行：

```powershell
& "C:\Users\你的用户名\.claude\setup-notify.ps1"
```

看到 `claude-focus:// 协议注册成功` 即完成。

这一步会在注册表写入一个自定义协议 `claude-focus://`，点击通知时系统会通过这个协议调用聚焦脚本。

### 第三步：修改 Claude Code 配置文件

打开 `C:\Users\你的用户名\.claude\settings.json`，在 JSON 根对象中添加 `hooks` 字段：

```json
{
  "hooks": {
    "Stop": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "\"/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe\" -ExecutionPolicy Bypass -WindowStyle Hidden -File \"C:\\Users\\你的用户名\\.claude\\notify.ps1\" -Type stop"
          }
        ]
      }
    ],
    "Notification": [
      {
        "hooks": [
          {
            "type": "command",
            "command": "\"/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe\" -ExecutionPolicy Bypass -WindowStyle Hidden -File \"C:\\Users\\你的用户名\\.claude\\notify.ps1\" -Type notification"
          }
        ]
      }
    ]
  }
}
```

> **注意**：
> - `settings.json` 里已有其他配置时，把 `hooks` 字段加进去即可，不要覆盖整个文件
> - 把所有 `你的用户名` 替换成实际用户名（如 `Admin`）
> - **同时配置 Stop 和 Notification 两个 hook**，脚本内置去重机制，不会重复通知

#### Hook 事件说明

- **Stop hook**：每次 Claude 停下来等待输入时触发（任务完成、遇到错误等）
- **Notification hook**：Claude 主动发送通知时触发（权限请求、重要提示等）
- **去重机制**：3 秒内只发送一次通知，避免两个 hook 同时触发时重复
- **智能分类**：Notification hook 会检测 message 内容，如果包含权限/选择相关关键词（permission、approve、confirm、choose、select 等），使用警示音和"⚠️ 需要您的介入"标题

### 第四步：重启 Claude Code

关闭并重新打开 Claude Code，配置即生效。

### 验证

让 Claude 执行一个耗时操作（比如 `sleep 5`），然后切换到其他窗口。5 秒后应该听到提示音并看到 Toast 通知弹出。点击通知，终端窗口应该跳到前台。

---

## 方案二：通过 AI（Vibe Coding）自动实现

如果你想让 AI 帮你从零配置，直接把下面这段提示词发给 Claude Code（或其他 AI 编程助手）即可。提示词已经包含了所有技术细节和常见坑，确保 AI 能一次性完成配置。

---

### 提示词（直接复制使用）

````
请帮我配置 Claude Code CLI 的 Hook 功能，实现以下效果：
- Claude 完成任务停下来等待我输入时，弹出 Windows 系统 Toast 通知（标题"✅ 任务完成"）并播放轻柔提示音
- Claude 需要我介入时，弹出 Toast 通知（标题"⚠️ 需要您的介入"）并播放警示音
- 点击通知后，自动聚焦到运行 Claude 的终端窗口（不能有新控制台窗口闪烁）

**我的环境：**
- 系统：Windows 10/11
- 用户名：[替换成你的用户名，如 Admin]
- Claude Code 配置目录：C:\Users\[用户名]\.claude\
- 使用的终端：[替换成你的终端，如 Windows Terminal]

**技术要求（请严格遵守，避免踩坑）：**

1. **Hook 配置**：在 `C:\Users\[用户名]\.claude\settings.json` 的 `hooks` 字段中配置：
   - **同时配置 Stop 和 Notification 两个事件**：
     - Stop 事件：Claude 停下来等待输入时触发（任务完成、遇到错误等），调用通知脚本并传入 `-Type stop`
     - Notification 事件：Claude 主动发送通知时触发（权限请求、重要提示等），调用通知脚本并传入 `-Type notification`
   - **脚本内置去重机制**：3 秒内只发送一次通知，避免两个 hook 同时触发时重复
   - Hook 命令必须使用 PowerShell 完整路径：`/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe`（因为 Claude Code 的 Hook 通过 Git Bash 执行，bash 的 PATH 里没有 `powershell`）

2. **通知脚本 notify.ps1**：
   - 接受 `-Type stop` 或 `-Type notification` 参数
   - **去重机制**：检查 `%TEMP%\claude-notify-last.txt`，如果 3 秒内已发送过通知，跳过本次通知
   - **智能分类**：Notification 类型时，检测 message 是否包含权限/选择关键词（permission、approve、confirm、choose、select、allow、deny、grant、authorize、accept、reject），决定使用警示音还是轻柔音
   - 从 stdin 读取 Hook 传入的 JSON 数据
   - 通过 WMI（`Get-WmiObject Win32_Process`）向上遍历进程树（最多 10 层，覆盖 IDE 复杂进程树）找到终端或 IDE 窗口句柄，优先识别 IDE 进程（**Trae、Cursor**、Code、idea64、rider64 等），存入 `$env:TEMP\claude-notify-hwnd.txt`（**不能用 `$cur.Parent`，.NET 的 Process 类没有这个属性，会一直返回 null**）
   - 使用 Windows Runtime Toast 通知（`Windows.UI.Notifications`），Toast XML 设置 `activationType="protocol"` 和 `launch="claude-focus://"`
   - 脚本保存后必须转换为 **UTF-8 with BOM** 编码（用 `[System.IO.File]::WriteAllText` 配合 `[System.Text.UTF8Encoding]::new($true)`），否则中文和 emoji 在 Windows PowerShell 5.x 上会乱码

3. **聚焦脚本 focus-window.ps1**：
   - 读取 `$env:TEMP\claude-notify-hwnd.txt` 中的窗口句柄
   - 使用 **AttachThreadInput + SetWindowPos(HWND_TOPMOST)** 强制将窗口置前（绕过 Windows 前台窗口限制，支持 IDE 内置终端）
   - 用 Win32 API（`user32.dll` 的 `ShowWindow`、`BringWindowToTop`、`SetForegroundWindow`、`SetWindowPos`）
   - 若句柄失效，回退到查找 IDE 进程（**Trae、Cursor**、Code、idea64、rider64、pycharm64、webstorm64 等）或终端进程（WindowsTerminal、pwsh、cmd）的主窗口

4. **无闪窗启动**：
   - 创建 `focus-window.vbs`，用 `WScript.Shell.Run(..., 0, False)` 启动 PowerShell（`0` 表示完全隐藏，比 `-WindowStyle Hidden` 更彻底，不会有控制台闪烁）
   - 注册表协议处理器指向 `wscript.exe "路径\focus-window.vbs"`

5. **协议注册 setup-notify.ps1**：
   - 向 `HKCU:\Software\Classes\claude-focus` 写入自定义 URI 协议
   - 注册表默认值用 `Set-ItemProperty -Name "(Default)"` 设置
   - 脚本写好后立即运行完成注册

**验证步骤：**
1. 让我执行 `sleep 3` 然后切换到其他窗口，3 秒后应弹出"✅ 任务完成"通知并有提示音
2. 点击通知后终端窗口应置前，且不能有新控制台窗口闪烁

请按顺序完成：创建脚本 → 加 BOM → 注册协议 → 修改 settings.json → 验证语法。
````

---

### 使用提示词的注意事项

1. **替换用户名**：提示词里有两处 `[用户名]` 和 `[替换成你的用户名]`，发送前改成你的实际 Windows 用户名

2. **如果 AI 遇到报错**，常见问题和解法：
   - `powershell: command not found` → Hook 命令没用完整路径，提醒 AI 用 `/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe`
   - 中文乱码 / emoji 报错 → 脚本没加 UTF-8 BOM，提醒 AI 用 `[System.IO.File]::WriteAllText` 加 BOM
   - 点击通知有控制台闪烁 → 协议处理器没用 VBScript 包装，提醒 AI 创建 `.vbs` 文件
   - 点击通知没有聚焦效果 → hwnd 文件没有正确写入，提醒 AI 检查进程树遍历是否用了 WMI

3. **如果 AI 问你选哪种方案**，直接说"按提示词里的方案做，不需要讨论替代方案"

---

## 文件说明

| 文件 | 作用 |
|------|------|
| `notify.ps1` | 核心脚本：读取 Hook 事件、找终端窗口、播放提示音、显示 Toast 通知 |
| `focus-window.ps1` | 聚焦脚本：读取存储的窗口句柄，将终端窗口置前 |
| `focus-window.vbs` | 包装器：用 WScript 无闪窗地启动 focus-window.ps1 |
| `setup-notify.ps1` | 注册脚本：向注册表写入 `claude-focus://` 自定义协议（只需运行一次） |

---

## 常见问题

### Q1: 为什么会收到两次通知？

**已解决**。最新版脚本内置去重机制，3 秒内只发送一次通知。如果你使用的是旧版脚本，请更新到最新版。

旧版问题：同时配置了 Stop 和 Notification 两个 hook，在某些场景（如需要权限确认）会同时触发，导致重复通知。

新版解决方案：脚本检查 `%TEMP%\claude-notify-last.txt`，如果 3 秒内已发送过通知，自动跳过。

### Q2: 通知内容是中文乱码或 emoji 显示不正常

脚本文件没有保存为 UTF-8 with BOM 编码。Windows PowerShell 5.x 默认用系统 ANSI 编码（中文 Windows 是 GBK）读取脚本。

**解决方案**：用 PowerShell 重新保存脚本：
```powershell
$p = "C:\Users\你的用户名\.claude\notify.ps1"
$c = [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8)
[System.IO.File]::WriteAllText($p, $c, [System.Text.UTF8Encoding]::new($true))
```

### Q3: 点击通知后有控制台窗口闪烁

协议处理器没有用 VBScript 包装器。直接调用 PowerShell 会短暂显示窗口。

**解决方案**：确保 `setup-notify.ps1` 注册的是 `wscript.exe "路径\focus-window.vbs"`，不是直接调用 `powershell.exe`。重新运行 `setup-notify.ps1`。

### Q4: 在 IDE（VS Code / IDEA）内置终端使用，点击通知没有唤起 IDE 窗口

旧版脚本的窗口聚焦逻辑不够强制，Windows 有前台窗口限制，导致 `SetForegroundWindow` 失败。

**解决方案**：使用最新版脚本（已修复）。新版使用 `AttachThreadInput` + `SetWindowPos(HWND_TOPMOST)` 组合，强制将窗口置前，绕过 Windows 限制。

如果还是不行，检查：
1. `$env:TEMP\claude-notify-hwnd.txt` 文件内容是否为有效的窗口句柄（一串数字）
2. 用任务管理器确认 IDE 进程名（如 VS Code 是 `Code.exe`，IDEA 是 `idea64.exe`），确保在 `focus-window.ps1` 的回退列表里

### Q5: Hook 报错 "powershell: command not found"

Hook 命令里用的是 `powershell` 而不是完整路径。Claude Code 的 Hook 通过 Git Bash 执行，bash 的 PATH 里没有 `powershell`。

**解决方案**：在 `settings.json` 里用完整路径：`/c/Windows/System32/WindowsPowerShell/v1.0/powershell.exe`。

### Q6: 询问权限或要求做选择时没有通知

**已解决**。最新版同时启用了 Stop 和 Notification 两个 hook，并内置去重机制。

- **Stop hook**：覆盖所有停止场景（任务完成、遇到错误等）
- **Notification hook**：Claude 主动通知时触发（权限请求、重要提示等），会检测 message 内容，如果包含权限/选择关键词，使用警示音和"⚠️ 需要您的介入"标题
- **去重机制**：3 秒内只发送一次通知，避免重复

如果还是没有通知，检查：
1. `settings.json` 是否同时配置了 Stop 和 Notification 两个 hook
2. 重启 Claude Code 让配置生效

---

## 添加其他 IDE 支持

如果你使用的 IDE 不在支持列表中，可以手动添加：

### 第一步：找到进程名

1. 打开你的 IDE
2. 按 `Ctrl+Shift+Esc` 打开任务管理器
3. 切换到"详细信息"标签页
4. 找到 IDE 的进程，记下进程名（如 `YourIDE.exe` 就记 `YourIDE`，去掉 `.exe`）

### 第二步：修改脚本

**修改 `focus-window.ps1` 第 57 行**：

在进程名列表最前面添加你的 IDE 进程名：

```powershell
$processNames = @('YourIDE', 'Trae', 'Cursor', 'Code', ...)
```

**修改 `notify.ps1` 第 36 行**：

在正则表达式里添加你的 IDE 进程名（小写）：

```powershell
$isIdeOrTerminal = $procName -match '^(youride|trae|cursor|code|...)'
```

### 第三步：重新加 BOM

```powershell
$files = @('C:\Users\你的用户名\.claude\notify.ps1', 'C:\Users\你的用户名\.claude\focus-window.ps1')
foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f, [System.Text.Encoding]::UTF8)
    [System.IO.File]::WriteAllText($f, $c, [System.Text.UTF8Encoding]::new($true))
}
```

---

## 卸载方法

1. 删除 `.claude` 目录下的 4 个脚本文件
2. 删除 `settings.json` 中的 `hooks` 字段
3. 删除注册表项：`HKEY_CURRENT_USER\Software\Classes\claude-focus`

```powershell
Remove-Item -Path "HKCU:\Software\Classes\claude-focus" -Recurse -Force
```
