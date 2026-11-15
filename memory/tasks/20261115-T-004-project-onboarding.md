# 20261115 T-004 项目通读（Onboarding）

- 目标：Agent 初入项目，通读五项文档、六大分区、四个参考仓库与既有 memory，形成对项目的完整认知，并核对文档与实际是否一致。
- 做法：
  1. 读 CLAUDE.md / AGENT.md / PRD.md / TRD.md / ARD.md 与各分区 README；
  2. 遍历六大分区，确认目录与 .gitkeep 结构；
  3. 核对 open-source 四仓的 origin / branch / HEAD / 工作区洁净度 / 许可证 / 技术栈；
  4. 盘点本机工具链（node/pnpm/git/java/python/rustc/flutter）；
  5. 核对 ARD 中 T-001~T-003 的完成状态与实际文件系统是否一致。
- 结果（核对结论）：
  - 文档体系与分区结构完整，T-001/T-002 与实况一致。
  - 四仓 origin 均为官方地址、工作区 clean（dirty=0），HEAD：md3Music 6d8329b(branch rust-local-force)、EchoMusic 77fb02d(main)、lx-music-desktop 323e4ba(master)、lx-music-mobile 0669d1b(master)。
  - 许可证：md3Music=AGPL-3.0，EchoMusic=GPL-3.0，lx-music-desktop/lx-music-mobile=Apache-2.0。挪用 md3Music/EchoMusic 源码会传染整包许可证，必须在选型阶段先决策。
  - 技术栈：md3Music=Flutter+Dart+Rust 子服务(kugou_api_server，cdylib/rlib，核心密码学 aes/rsa/md5/sha，内置 MCP Server)；EchoMusic=Electron 43 + Vue 3.5 + TS + Vite + Pinia + Tailwind4，含 native 子模块；lx-desktop=Electron+Vue2+better-sqlite3，core 内 apiSource.ts 为用户自定义音源入口；lx-mobile=React Native 0.7x + react-native-track-player，core 内同样 apiSource.ts。
  - 本机工具链：node v24.13.0 / npm 11.6.2 / pnpm 10.32.1 / git 2.53.0 / java 21 / python 3.12.12 / rustc 1.94.0 齐备；**flutter 与 dart 不在 PATH**（md3Music 路线需先装 Flutter）。
  - E 盘剩余约 23.1 GB，Flutter SDK + 构建产物 / Electron 构建产物占用较大，需留意。
- 偏差（文档与实况不一致，需修正或确认）：
  1. ARD T-003 写"均已设只读"，实测四仓目录属性为 Directory（未加 ReadOnly），仅内部**文件**带 ReadOnly，目录可写、可新建文件 → 只读属纪律性约束，Windows 下不构成真正防护。
  2. 根目录**没有 .git**，版本管理完全依赖 backup/source-history 手工备份；与 AGENT.md"仿 GitHub 版本控制策略"存在落差。
- 防再犯：核对 ARD 状态时以文件系统与 git 实况为准，不采信文档自称；涉及"只读/权限"的完成项，用 Get-Item/Get-Acl 或写入测试复验，不只看目录属性。
