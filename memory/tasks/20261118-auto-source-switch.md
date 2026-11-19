# C方案：自动智能切源（2026-11-18）

## YG定调
候选池+音源池就是要自动智能匹配最优候选/音源、智能切换、用户无感。之前'只提示不切'远未达预期。选C:同曲同版本自动重试。

## 红线精确化（关键决策）
- R-2的'同实体'=recordingId(归一标题+歌手+时长)+variant(版本词)都相等。
- 跨平台找同一首原曲(kg版晴天→tx版晴天)=同实体,允许自动切,不算换版本。
- 跨variant(→Live/翻唱/伴奏)仍必须显式,绝不静默。已写入PRD F-012红线精确化+TRD§38。

## 实现
- _LinPlayResult加switchedSong字段; _resolveLinUrl失败后(非silent/非限流)调_trySwitchCandidate。
- _trySwitchCandidate: 候选池评分≥80+sourceTag不同的强候选,最多试3个,逐个resolve(6s超时),成功返回switchedSong。候选池空时先LinCandidateDiscovery.discover。
- LinCandidateDiscovery: 跨kg/kw/tx/wy/mg并发search(总超时6s),同曲同版本结果补池(等价落雪findMusic)。进程级_discovered去重。
- 主播放路径用baseSong=linSwitched??song构造resolvedSong,歌名/封面/时长不变=用户无感。
- 铁律10可逆: 独立发现服务+_trySwitchCandidate方法。

## 验证
- 6个候选池单测全过(新增'跨平台同曲同版本允许切源'测试)。
- 真机: [LinDiscover] 1145695104 发现1个同曲候选——findMusic主动发现链路验证成功。
- 该测试曲(姜姜大王晴天,mg)发现的候选resolve也失败(fish:qq strict match failed, xinghai2:令牌失败),无真正可播候选故未切成功——源生态问题,非代码。
- 门禁4门全绿。

## 待补
- URL跨会话持久化(落雪getStoreMusicUrl有,我们预取仅内存)。
- 其余4处非silent播放路径的switchedSong接入(主路径已接,其它路径切源成功但元数据未更新)。
- _discovered进程级去重可能导致巡检先discover后播放失败不再discover——需评估是否改为失败可重discover。