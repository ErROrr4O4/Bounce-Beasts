---
name: audio-to-midi-basic-pitch
description: "使用 basic-pitch 把音频（WAV/MP3/FLAC 等）转录为 MIDI，并写入对应 bundle。Use when: 音频转 MIDI、AI 音高转录、刷新某首歌的 MIDI。Triggers: audio to midi, 音频转midi, basic-pitch, wav to midi, mp3 to midi, 转录"
argument-hint: "例如：把 assets/data/歌曲名/歌曲名.wav 转成 MIDI"
---

# 用 Basic-Pitch 把音频转录为 MIDI

## 何时使用

- 用户要把音频文件转成可编辑的 MIDI。
- 用户要基于音频重新生成某首歌的 MIDI。

## 目录约定

- 输入音频：`assets/data/<歌曲名>/<文件名>.wav|mp3|flac`
- 输出 MIDI：`assets/data/<歌曲名>/<文件名>.mid`

## 操作步骤

1. 确认输入音频路径。
2. 如路径不明确，可列出根层音频候选：

```bash
find assets/data -maxdepth 1 -type f \( -iname "*.wav" -o -iname "*.mp3" -o -iname "*.flac" \)
```

3. 运行转录：

```bash
uv run --project music-skill/scripts basic-pitch "assets/data/<歌曲名>/" "assets/data/<歌曲名>/<文件名>.wav"
```

4. 重命名输出为 bundle 规范（basic-pitch 默认输出 `_basic_pitch.mid`）：

```bash
mv "assets/data/<歌曲名>/<文件名>_basic_pitch.mid" "assets/data/<歌曲名>/<文件名>.mid"
```

5. 继续执行：
- 调用 `analyze-midi-instruments` 生成 `.json`
- 调用 `midi-to-wav-fluidsynth` 生成 `.wav`

## 完成检查

- `assets/data/<歌曲名>/<文件名>.mid` 存在且文件大小 > 0。
- 同目录下补齐对应 `.json` 与 `.wav`。

## 常见错误

- `basic-pitch` 命令不可用：先执行 `uv run --project music-skill/scripts basic-pitch --help` 检查。
- 文件名不匹配：必须把 `_basic_pitch.mid` 改回 `<文件名>.mid`。
