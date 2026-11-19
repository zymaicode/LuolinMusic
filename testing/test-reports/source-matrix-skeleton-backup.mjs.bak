// P1 源可用性矩阵（骨架）
//
// 状态：未运行 / 未验证。首次运行后请把真实输出写入
//       testing/test-reports/YYYYMMDD-P1-source-matrix.md
//
// 目的：回答「落雪 6 个内置源现在还能不能用」，为 M2 定稿提供数据。
//
// 依赖：需要 lx-adapter（落雪内核的 shim）就绪后才能跑。
//       在此之前可先用手工采样方式小规模验证（见 p1-hash-probe/README.md）。
//
// 使用（adapter 就绪后）：
//   node testing/api-tests/p1-source-matrix/source-matrix.mjs --sources kg,kw,tx,wy,mg,bd --keywords "晴天,海阔天空" --rate 1
//
// 输出：JSON + 可读表格，字段见 SAMPLE_COLUMNS。

import process from 'node:process';

const SAMPLE_COLUMNS = [
  'source',      // kg / kw / tx / wy / mg / bd
  'op',          // search / url / lyric
  'ok',          // true / false
  'latencyMs',   // 端到端耗时
  'errorKind',   // NET / AUTH / RISK / RATE / SRV / GONE / RIGHT（对齐 TRD §5）
  'errorMsg',    // 原始错误摘要（≤200 字符）
  'resultCount', // search 命中数
  'quality',     // url 返回的音质档：128k / 320k / flac / flac24bit
  'note',        // 备注（如「疑似风控」「返回空」）
];

// TODO(T-007)：待 lx-adapter 提供统一入口后接入。
// 约定接口（与 TRD §4 一致）：
//   search(source, keyword, page, limit) -> { list }
//   getUrl(source, song, quality)        -> { url, quality, bitrate }
//   getLyric(source, song)               -> { lrc, trc }
//
// 反幻觉提醒（CLAUDE §6.3 C.1）：上述函数签名必须先 read adapter 实现后确认，
// 不得按本注释的伪代码直接实现。

function parseArgs(argv) {
  const out = { sources: ['kg', 'kw', 'tx', 'wy', 'mg', 'bd'], keywords: [], rate: 1 };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === '--sources') out.sources = String(argv[++i]).split(',').filter(Boolean);
    else if (a === '--keywords') out.keywords = String(argv[++i]).split(',').filter(Boolean);
    else if (a === '--rate') out.rate = Number(argv[++i]) || 1;
  }
  if (!out.keywords.length) out.keywords = ['晴天'];
  return out;
}

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

async function main() {
  const args = parseArgs(process.argv.slice(2));
  console.log('# P1 源可用性矩阵');
  console.log('# 状态：未接入 adapter，当前为空跑（不会发出任何请求）');
  console.log('# 参数:', JSON.stringify(args));
  console.log('# 列定义:', SAMPLE_COLUMNS.join(' | '));
  console.log('# 真实运行前需完成：');
  console.log('#   1) lx-adapter 就绪（TRD §3.2 的 4 个 shim + polyfill）');
  console.log('#   2) read 确认 adapter 的实际函数签名（不得凭伪代码实现）');
  console.log('#   3) 限速参数与全局令牌桶对齐（TRD §23.3）');
  await sleep(0);
  console.log('# 结束：0 条样本。这不是失败，是尚未接入。');
}

main().catch((e) => {
  console.error('矩阵脚本异常:', e && e.message ? e.message : e);
  process.exitCode = 1;
});
