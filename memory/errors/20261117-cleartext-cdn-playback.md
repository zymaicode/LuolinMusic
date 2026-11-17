# 教训：取链成功 ≠ 能播放 —— Android 明文 CDN 白名单（2026-11-17）

现象：洛林条目点播，日志显示取链成功（LinResolve via xinglan，返回 QQ 音乐直链），但 ExoPlayer `posUs=0 bufferedUs=0`，'播放失败'。

## 排查链（反幻觉：逐层验证）
1. 沙箱 curl 该直链 206/audio/mpeg → 链本身有效。
2. 真机 adb shell curl 同一 URL 也 `206 audio/mpeg 1024` → 真机网络也通，排除网络问题。
3. 那问题在播放器层：network_security_config.xml 的 `base-config cleartextTrafficPermitted=false`，domain 白名单只有 kugou.com/stream.tencentmusic.com，**没有 qqmusic.qq.com**。
4. QQ 音乐音频直链 `ws.stream.qqmusic.qq.com` 是 http 明文 → ExoPlayer CleartextNotPermitted → Source error。

## 修复
network_security_config.xml 白名单加 `<domain includeSubdomains="true">qqmusic.qq.com</domain>`。重建后 ExoPlayer posUs 1s→8s 持续推进、buffered 64MB、isLoading=false，真正出声。

## 另一个坑：健康度虚高
helloworld 源 resolve 成功（拿到 URL）但 URL 连接 ServerTimeout → 健康度记为成功（88%），一直占据首选位，坏源迟迟不被淘汰。教训：健康度应区分'取到链接'和'链接真能播'，前者成功不代表源可用；当前靠真机音源页手动停用来绕过。这是后续治理层改进点。

## 方法论
取链类功能验证必须走完整链路：拿 URL → 内容级校验（curl 206/音频魔数）→ **真机 ExoPlayer 实际推进 posUs**。少任何一环都可能把'看起来成功'当成'真能用'。