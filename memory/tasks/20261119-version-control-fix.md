# 版本控制策略修复（2026-11-19）

## 问题发现
用户问'这几轮任务有没提交'→查出：本地提交停在v0.1.0之前(49429b3)，HEAD=origin/main无领先；工作区51项未提交；**关键：.gitignore第22行 testing/android-host/ 整个忽略→所有Android业务代码永远进不了git**。
testing/lin-android镜像只是A2阶段快照(34文件)，缺player_provider/candidate_pool/local_playlist_repository/full_player等核心代码，且luolin_source_service是旧版(11.8KB vs host 20.1KB,md5不同)。

## 修复（用户选方案3：两者都做）
1. .gitignore精细化：testing/android-host/*默认忽略，逐级!解锁md3Music/lib(全部Dart代码9.6MB)+assets/lin(音源资产)+pubspec.yaml/lock+analysis_options.yaml；build/third_party/.dart_tool/平台工程目录仍忽略。验证：lib代码/assets/pubspec纳入、build/third_party忽略。git status android-host条目从0→601。
2. 镜像同步：host的6个lin dart文件+assets/lin(13文件)同步到testing/lin-android，关键文件md5一致(df40e4ac/edbbfe49)。
3. 镜像README更新：明确完整业务代码以android-host/md3Music/lib为准，本目录定位调整为运行时资产镜像+A2验证记录。

## 坑
- git ignore经典坑：父目录被忽略时子文件!例外不生效，必须逐级解锁(每层目录都写!规则)。
- 验证脚本bug：git check-ignore -q对未忽略文件返回exit1，被try/catch误判成'忽略'。正确做法：exit0=被忽略、exit1=纳入。
- 未主动commit/push(House rule:除非用户明确要求)。当前664项改动待提交。

## 状态（已提交并推送）
YG授权后已完成4组commit并push到origin/main：
- f2c2760 feat(android): 纳入完整Android业务代码(602文件,255095行,含lib全部Dart+assets/lin音源资产)
- ae1a537 chore: 同步音源镜像+bundle构建脚本+.gitignore精细化(14文件)
- 1dd253d docs: 五项文档同步至当前进度(5文件)
- 2b610b4 docs: 补充任务记录/实测报告/音源探测脚本(46文件)
本地=远程(ahead/behind 0 0)，工作区干净。提交前完成脱敏：本机路径(C:\Users\ZYM, E:\dev\flutter等)全部替换为占位符(<USERPROFILE>,<FLUTTER_HOME>,<ANDROID_HOME>)，0处残留；PIN/token/手机号0处。
git身份沿用历史(zymaicode <redacted@users.noreply.github.com>)，仓库级配置。