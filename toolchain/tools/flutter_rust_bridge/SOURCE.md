# flutter_rust_bridge（工具链参考）
> 第三方开源项目摘录，原文零改动，仅供本项目参考。

## 来源
- 上游：https://github.com/fzyzcjy/flutter_rust_bridge （MIT，Copyright 2021 fzyzcjy）
- 本地只读副本：open-source/flutter_rust_bridge/（铁律8零改动）
- 摘录文件：README.md / LICENSE / CHANGELOG.md / quickstart.md，与上游 md5 字节一致

## 用途（安卓端 Rust 全量迁移）
Flutter/Dart ↔ Rust 绑定代码生成器（官方 Flutter Favorite）。在迁移中承担**桥接层**：
把迁到 Rust 的单元暴露给 Dart 调用，替代现有手写 JNI/MethodChannel。
迁移方法论来自同目录 rust-anything；本工具只负责 FFI 胶水生成。

## 取用
- CLI：`cargo install flutter_rust_bridge_codegen`（本轮已启动安装）。
- 初始化：`flutter_rust_bridge_codegen create <app>`；生成：`flutter_rust_bridge_codegen generate`。
- 与上游同步：重新克隆并重拷摘录文件，不在摘录上改。
