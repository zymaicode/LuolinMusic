/**
 * 把落雪 musicSdk 打包成单文件 IIFE，供 Android WebView 直接加载。
 *
 * 核心原则（铁律 8）：**musicSdk 源码零改动**。
 * 所有浏览器不兼容的 Node 依赖，通过 esbuild 的 alias 替换为我们的 shim。
 *
 * 替换清单（已核对每个 musicSdk 文件的实际 import）：
 *   crypto      → shims/crypto.js     （createHash/createCipheriv/createDecipheriv/randomBytes）
 *   node:crypto → shims/crypto.js
 *   zlib        → shims/zlib.js       （inflate/deflateRaw/constants）
 *   node:zlib   → shims/zlib.js
 *   dns         → shims/dns.js        （WebView 无 DNS，转给宿主桥）
 *   crypto-js   → shims/cryptojs.js   （bd/songList.js 用，仅 AES-ECB）
 *   @renderer/utils → 已有 shim（复用 lx-adapter 的）
 *   @renderer/store → 已有 shim
 *   @common/utils/lyricUtils/kg → 需要补齐
 */

const esbuild = require('esbuild');
const path = require('path');
const fs = require('fs');

const HERE = __dirname;
const REPO = path.resolve(HERE, '../..');
const VENDOR = path.join(REPO, 'testing/lx-adapter/vendor/lx-kernel-desktop');
const SDK = path.join(VENDOR, 'utils/musicSdk');
const SHIMS = path.join(REPO, 'testing/lin-android/assets/lin/musicsdk-shim');
const OUT = path.join(REPO, 'testing/lin-android/assets/lin/musicsdk.bundle.js');

// 入口：我们自己的包装，只 re-export 需要的部分（不改 musicSdk）
const ENTRY = path.join(HERE, 'entry.js');

const alias = {
  'node:crypto': path.join(SHIMS, 'crypto.js'),
  'crypto': path.join(SHIMS, 'crypto.js'),
  'node:zlib': path.join(SHIMS, 'zlib.js'),
  'zlib': path.join(SHIMS, 'zlib.js'),
  'dns': path.join(SHIMS, 'dns.js'),
  'crypto-js': path.join(SHIMS, 'cryptojs.js'),
  '@renderer/utils': path.join(REPO, 'testing/lx-adapter/shims/renderer-utils.mjs'),
  '@renderer/store': path.join(REPO, 'testing/lx-adapter/shims/renderer-store.mjs'),
  '@common/utils/lyricUtils/kg': path.join(SHIMS, 'lyric-utils-kg.js'),
  '@renderer/utils/musicSdk/kg/vendors/infSign.min': path.join(VENDOR, 'utils/musicSdk/kg/vendors/infSign.min.js'),
};

// 把 alias 表变成 esbuild 的 onResolve 插件（支持精确匹配与子路径）
const aliasPlugin = {
  name: 'node-alias',
  setup(build) {
    const keys = Object.keys(alias);
    build.onResolve({ filter: /.*/ }, (args) => {
      // 精确匹配优先
      if (alias[args.path]) return { path: alias[args.path] };
      // 子路径：@renderer/utils/xxx
      for (const k of keys) {
        if (args.path.startsWith(k + '/')) {
          const rest = args.path.slice(k.length + 1);
          return { path: path.join(path.dirname(alias[k]), rest + '.js') };
        }
      }
      return null;
    });
  },
};

// musicSdk 的 import 省略 .js 扩展名，补一个解析插件
const extPlugin = {
  name: 'add-js-ext',
  setup(build) {
    build.onResolve({ filter: /^\.{1,2}\// }, (args) => {
      const base = path.resolve(args.resolveDir, args.path);
      if (fs.existsSync(base) && fs.statSync(base).isFile()) return { path: base };
      if (fs.existsSync(base + '.js')) return { path: base + '.js' } ;
      if (fs.existsSync(path.join(base, 'index.js'))) return { path: path.join(base, 'index.js') };
      return null;
    });
  },
};

esbuild.build({
  entryPoints: [ENTRY],
  bundle: true,
  format: 'iife',
  globalName: '__linMusicSdk',
  platform: 'browser',
  target: ['es2020'],
  outfile: OUT,
  plugins: [extPlugin, aliasPlugin],
  define: {
    'process.env.NODE_ENV': '"production"',
  },
  inject: [path.join(HERE, 'process-shim.js')],
  logLevel: 'info',
  minify: false,
  sourcemap: false,
}).then(() => {
  const kb = (fs.statSync(OUT).size / 1024).toFixed(1);
  console.log('bundle OK: ' + OUT + ' (' + kb + ' KB)');
}).catch((e) => {
  console.error('bundle FAILED');
  process.exit(1);
});