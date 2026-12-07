---
name: midi-to-wav-fluidsynth
description: "使用 FluidSynth 将 bundle 内 MIDI 渲染为同目录同名 WAV。Use when: 导出 WAV、刷新某版本音频、补齐缺失 WAV。Triggers: midi to wav, fluidsynth, 渲染 midi, 导出 wav"
argument-hint: "例如：渲染 assets/data/歌曲名/歌曲名01.mid；或指定 assets/soundfront/FluidR3 GM.sf2"
---

# 用 FluidSynth 把 MIDI 渲染为 WAV

## 何时使用

- 用户要求把 MIDI 渲染成可播放 WAV。
- 某版本 MIDI 更新后，需要同步刷新 WAV。
- bundle 缺少 WAV，需要补齐。

## 目录约定

- 输入：`assets/data/<歌曲名>/<文件名>.mid`
- 输出：`assets/data/<歌曲名>/<文件名>.wav`
- SoundFont：`assets/soundfront/*.sf2`

## 操作步骤

1. 确认目标 MIDI 路径。
2. 选择 SoundFont：
- `assets/soundfront/Arachno SoundFont - Version 1.0.sf2`
- `assets/soundfront/FluidR3 GM.sf2`
3. 执行渲染：

```bash
MIDI_PATH="assets/data/<歌曲名>/<文件名>.mid"
WAV_PATH="${MIDI_PATH%.mid}.wav"
SOUND_FONT="assets/soundfront/FluidR3 GM.sf2"

fluidsynth -ni -F "${WAV_PATH}" -r 44100 "${SOUND_FONT}" "${MIDI_PATH}"
```

## 完成检查

- 输出 WAV 与输入 MIDI 同目录、同 stem。
- 文件存在且大小 > 0。

## 常见错误

- `fluidsynth: command not found`：先安装 FluidSynth。
- `Failed to open SoundFont`：检查 `.sf2` 路径和权限。
- 渲染无声：切换 SoundFont（Arachno / FluidR3）重试。
