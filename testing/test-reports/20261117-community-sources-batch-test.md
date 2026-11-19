# 社区源批量实测与替换（2026-11-17）

## 用户给的 15 个源 URL 实测结果
批量探测脚本: testing/lx-adapter/batch-probe-sources.mjs（按落雪契约 dispatch→data.url→Range探测）

### 可用（真实酷狗CDN直链 + 内容探测PASS）
| 源 | 来源 | 实测 | 内置文件名 |
|---|---|---|---|
| **fish_music** v1.9.0 | pdone/lx-music-source/fish | 3/3首可播、206 audio/mpeg | fish.js |
| **星海(新版)** | pdone/lx-music-source/xinghai | 3/3首可播、fsandroid.tx.kugou直链 | xinghai2.js |

### 失效/排除
- sixyin: 提示'请前往sixyin.com下载最新版本'（脚本过期）
- lx: block ip；huibq(两个): unknow error；feichangdao: 所有音源失败
- changqing/fish的haitangw API: 返回URL但探测FAIL（超时）
- flower/grass: init 4s超时；huanyin: 不支持kg；ikun/monster/zhizun: fetch失败
- ayu_sixyin1.2.1: fetch失败

## 真机端到端验证（晴天播放失败问题，完整闭环）
用户播洛林'晴天'(Hi-Res)失败，四层根因全部定位并修复:
1. **冷启动时序**: 队列恢复取链早于源加载0.4s→已修(bootstrap ready Completer+取链await)。
2. **音质映射**: Hi-Res→flac24bit但源不支持→改映射hires + 按源实际质量降级(_bestQualityFor,如hires→flac)。
3. **预算过短**: 4s太短(fish大脚本WebView需6.8s)→改8s。
4. **可用源不足**: 新增fish/xinghai2实测可播源。
真机铁证: `[LinPlay] ... via builtin:fish (6869ms) url=.../F000000bYDlc2XxKLs.flac`
—— fish源返回真实flac无损直链，错误条消失。

## 教训
- 探测user_api必须按落雪契约: dispatch返回{source,action,data:{type,url}}，URL在r.data.url(lx-runtime.mjs:167)。别猜API。
- 批量抓取时idOf必须含平台名——10个/xxx/latest.js曾全存成latest.js互相覆盖。
- Flutter目录声明assets(- assets/lin/sources/)增量构建不重扫新文件——加源后必须flutter clean重建。
- WebView执行600KB混淆脚本+自更新检查慢，取链预算4s不够；抢答延长预算不拖慢快速源。

## 下一步
- 可继续扩充可用源(导入功能已支持URL/文件)。
- 失效的内置源(xinghai旧/xinglan/helloworld)可考虑移除或默认禁用，减少启动负担与熔断干扰。