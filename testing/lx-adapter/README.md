# lx-adapter（测试区验证版）

> 状态：**已跑通 kg 搜索**（2026-11-15）。其余源与取链未验证。
> 铁律：本目录验证通过后才允许进 `main-code/lx-adapter/`。

## 结构
```
testing/lx-adapter/
  vendor/lx-kernel-desktop/
    LICENSE              ← Apache-2.0 原件
    NOTICE.md            ← 来源与适配说明（必读）
    utils/
      musicSdk/          ← 上游 88 个文件，零改动
      request.js         ← 本项目 shim（替代上游）
      index.js           ← 本项目 shim（替代上游）
      message.js         ← 本项目 shim（替代上游）
  node_modules/@renderer/{store,utils}  ← 裸导入存根
  loader.mjs             ← 补扩展名的 resolve hook
  register.mjs           ← 注册钩子
  smoke-kg-search.mjs    ← 冒烟测试
```

## 运行
```bash
cd testing/lx-adapter
node --import ./register.mjs smoke-kg-search.mjs
# 自定义关键词：
node --import ./register.mjs smoke-kg-search.mjs "海阔天空 Beyond"
```

## 已验证（真实输出，勿改写）
```
OK latencyMs=202 error_code=0 total=401 lists=3
{'name':'晴天','singers':'周杰伦','duration':269,'hash128':'B3A52A7A958BF0AED0EBFBA2E9A818B7',...}
```
返回的 hash 与独立手工请求（PowerShell）**逐位一致**，构成交叉验证。

## 未验证
- kw / tx / wy / mg / bd 五个源
- 取链（getMusicUrl）、歌词（getLyric）
- 代理、取消请求在真实场景下的行为
- QuickJS 侧（Android）能否复用同一份 shim
