# testing — 测试区
未知功能、模块、接口、代码必须先在此测试，未通过严禁并入 main-code/。
子区：
- unit-tests/ 单元测试
- integration-tests/ 集成测试
- api-tests/ 接口测试（音源、搜索、歌词等外部接口）
- module-tests/ 模块测试
- feature-exploration/ 未知功能探索/可行性验证
- e2e-tests/ 端到端测试
- regression-tests/ 回归测试
- sandbox-experiments/ 一次性实验代码
- test-reports/ 测试报告（命名：YYYYMMDD-任务ID-名称.md，含结论 通过/不通过）
流程：在对应子区建以任务ID命名的目录开展测试 -> 报告存 test-reports/ -> 通过后才允许合入 main-code/ 并在 ARD.md 更新状态。
