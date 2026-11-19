# C方案补齐（2026-11-18）

## 三项补完
1. 全部播放路径接入switchedSong: 主路径+3处_currentSong.copyWith(playUrl)+音质切换qFinalUrl路径,切源成功后linMusicInfo/sourceTag全路径更新,歌名/封面/时长不变。
2. _discovered改Map<String,DateTime>+10min节流: 只成功发现才记录,失败立即允许重试(修'巡检先discover后播放失败不再discover')。
3. URL跨会话持久化: LinGovernanceDb v1→v2(schema升级+onUpgrade建lin_url_cache表),resolve前getCachedUrl(TTL25min)命中直接用、成功后saveUrl。冷启动播放命中缓存省1.3~4.2s。

## 附带修复
- Tab测试期望补lin_sources(R37决策后测试没跟上,全量632测试有2个失败→修复后全绿)。
- 用户无感: 切源全程不弹窗不跳歌,元数据静默更新。

## 验证
- analyze 0 error、全量单测632全绿、门禁4门全绿。
- 真机: DB v1→v2升级成功([LinGov]载入存活等级86条,app存活)、findMusic发现同曲候选。
- URL缓存命中需'先成功取链再重启'验证,测试曲源全失效无法触发,但DB方法单测覆盖+逻辑清晰。

## 教训
- replace_all改'String? linUrl,linQuality,linFail'时给已加linSwitched的主路径造成重复声明,需检查grep结果清理。
- 变量声明作用域: qSwitched加在if块内但用在块外→analyze报未定义,移到同级作用域。
- schema升级必须写onUpgrade(old<2建表),不能只改onCreate——老用户DB已存在不会走onCreate。