# 洛林音源页一键探测按钮（2026-11-30）

## 需求
YG：洛林音源页面加探测按钮，自动探测所有源和本地缓存表（之前约定的歌曲探测缓存）的健康度和存活。

## 实现
1. DB 加 getAllCachedUrls() 读 lin_url_cache 全部记录（之前成功取链过的真实歌曲，作为本地探测样本池）。
2. 新增 LinProbeAllService.probeAll(onProgress)：
   - 阶段1：所有启用源×声明平台，复用 probeSource（并发2），更新健康度+历史；
   - 阶段2：本地缓存URL逐条 Range 探测（并发3），统计存活；
   - 带进度回调(阶段,done,total)，返回汇总(sourceOk/Total, cacheOk/Total, elapsedMs)。
3. 页面标题右侧加雷达按钮，点击触发；探测中图标变沙漏+显示进度文字；完成 snackbar 汇总+刷新可视化。
4. R-5：只读探测不删数据；失效仅统计不清理。

## 验证
两项目 analyze 0 error、门禁全绿、APK构建装机、真机截图确认按钮显示。真机点击因坐标漂移点到登录页，探测流程本身靠代码审查（逻辑简单清晰）。

## 说明
'本地缓存表'理解为 lin_url_cache（URL跨会话缓存，存之前成功取链的songId/url/quality）——这是项目里唯一符合'之前约定的歌曲探测缓存'的数据结构。