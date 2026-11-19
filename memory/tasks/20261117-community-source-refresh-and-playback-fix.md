# 社区源批量实测+替换+晴天播放修复（2026-11-17）

## 做了什么
用户给15个社区源URL，要求实测筛选。写batch-probe-sources.mjs批量探测(按落雪契约dispatch→data.url→Range探测)。
结果: 2个可用——fish_music(pdone/fish,3/3可播)、星海新版(pdone/xinghai,3/3可播)，内置为fish.js+xinghai2.js。其余13个失效。

## 晴天播放失败四层根因（全部修复，真机验证通过）
1. 冷启动时序: bootstrap加ready Completer，取链前await。
2. 音质映射: hires/viper不再映射flac24bit；加_bestQualityFor按源实际支持质量降级(不虚标R-3)。
3. 预算: 4s→8s(fish大脚本WebView需6.8s)；并发上限3→4。
4. 可用源不足: 新增fish/xinghai2。
真机: via builtin:fish 6869ms 返回flac直链，错误条消失。

## 关键教训
- 按落雪原项目契约(lx-runtime.mjs:167)取URL，别猜API——用户明确批评过'一直自己猜'，去看原项目契约立刻解决。
- dispatch info用App格式{type,musicInfo}，返回URL在r.data.url。
- 批量idOf要含平台名，避免latest.js互相覆盖。
- Flutter目录asset增量构建不重扫——加源后flutter clean。
- 清空/重建asset时文件元数据会变，注意核对build产物。

## 状态
v0.4.0后治理增强完成。可用源5个内置(fish/xinghai2/xinghai/xinglan/helloworld)，其中fish/xinghai2实测可播。gate-check 4门全绿。