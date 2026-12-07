---
name: organize-midi-data-bundles
description: "扫描 assets/data/ 根目录的散落 .mid 文件，整理为每首歌一个 bundle 目录，并补齐同名 JSON 与 WAV。Use when: 需要整理散乱 MIDI、统一数据结构。Triggers: organize midi, bundle midi, loose midi, 整理 midi"
argument-hint: "例如：整理 assets/data/ 根目录下散落的 .mid 文件"
---

# 整理 MIDI 数据为标准 Bundle

## 何时使用

- `assets/data/` 根目录出现散落 `.mid` 文件。
- 在分析/替换/渲染前，需要先把数据结构标准化。

## 目标结构

对每个 `assets/data/<歌曲名>.mid`，整理为：

- `assets/data/<歌曲名>/<歌曲名>.mid`
- `assets/data/<歌曲名>/<歌曲名>.json`
- `assets/data/<歌曲名>/<歌曲名>.wav`

## 操作步骤

1. 扫描散落 MIDI：

```bash
find assets/data -maxdepth 1 -type f \( -name '*.mid' -o -name '*.MID' \) | sort
```

2. 对每个文件归位：
- 创建 `assets/data/<歌曲名>/`
- 移动为 `assets/data/<歌曲名>/<歌曲名>.mid`

3. 调用 `analyze-midi-instruments` 生成 `.json`。
4. 调用 `midi-to-wav-fluidsynth` 生成 `.wav`。

## 完成检查

- `assets/data/` 根目录不再残留待整理的 `.mid`。
- 每个歌曲目录下至少有 `.mid/.json/.wav` 同名三件套。

## 常见错误

- JSON 生成失败：单独重跑 `analyze-midi-instruments` 并汇报失败文件。
- WAV 生成失败：单独重跑 `midi-to-wav-fluidsynth` 并汇报失败文件。
