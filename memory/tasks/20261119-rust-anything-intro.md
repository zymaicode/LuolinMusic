# 引入 rust-anything（2026-11-19）

## 做了什么
- 克隆 https://github.com/erkamyaman/rust-anything 到 open-source/rust-anything（1787文件，只读区，被.gitignore忽略不入库）。
- 仓库本质：把TS/Python/C/Go等应用逐步迁移到Rust的AI agent skill工作流（CLI+MCP），MIT许可证，作者Erkam Yaman。
- 提取核心方法论到 toolchain/tools/rust-anything/：SKILL.md + whole-app.md + LICENSE，与上游md5字节一致(零改动，铁律2/8)。
- 新增README标注来源/许可证/潜在价值/取用方式，明确当前未接入构建、未改业务代码(铁律10可逆)。

## 价值判断
本项目有Rust子服务(kugou_api_server)+Dart表现层，未来若要热点Rust化或整应用Rust迁移，其'逐单元桥接+行为ground truth+gate门禁'方法论可参考。当前仅参考，未采用。

## 验证
- git status: toolchain/tools/rust-anything 4文件待提交；open-source/rust-anything确认IGNORED。门禁4门全绿。