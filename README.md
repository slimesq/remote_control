# Remote Control Qt

Remote Control Qt 是一个用 C++17 和 Qt 开发的 Windows 远程控制学习项目。客户端通过 Qt Widgets
提供文件浏览和远程监控界面，使用 Qt 异步网络接口发送请求、接收响应。服务端通过 IOCP 处理 TCP 收发，
将文件操作、截图等耗时工作分派给不同的任务池。

## 功能

- 测试客户端与服务端之间的连接
- 浏览远程磁盘和目录
- 打开、下载和删除远程文件
- 查看远程屏幕并发送鼠标操作
- 在服务端模拟锁定和解锁桌面
- 通过系统托盘管理服务端，设置当前用户登录时自动启动，或以管理员身份重新启动

## 项目结构

项目生成两个应用程序，分别是客户端 `RemoteControlClient` 和服务端 `RemoteControlServer`。
IOCP 传输层以静态库的形式链接到服务端。

| 目录 | 内容 |
| --- | --- |
| [`include/`](include/) | 客户端、公共协议和服务端应用的头文件 |
| [`src/client/`](src/client/) | 客户端窗口、请求分派和工作线程 |
| [`src/common/`](src/common/) | 两端共用的命令、数据包和编解码逻辑 |
| [`src/server/`](src/server/) | 服务端启动、托盘、模拟锁定和 Windows 主机服务 |
| [`server_transport/`](server_transport/) | IOCP 传输库，包含公共接口、内部类型和实现 |
| [`tests/`](tests/) | 常规测试和端到端 smoke test，覆盖范围见[测试](#测试) |
| [`scripts/`](scripts/) | 构建和运行脚本 |
| [`.vscode/`](.vscode/) | VS Code 构建、调试和 clangd 配置 |
| [`.claude/skills/`](.claude/skills/) | 项目编码与审查规则 |

## 文档入口

- [项目架构与设计](docs/项目架构与设计.md)从下载文件时操作远程桌面的场景讲起，解释连接分工、
  任务调度、背压和停机顺序。可按需查看[模块类图](docs/项目架构与设计.md#核心模块)和[源码阅读路线](docs/项目架构与设计.md#源码阅读路线)。
- [项目自测](docs/项目自测.md)包含 32 道场景题，每题都附有核对依据。时间有限时，可以按
  [15 分钟复盘](docs/项目自测.md#15-分钟复盘)的顺序先做 10 道重点题。
- [构建与运行脚本](scripts/README.md)介绍环境配置、构建步骤和脚本参数。
- [IOCP 基础学习路线](https://github.com/slimesq/IOCP/blob/main/docs/IOCP%E5%AD%A6%E4%B9%A0%E8%B7%AF%E7%BA%BF.md)提供基础概念和分步练习。

## 环境要求

- Windows
- CMake 3.25 或更高版本
- C++17
- Visual Studio Build Tools/MSVC
- Ninja（可独立安装，也可使用 Visual Studio 附带版本）
- Qt 5.15 或 Qt 6，包含 Core、Gui、Widgets、Network
- PowerShell 5.1 或更高版本
- VS Code 或 Qt Creator（可选）

## 快速开始

请在明确授权的受控环境中运行。任选以下一种方式，先启动服务端，再启动客户端。
两端启动后，按[默认连接](#默认连接)中的步骤测试连接。

### VS Code

1. 用 VS Code 打开仓库目录。
2. 安装工作区推荐的扩展。CMake Tools 管理 CMake 预设和构建目标，C/C++ 提供 MSVC 调试器，
   clangd 负责代码跳转、补全和诊断，Qt 扩展负责 Qt Kit 与 `.ui` 文件支持。
3. 按 `Ctrl+Shift+B` 执行 Debug 增量构建。
4. 选择 `Debug Remote Server`，按 `F5` 启动服务端，再选择 `Debug Remote Client` 启动客户端。

> `Debug Smoke Test` 会对已启动的服务端执行实际操作。运行前请查看[测试说明](#测试)。

构建脚本和 CMake Tools 都会把当前配置的 `compile_commands.json` 同步到项目根目录，供
`clangd` 完成跳转和索引。

### PowerShell

```powershell
# 构建 Debug
.\scripts\Build.ps1

# 终端 1：启动服务端
.\scripts\Run.ps1 -Target server -BuildDir .\build\msvc-debug

# 终端 2：启动客户端
.\scripts\Run.ps1 -Target client -BuildDir .\build\msvc-debug
```

更多参数见[脚本说明](scripts/README.md)。常规测试的运行命令见[测试](#测试)。

### Qt Creator

1. 使用 Qt Creator 打开根目录的 `CMakeLists.txt`。
2. 选择 Qt 5.15 或 Qt 6 的 MSVC 64-bit Kit。
3. 使用独立的构建目录，避免与 VS Code 共用 CMake 缓存。建议分别使用
   `build/qtcreator-debug` 和 `build/qtcreator-release`。
4. 在 Qt Creator 生成的运行配置中选择目标，按需填写参数。

| 用途 | 运行目标 | 参数 |
| --- | --- | --- |
| 启动服务端，托盘可用时显示图标 | `RemoteControlServer` | 无 |
| 启动客户端 | `RemoteControlClient` | 无 |
| 启动服务端并禁用托盘 | `RemoteControlServer` | `--no-tray` |
| 在受控环境中模拟锁定两秒 | `RemoteControlServer` | `--no-tray --lock-test 2` |
| 对本机服务端执行 [smoke test](#测试) | `RemoteControlSmokeTests` | `127.0.0.1 9527` |

如果 Qt Creator 找不到 Qt DLL，可以创建 `Custom Executable`，将 `Program` 设为 `powershell.exe`，
将 `Working directory` 设为 `%{sourceDir}`。在 `Arguments` 中填入下面这一行，按需将 `client` 换成 `server` 或 `smoke`。

```text
-ExecutionPolicy Bypass -File "%{sourceDir}/scripts/Run.ps1" -Target client -BuildDir "%{buildDir}"
```

脚本优先读取 `QTDIR`。如果 Qt Kit 安装在非常用目录，可以在 Qt Creator 的运行环境中指定其路径。

```text
QTDIR=<Qt Kit 根目录，例如 C:\Qt\6.8.3\msvc2022_64>
```

Qt Creator 生成的 `CMakeLists.txt.user`、`*.creator.user` 和 `build/` 内容属于本地配置，不应提交。

## 默认连接

客户端默认连接 `127.0.0.1:9527`。服务端默认在本机所有 IPv4 网络接口（`INADDR_ANY`）上监听
`9527` 端口。在本机运行时，保留默认地址和端口即可。

1. 点击 **Test Connection** 测试连接。成功后，主窗口会启用文件浏览和远程监控按钮。
2. 点击 **Browse Files** 获取盘符列表，或点击 **Remote Monitor** 查看远程桌面。

更改服务端地址或端口后，客户端会清空目录树和文件列表。再次浏览文件或打开监控窗口前，请重新测试连接。

## 命令行配置

| 程序 | 参数 | 作用 |
| --- | --- | --- |
| 客户端 | `--server-host <host>` | 指定服务端地址，默认为 `127.0.0.1` |
| 客户端 | `--server-port <port>` | 指定服务端端口，默认为 `9527` |
| 服务端 | `-p, --port <port>` | 设置监听端口，默认为 `9527` |
| 服务端 | `--no-tray` | 禁用系统托盘图标 |
| 服务端 | `--lock-test <seconds>` | 启动后模拟锁定指定秒数，到时自动解锁，服务端继续运行 |
| 服务端 | `--elevate` | 通过 Windows UAC 以管理员身份重新启动，保留其他参数并退出当前进程 |
| 服务端 | `--install-startup` | 写入当前用户的 Windows 登录启动项后退出，不启动监听服务 |
| 服务端 | `--remove-startup` | 删除当前用户的 Windows 登录启动项后退出，不启动监听服务 |

`Run.ps1` 支持设置地址和端口、禁用托盘以及执行模拟锁定测试。若要通过命令行管理登录启动项或以管理员身份重启，请直接运行 `RemoteControlServer.exe`。

## 架构摘要

- **客户端**在 GUI 线程异步处理普通短请求。下载、画面和控制各有一个常驻工作线程。
- **连接**按需建立。每次下载都使用独立连接，画面和控制分别复用各自的长连接。鼠标命令无需等待文件或截图传完。
- **服务端**在同一个端口接收所有连接，通过 IOCP 处理收发。文件池负责列目录、下载和删除，
  截图池负责捕获和编码画面，命令池负责打开文件。传输层通过 `RemoteControlHostServices` 接口调用主机服务。

相关设计见[四类连接](docs/项目架构与设计.md#四类连接)、
[任务分工与背压](docs/项目架构与设计.md#任务分工与背压)和[关闭与停机](docs/项目架构与设计.md#关闭与停机)。

## 测试

### 常规测试

构建 Debug 版本后，在仓库根目录运行以下命令。五项测试均可独立运行，无需手动启动服务端。

```powershell
ctest --test-dir .\build\msvc-debug --output-on-failure
```

| 测试目标 | 验证内容 |
| --- | --- |
| `RemoteControlProtocolTests` | 非法长度后的解析恢复、拆分包头、目录条目的 UTF-8 编解码、无效条目和状态响应 |
| `RemoteControlClientWorkerLifecycleTests` | 取消下载、丢弃未完成的文件、隔离旧任务的通知，以及有任务排队时销毁客户端 |
| `RemoteControlTransportLifecycleTests` | 每轮新建传输层实例，在客户端尝试连接时停机，检查停机后监听端口是否归零 |
| `RemoteControlConnectionStateTests` | 连接状态转换、并发关闭时只有一个线程取得关闭权、连接总数限制和长连接配额回收 |
| `RemoteControlTransportResilienceTests` | 异常前缀、校验错误、超长声明、半包断开、连接角色错配，以及多线程下的短请求处理 |

并发用例启动 **8 个线程，每个线程依次发送 16 次请求，共 128 次**。
这个数字表示累计请求数，无法据此推断服务端的并发上限。详见[测试能证明什么](docs/项目自测.md#31-测试能证明什么)。

### 端到端 smoke test

**仅在明确授权的受控环境中运行。** `RemoteControlSmokeTests` 会实际截取屏幕、发送鼠标输入、
创建和删除临时文件，还会请求服务端运行 `whoami.exe`。

测试覆盖连接、盘符与目录查询、并发下载、客户端缓慢接收数据时的下载行为，以及画面和控制长连接。
它还会检查服务端能否拒绝直接的网络路径，以及删除 junction 时能否保留其指向的目录。

先启动服务端，再在另一个终端中运行以下命令。

```powershell
.\scripts\Run.ps1 -Target smoke -BuildDir .\build\msvc-debug
```

## 安全提示

服务端允许远程执行和删除文件、查看屏幕、控制鼠标。当前协议缺少身份认证和 TLS 加密，
请仅在明确授权的受控环境中使用，切勿将服务端直接暴露到公网或其他不可信网络。

文件操作会拒绝直接的 UNC 路径和映射网络盘。当前路径检查只根据盘符根目录判断驱动器类型，
尚未验证 junction 或符号链接解析后的最终位置，无法提供文件系统沙箱级别的隔离。

项目中的「锁定」由应用模拟。服务端显示全屏覆盖窗口、隐藏任务栏、限制鼠标并抢占键盘输入。
可按 `Ctrl+C` 紧急解锁。此功能无法替代 Windows 会话锁定，也不能作为系统安全边界。
