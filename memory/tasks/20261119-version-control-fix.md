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

## 状态
版本控制策略已修复，代码不再有丢失风险。待YG决定是否commit(664项:601个android-host代码+文档/memory/测试报告)。