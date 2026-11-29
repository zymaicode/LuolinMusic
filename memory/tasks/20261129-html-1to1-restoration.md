# HTML设计一比一还原（2026-11-29）

## 背景
YG要求洛林音源页一比一还原 HTML 融合版设计，'否则之前设计HTML就没意义'。

## 逐项对齐
1. 真实曲线恢复：CustomPainter 渐变面积+折线+末端圆点，对齐 HTML 的 SVG path；用 RepaintBoundary+明确SizedBox 解决之前真机渲染溢出。
2. 平台矩阵：用声明能力填满5平台(未探测显示'—')，数值来自探测。
3. 趋势历史持久化：新增治理库 schema v3 的 health_history 表，巡检探活后 saveHealthHistory，冷启动 loadHealthHistory 恢复。真机验证：重启后'载入健康历史10条'，数据跨会话累积。TRD §7.5 补充区分（当前健康度可重建不入库；趋势历史是观测序列需持久化）。
4. 全平台巡检：bootstrap _revalidate 从只探kg改为覆盖全部10源×平台，让矩阵/曲线数据填满。

## 真机验证
曲线渲染正常(渐变+折线+圆点)、平台矩阵全显示、重启后历史保留10条、无崩溃。数据与HTML差异(mfish tx=0 vs mock93)是真实探测结果vs mock，样式一比一。

## 常驻规则
可视化组件/页面/bootstrap/DB 均已同步 Rust 测试载体。