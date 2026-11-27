方案 C — 降低 WebView 资源竞争
改动：保留 WebView 常驻，但通过 Android 原生层降低其线程优先级 + 禁用不必要合成（setLayerType/硬件加速调整等）。
预期：WebView 不再与 Flutter UI 抢帧预算→卡顿减轻；UI/功能完全不变。