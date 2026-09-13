# UML 图生成说明

本项目使用 clang-uml 读取 C++ 编译数据库并生成静态结构图。对于 CMake 目标依赖、QObject
所有权和线程归属等不能仅靠 C++ 抽象语法树准确推导的关系，则使用少量人工维护的 PlantUML
源文件。最后由 PlantUML 将两类源文件统一渲染为 SVG 或 PNG 图片。

## 前置条件

1. 配置项目，确保已经生成 `build/msvc-debug/compile_commands.json`：

   ```powershell
   .\scripts\Build.ps1 -Action configure
   ```

2. 下载项目验证过的 clang-uml 和原生 PlantUML：

   ```powershell
   .\scripts\Setup-UmlTools.ps1
   ```

   工具会保存到已被 Git 忽略的 `.cache/uml-tools` 目录。原生 PlantUML 自带运行环境和
   Graphviz 支持，因此不要求系统单独安装 Java。

也可以手动安装最新版 Windows 版
[clang-uml](https://github.com/bkryza/clang-uml/releases) 和
[PlantUML](https://github.com/plantuml/plantuml/releases)，并将它们加入 `PATH`。

生成脚本会依次搜索 `PATH`、常见安装目录和项目内的 `.cache/uml-tools`。如果工具安装在
其他位置，可以通过参数显式传入可执行文件路径。

## 生成 UML 图

生成全部已配置的 UML 图，并渲染为 SVG：

```powershell
.\scripts\Generate-Uml.ps1
```

只生成 IOCP 传输层类图，并渲染为 PNG：

```powershell
.\scripts\Generate-Uml.ps1 `
    -Diagram server_transport_classes `
    -Format png
```

只生成客户端对象所有权与线程归属图：

```powershell
.\scripts\Generate-Uml.ps1 -Diagram client_threads
```

只生成 PlantUML 源文件，不渲染图片：

```powershell
.\scripts\Generate-Uml.ps1 -NoRender
```

使用不在 `PATH` 中的工具：

```powershell
.\scripts\Generate-Uml.ps1 `
    -ClangUmlPath C:\Tools\clang-uml\bin\clang-uml.exe `
    -PlantUmlPath C:\Tools\plantuml\plantuml.exe
```

生成结果保存在 `docs/uml/generated`。这些文件属于可重复生成的派生文件，已被 Git 忽略。
clang-uml 图以 `.clang-uml` 为配置来源；人工图以 `docs/uml/manual/*.puml` 为事实来源。

## 已配置的 UML 图

| 配置名 | 用途 |
| --- | --- |
| `project_packages` | 展示项目自有 CMake 目标之间真实的直接链接关系，由人工维护 |
| `common_protocol_classes` | 展示数据包和公共协议数据类型 |
| `client_classes` | 展示 Qt 客户端窗口、业务门面和工作对象（worker）的静态关系 |
| `client_threads` | 展示客户端对象所有权、线程亲和性和 worker 销毁关系，由人工维护 |
| `server_application_classes` | 展示 Qt 服务端应用层和 Windows 主机能力适配层 |
| `server_transport_classes` | 展示 IOCP 传输层的运行时、连接和 I/O 操作类型 |
| `server_transport_includes` | 展示 IOCP 传输构建目标（target）内项目头文件的直接包含关系 |

## 阅读边界

clang-uml 生成的是基于编译期信息的静态结构图，需要注意以下边界：

- `project_packages` 只表示项目自有 CMake 目标的直接链接关系；Qt、Windows 系统库和传递依赖
  不在图中展开。修改 `target_link_libraries()` 后应同步更新这张人工图。
- 类图不会展开 Qt、Windows SDK 和标准库的完整实现；项目头文件中的前置声明仍可能显示为
  空类型，而指向 `QObject`、`QWidget`、`OVERLAPPED` 等外部基类的继承关系可能被省略。
- 类图按 C++ 命名空间分组，因此 `Ui::MainWindow`、`Ui::RemoteScreenWindow` 等界面生成类型
  与同名业务窗口位于不同区域。
- 类图使用实心菱形表示明确的独占生命周期或 QObject 父子关系，普通箭头表示非拥有引用。
  `client_threads` 进一步展示 `moveToThread()` 建立的线程亲和性和 `deleteLater()` 销毁关系。
- 自动生成的类图适合核对类型、成员和静态依赖；异步调用顺序、信号与槽、IOCP 完成流程等
  运行时行为，应通过架构文档或针对具体入口函数的时序图说明。

把 UML 拆成模块级图，可以控制图的规模。但这不意味着图中已经包含完整的所有权、线程和
生命周期信息。

## 更新配置

运行 `clang-uml --list-diagrams` 可以列出 clang-uml 图的配置名；`docs/uml/manual` 中的文件名
是不依赖 clang-uml 的人工图配置名。新增或重命名源码目录后，需要同步更新 `.clang-uml` 中
相应配置的 `glob` 和 `include.paths`。修改 CMake 目标或运行时线程模型后，还要更新对应人工图。

后续可以为选定的入口函数增加时序图。为了让时序图具有学习价值，应先明确具体调用路径，
而不是一次性包含整个应用程序。
