# 洛林音源页可视化改造（2026-11-29，融合版落地）

## 背景
YG确认 HTML 融合版原型（B主体 + A音源健康矩阵 + 第一版趋势曲线），要求合入主项目和 Rust。

## 落地实现
1. 数据层：LinSourceHealth 加 rateHistory（最近12次成功率，recordOk/recordFail 都写入）；healthSnapshot 带 rateHistory。CandidatePool 加 candidatesOfRecording(recordingId) 返回逐歌候选详情(含score/sourceTag)。
2. 可视化组件（新增 lib/widgets/lin_source_visualization.dart，纯Flutter原生无外部图表依赖）：
   - LinHealthGauge：洛林源健康总分环形仪表
   - LinHealthStats：在线源/源×平台/熔断/候选副本统计条
   - LinTrendSparkline：CustomPainter 趋势曲线（近12次成功率，数据<2条显示'趋势采集中'）
   - LinPlatformChips：源×平台健康度矩阵色块
   - LinSongCandidatePool：可展开的逐歌候选池（排序/评分条/来源/状态）
3. 页面接入：luolin_source_pool_page.dart 的 _buildVisualization 组装三大可视化，放在原有设置项上方。冷启动空态优化（健康分0显示'暂无数据'而非'需关注'，音源健康度空态提示）。
4. 类注释同步更新（原'不引入自定义视觉元素'已过时）。

## 验证
两项目 analyze 0 error；4条单测全过（健康历史2+前序）；APK构建装机无崩溃；真机截图确认可视化组件正常渲染（健康卡片/统计条/音源健康度/候选池空态）。

## 常驻规则
4个改动文件+1个测试已同步 Rust 测试载体（flutter-ui-preserved）。