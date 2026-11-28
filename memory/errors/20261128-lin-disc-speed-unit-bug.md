# Bug：洛林黑胶唱片转速快1000倍（2026-11-28 已修）

## 现象
YG实测：进入播放页的旋转唱片转速特别快，不按歌曲速度（20s/圈）旋转。

## 根因
lin_disc_artwork.dart 的 _onTick 用 DateTime.now().microsecondsSinceEpoch（微秒）算 dt，却直接除以 kLinDiscPeriodMs=20000（毫秒）——单位不一致，转速快1000倍。一帧16ms=16000µs，16000/20000=0.8圈/帧，60fps下每秒48圈。

## 修复
1. _onTick: dtMs = (now-last)/1000.0（微秒→毫秒），再 /20000；钳制64ms防后台跳变。
2. 抽纯函数 linDiscAngleDelta(dtUs, periodMs=20000) 统一单位换算，_onTick 调它（单一真源）。
3. 加回归单测 lin_disc_speed_test.dart（3条）：单帧16ms角度增量、累计20s恰好1圈、60fps跑20s累计1圈。全过。

## 副作用（正面）
转速快1000倍时每帧角度大幅跳变，Transform.rotate反复重绘整个唱片子树——本身是卡顿源。修复同时改善播放页流畅度。

## 验证
analyze 0 error；3单测全过；APK构建成功装机无崩溃；真机播放页显示正常（静态截图+单测证明转速）。