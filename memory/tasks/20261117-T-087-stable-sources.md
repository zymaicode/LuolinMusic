# T-087 实测筛选并内置稳定洛林源（2026-11-17）

## 背景
T-086 修好了冷启动加载，但唯一内置源 huibq 上游 503（T-081），洛林歌曲仍播不了。用户要求网上找稳定源，多找几个。

## 方法（反幻觉：实测而非看链接存在）
1. GitHub API 搜仓库：pdone/lx-music-source（11.3k star，昨天还在更新）为最佳来源，README 列出 20 个源的 raw 直链。
2. 逐个 curl 下载 + 校验合约（@name 头 + lx.on('request') + musicUrl）。
3. 复用 testing/lx-adapter 沙箱（register.mjs/host.mjs/loader.mjs）dispatch musicUrl，用真实歌曲晴天/周杰伦 kg hash 取链。
4. **内容级校验**：Range 请求看 status/content-type + 音频魔数（ID3/fLaC/MP3帧）。
5. **防假源关键一步**：换歌看 URL 是否变化 —— 揭穿 qingliang（轻量音源）返回固定 gitcode 图床 URL（晴天/稻香/tx 全一样），会播错歌（违 R-2），排除。

## 实测结果（详见 testing/test-reports/20261117-community-sources-live.md）
可用（真实酷狗 CDN fsandroid.tx.kugou.com + 206/audio/mpeg/MP3魔数）：
- 星澜聚合 xinglan（⭐13QQ/11酷狗/9网易后端，最冗余）
- 星海 xinghai
- HelloWorld helloworld
- 杰翔 jiexiang、玉宁熙 yuningxi（也返回酷狗CDN，备选）
排除：
- qingliang 假源（固定URL）
- huibq/unknow error、changqing/qdy（haitangw 失效系）、ikun/juhe/feichangdao/hyw、suyin/huanyin（不支持kg）

## 落地改动（testing 区，可逆）
- assets/lin/sources/ 新增 xinglan.js(74KB)/xinghai.js(21KB)/helloworld.js(21KB)，来自 pdone/lx-music-source。
- 删除失效 huibq.js，备份 testing/test-reports/huibq-removed-20261117.js.bak。
- 同步 testing/lin-android/assets/lin/sources/ 镜像。
- pubspec.yaml 已注册整目录，无需改。
- ARD T-087 + 变更日志；HOST-CHANGES 8.5 段补充。

## 验证
- flutter analyze 0 error（前序）。
- APK 构建 70s + adb install 成功。
- **真机冷启动**：[LinBoot] 完成：加载 3/3 个源，失败 0；星澜打印后端数 QQ:13/网易:9/酷我:11/酷狗:11/咪咕:7/汽水:2。
~~真机点击取链验证因设备锁屏未能完成~~ → ✅ **已完成（08:54）**：
- 取链成功但播不出声 → 真机 curl QQ 直链 `206 audio/mpeg`（可达）→ 定位 Android 明文白名单缺 `ws.stream.qqmusic.qq.com`。
- 修复 network_security_config.xml 放行 `qqmusic.qq.com` 子域后，ExoPlayer `posUs=1.0s→8.0s 持续推进, bufferedUs=64MB, isLoading=false` —— **洛林歌曲真正出声**。
- helloworld 源直链 ServerTimeout（健康度虚高 88%，取链成功但播放卡死），真机音源页已停用，让 xinglan 上位。剩余 migu.cn 封面图明文警告不影响播放。

## 教训
- 判断音源'稳定'必须真实取链 + 内容级校验 + 换歌防假源；只看 content-type=audio/mpeg 会被固定兜底 URL 骗（qingliang 案例）。
- 社区源生态流动快：豆瓣式'推荐清单'不可信，实测日期必须记录；本次数据 2026-11-17。