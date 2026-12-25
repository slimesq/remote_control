# Claude Code 项目说明

本文件提供项目文档入口和文档维护边界，避免重复维护构建配置、架构说明和编码规则。

## 开始工作前

- 构建、运行、VS Code、Qt Creator 和命令行配置以 [README](README.md) 为准。
- 脚本参数和 CMake presets 以 [脚本说明](scripts/README.md) 为准。
- 项目功能、两端架构、协议约定、设计取舍和源码阅读路线见[项目架构与设计](docs/项目架构与设计.md)。
- 客户端和服务端场景、复盘问答和对应的源码与测试入口见[项目自测](docs/项目自测.md)。
- 确认协议字段与编码细节时，对照 [Protocol.h](include/common/Protocol.h)、
  [Protocol.cpp](src/common/Protocol.cpp)、[Packet.cpp](src/common/Packet.cpp) 和
  [协议测试](tests/ProtocolTests.cpp)。
- 编码与审查规则以
  [coding-style-review skill](.claude/skills/coding-style-review/SKILL.md) 为准。

## 文档维护约束

- 面向用户的构建、运行、IDE、运行参数概览和完整测试矩阵维护在 `README.md`；脚本参数、
  preset 生成机制和脚本副作用维护在 `scripts/README.md`。
- 功能、协议、架构或设计取舍发生变化时，同步更新 `docs/项目架构与设计.md` 对应章节，
  保持文档简明、层次清晰，并检查源码入口和相关自测题是否仍然准确。
- 通用 IOCP 概念、API 和基础练习由外部
  [IOCP 学习仓库](https://github.com/slimesq/IOCP) 维护；本仓库只维护与 `remote_control` 直接相关的
  IOCP 实现、并发不变量、源码映射和测试说明。
- 编码规则发生变化时，只更新项目 skill，不在其他 Markdown 文件中复制规则。
- `CMakeUserPresets.json`、项目根目录的 `compile_commands.json` 和 `build/` 都是本机生成物；
  它们不是共享配置的事实来源，也不应把其机器相关内容固化到文档中。
- 项目当前仅面向 Windows、MSVC、Ninja、Qt 5.15/Qt 6 和 C++17。
