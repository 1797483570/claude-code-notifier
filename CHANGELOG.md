# Changelog

All notable changes to this project will be documented in this file.

## [1.0.0] - 2024-12-XX

### Added
- Initial release
- Windows Toast notification support for Claude Code CLI
- Smart notification deduplication (3-second window)
- Intelligent notification classification based on message content
- Click-to-focus terminal/IDE window support
- Support for multiple IDEs: VS Code, IntelliJ IDEA, PyCharm, WebStorm, Rider, Cursor, Trae
- Support for Windows Terminal, PowerShell, CMD
- Dual hook system (Stop + Notification) with auto-deduplication
- Custom protocol handler (`claude-focus://`) for notification clicks
- UTF-8 BOM encoding support for Chinese and emoji characters
- VBScript wrapper for flash-free window activation

### Features
- ✅ Task completion notifications (light sound)
- ⚠️ Permission/choice required notifications (alert sound)
- 🔔 General notifications (light sound)
- Automatic window focus on notification click
- Process tree traversal to find terminal/IDE windows
- WMI-based parent process detection
- AttachThreadInput + SetWindowPos for reliable window focusing
