# F-027 音源治理可视化面板（2026-11-17）

## 做了什么
用户要求把治理层三模块可视化+可管理。洛林音源页加'音源治理'入口→LinGovernancePage(/lin_governance)。
- 音源池：每个源一张卡（名称/信任级/平台能力chips/启用开关/成功率摘要）；开关直接调 enableScript/disableScript。
- 健康度：二维(源×平台)列表，成功率圆形徽章(红=熔断/紫=待验证)、成功/失败/连败计数、熔断/待验证标记；最差在前。
- 候选池：统计头(N组同曲/M副本)+Recording列表(标题/歌手/最佳分/来源)+'清理过期候选'按钮(调prune)。

## 关键实现
- 给三模块补只读快照接口：CandidatePool.snapshot()/RecordingSummary、LuolinSourceService.healthSnapshot()/LinHealthSnapshot。
- 健康快照只遍历已存在的_health键，不调healthOf(避免putIfAbsent创建空条目污染)——这是可视化只读的关键。
- 严守R-2：面板只可视化+受控启停/清理，不自动切源、不改播放决策。

## 验证
- 真机三模块全验证：音源池2源卡带开关、健康度10个源×平台组合(待验证标记真实反映巡检失败)、候选池空态+清理按钮。
- gate-check 4门全绿。

## 教训
- 给已有类插入方法时old_string别只匹配方法头附近的通用行——本次healthSnapshot误插进enableScript方法体内，analyze报未定义才发现。插完立即analyze。
- 生成含大量${}插值的Dart文件时，用Dart字符串拼接('a'+var+'b')代替'${var}'可避开JS生成脚本的解析坑。
- healthOf 用 putIfAbsent 有副作用(读也创建)——可视化遍历必须用专门的只读快照，不能直接调healthOf。

## 下一步
面板已能直观看到'2源x10组合、大量待验证、候选池空'——这本身就是上一轮诊断(可播源不足+巡检失效)的可视化证据。后续按诊断建议:启用helloworld/调熔断阈值/候选池手动切换入口。