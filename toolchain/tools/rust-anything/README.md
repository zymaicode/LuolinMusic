# rust-anything（工具链参考）

> 本目录是第三方开源项目的方法论摘录，**原文零改动**，仅供本项目参考。

## 来源
- 上游仓库：https://github.com/erkamyaman/rust-anything
- 作者：Erkam Yaman (erkamyaman)
- 本地只读副本：`open-source/rust-anything/`（遵守铁律 8：第三方源码零改动）
- 摘录文件：`skills/rust-anything/SKILL.md`、`skills/rust-anything/whole-app.md`、上游 `LICENSE`——均与上游字节一致（md5 校验通过）

## 许可证
MIT License（见本目录 `LICENSE`）。Copyright (c) 2026 Erkam Yaman。
上游 MIT 允许复制/使用，前提是保留版权与许可声明——本目录已随附 LICENSE 原文。

## 它是什么
一套把已有应用（TS/JS、Python、C、Go、Ruby、Java，PHP/C# 预览）逐步迁移到 Rust 的 AI agent 工作流：
`profile → analyze → bridge → record → build → diff → bench → shadow → gate`，整应用另有 `app_record/app_replay/app_front_door/app_wire/app_lift`。
核心理念：**每迁一个单元都用原程序行为做 ground truth 校验，gate 通过才算完成**。

## 对洛林音乐的价值（潜在，未采用）
本项目已有 Rust 子服务（kugou_api_server）+ Dart 表现层。若未来要做热点逻辑 Rust 化或整应用 Rust 迁移，
这套「逐步桥接 + 行为对照 + gate 门禁」方法论可参考。当前**未接入项目构建、未修改任何业务代码**（铁律 10 可逆）。

## 如何取用
- 只读参考：直接读本目录 `SKILL.md` / `whole-app.md`。
- 若要实际使用其 CLI：`cargo install rust-anything`（不随本项目分发）。
- 需要与上游同步时：重新克隆 `open-source/rust-anything` 并重拷本目录三个文件，不要在摘录上直接改。
