# 社区洛林源可用性实测（2026-11-17）

> 目标：为 T-081 找当前稳定可用的洛林取链源。方法：拉取源脚本 → 沙箱加载 → dispatch musicUrl 取真实歌曲（晴天/周杰伦 kg hash=B3A52A7A958BF0AED0EBFBA2E9A818B7）→ Range 请求校验 content-type/音频魔数 → 跨歌曲对比防固定兜底。
> 工具：testing/lx-adapter（复用 register.mjs / host.mjs / loader.mjs，本轮临时脚本已清理）。

## 结论：实测可用（返回真实酷狗 CDN 直链，206 + MP3 ID3 魔数）

| 源 | 仓库 | 在线导入直链 | 实测 |
|---|---|---|---|
| **星澜聚合音源**（推荐，后端最多） | pdone/lx-music-source | https://raw.githubusercontent.com/pdone/lx-music-source/main/xinglan/latest.js | ✅ 晴天→fsandroid.tx.kugou.com，206/audio/mpeg/ID3；13个QQ+11酷狗+9网易后端 |
| **星海音乐源** | pdone/lx-music-source | https://raw.githubusercontent.com/pdone/lx-music-source/main/xinghai/latest.js | ✅ 206/audio/mpeg/ID3 |
| **HelloWorld** | pdone/lx-music-source | https://raw.githubusercontent.com/pdone/lx-music-source/main/helloworld/latest.js | ✅ 206/audio/mpeg/ID3 |
| **杰翔聚合音源** | pdone/lx-music-source | https://raw.githubusercontent.com/pdone/lx-music-source/main/jiexiang/latest.js | ✅ 返回酷狗 CDN（86KB 脚本，多后端） |
| **lx-玉宁熙-Pro** | pdone/lx-music-source | https://raw.githubusercontent.com/pdone/lx-music-source/main/yuningxi/latest.js | ✅ 返回酷狗 CDN |
| 加速链接（国内访问 GitHub 受限时） | 同上 | 把 raw.githubusercontent.com 换成 gh-proxy.org/raw.githubusercontent.com | 同内容 |

## 实测不可用 / 排除

| 源 | 原因 |
|---|---|
| huibq（旧内置源） | unknow error，上游 503（印证 T-081） |
| 轻量音源 qingliang | ⚠️ **假源**：晴天/稻香/tx 全返回同一个固定 gitcode 图床 URL —— 会播错歌（违反 R-2），虽然 content-type 是 audio/mpeg 但必须排除 |
| changqing 长青 / qdy | 返回 haitangw 上游，下载 TIMEOUT / JSON 非直链 |
| ikun / juhe / feichangdao / hyw | fetch failed / get url failed / 所有音源失败 |
| suyin / huanyin | 不支持 kg 平台 |

## 其它候选仓库（未逐一实测，仅记录）

- jiaru1/yinyueyuan：合并版单文件 https://raw.githubusercontent.com/jiaru1/yinyueyuan/main/latest.js（上游 pdone 20源去重）
- Lingeng27/lx-music-1010-source：1010音源 https://raw.githubusercontent.com/Lingeng27/lx-music-1010-source/main/1010.js（声称逐链实测）
- moxi5445/lx-music-cloud：lx-cloud.js（云端更新源，973KB）
- shellsec/lx-music-source：sources.json 源清单（fetch 超时未验证）

## 建议
优先内置 **星澜**（后端最多最冗余）+ **星海** + **HelloWorld** 三个，按 R26「在线链接+首次拉取缓存」加入 assets/lin/sources 或音源页导入。避免 qingliang（假源）。

---

## 落地记录（2026-11-17 08:30）

- 已将 **xinglan / xinghai / helloworld** 三个源下载为内置源：
  `testing/android-host/md3Music/assets/lin/sources/{xinglan,xinghai,helloworld}.js`（同时同步 `testing/lin-android` 镜像）。
- 移除失效的内置源 `huibq.js`（上游 503），备份于 `testing/test-reports/huibq-removed-20261117.js.bak`。
- pubspec.yaml 已注册 `assets/lin/sources/`（整目录），无需改动。
- **真机冷启动验证**：`[LinBoot] 完成：加载 3/3 个源，失败 0`；星澜打印「后端数 QQ:13 网易:9 酷我:11 酷狗:11 咪咕:7 汽水:2」。
~~真机点击取链验证因设备锁屏（deviceLocked=1, 无解锁凭据）未能完成~~ → ✅ **已完成（08:54，用户解锁后）**：
- 首轮发现取链成功但 ExoPlayer `posUs=0 bufferedUs=0` 播不出声；真机 curl 该 QQ 直链返回 `206 audio/mpeg 1024`（链可达），定位为 **Android 明文流量白名单未含 `ws.stream.qqmusic.qq.com`** → CleartextNotPermitted。
- 修复：network_security_config.xml 白名单新增 `qqmusic.qq.com` 子域。
- 同时发现 hello world 源直链 ServerTimeout（取链成功但播放卡死，健康度虚高 88%），真机音源页手动停用，让 xinglan 上位。
- **最终结果**：xinglan 取链（tx/128k, 1708ms）→ ExoPlayer `state=3 pwr=true posUs=1.0s→8.0s 持续推进, bufferedUs=64MB, isLoading=false` —— **洛林歌曲真正出声**。剩余 migu.cn 封面图明文警告不影响播放。
- 结论：三源中 **xinglan（星澜）实测可播**；helloworld 直链超时建议默认停用；xinghai 待更多样本。
- APK 构建 70s 成功，adb install 成功，flutter analyze 0 error（前序 T-086）。