# 内置源在线更新机制（2026-11-18）

## 背景
实验1发现: 落雪App稳定的关键是源脚本checkUpdate自动更新; 我们内置asset是快照,WebView里checkUpdate常失败→源逐渐失效。

## 实现
- LinSourceUpdater服务: 内置源文件名→官方URL映射(fish/xinghai2), 冷启动后台refreshAll(force:false,每2天一次), 拉最新脚本存files/luolin_sources/.cache/<name>.js + .stamp时间戳。
- bootstrap._listBuiltinScripts: 每个内置源优先readCached(name), 有缓存用缓存(最新版),否则asset兜底。
- 音源页更新按钮: 内置源点更新→refreshAll(force:true)强制拉最新。
- 铁律10可逆: 删服务+移除bootstrap两处调用即回纯asset。

## 踩坑
- readCached用name(无.js)拼路径,但refreshAll写的是<name>.js——首版缓存读不到,修readCached加扩展名才通。教训:写/读缓存的文件名规则必须一致。
- getApplicationSupportDirectory()在本设备映射files/目录(非app_flutter),用run-as ls files/luolin_sources/.cache确认缓存落盘。

## 真机验证
- 首启: [LinUpdater] 更新 2/2 个源; 缓存文件fish.js(639KB)+xinghai2.js(21KB)+.stamp生成。
- 再启: [LinBoot] fish 使用在线缓存版 / xinghai2 使用在线缓存版 → 缓存优先加载生效。
- gate-check 4门全绿。

## 状态
v0.4.0后的质量收敛轮全部完成: 三实验+封面补取+歌词触控/响应+并发加载+清理调试+源自动更新。