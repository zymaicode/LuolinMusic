# T-012 保活状态机落地（治理层核心，2026-11-17）

## 做了什么
- TRD §7.1b 补细 A/B/C/D 判定 + 迁移规则 + 冷却。
- 新建 lin_alive_state_machine.dart：LinAliveStateMachine 单例，成员级 Map(key=Song.id)。
  - A稳定：取链成功且候选池同Recording副本≥2；B需关注：本源失败但候选池有≥80强候选，或成功但候选<2；C已失联：全源无可播实体(灰化保留不删)；D待确认：60~79弱候选。
  - C级10min冷却(canProbe)防反复探测；markL3Bound直达A；broadcast事件流(AliveTransition)；levelCounts统计。
- 接入 _resolveLinUrl：成功/失败都 evaluate；**silent预取不改状态**(避免后台预取把成员误判C)。
- 全源面板加保活分布条(A/B/C/D各多少)。

## 验证
- **5个单测全通过**：A迁移/B强候选/C无候选/C冷却/variant隔离。测试文件 test/services/lin_alive_state_machine_test.dart。
- 真机：点3首洛林取链成功→全源面板显示'保活状态·共3首：A0/B3/C0/D0'。判B正确(单源仅1候选，缺冗余)。
- flutter analyze 0 error；APK构建安装成功。

## 红线遵守
状态机只驱动UI标注与引导，**绝不删除成员、不自动换源**(R-2/R-4/R-5)。C级也灰化保留。

## 已知小问题(非本任务)
- 全源面板健康度显示0%：冷启动巡检探活用固定样本(晴天kg hash)失败记了fail，污染健康度。取链实际成功(875~1694ms)。这是T-091巡检的样本选择偏差，可后续改成'探活失败不记fail'或换多样本。不影响状态机正确性。
- 状态机内存态未持久化(重启清零)——PRD数据模型说存活等级应持久化(TRD §6 alive_level字段)，但SQLite骨架未建(T-011只做了内存候选池)。后续接SQLite再持久化。

## 下一步
v0.2.0治理层剩余：T-052我喜欢系统歌单、T-037账号模型、T-038灰化引导、存活等级持久化(待SQLite)。或转v0.3.0智能导入(T-030)。