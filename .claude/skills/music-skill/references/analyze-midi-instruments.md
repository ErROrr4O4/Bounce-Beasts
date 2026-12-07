---
name: analyze-midi-instruments
description: "分析 MIDI 文件中的通道与 GM program，并把结果写成同目录同名 JSON。若 JSON 已存在且用户未要求刷新，则直接读取 JSON 解读。Use when: 乐器分析、program_change、通道/乐器映射、刷新乐器 JSON。Triggers: 乐器分析, instrument, program_change, MIDI 乐器, 通道乐器, what instruments, json"
argument-hint: "例如：分析 assets/data/歌曲名/歌曲名.mid；或刷新某个版本的 JSON"
---

# 分析 MIDI 乐器构成

## 何时使用

- 用户要查看某个 MIDI 的乐器构成、通道分配、GM program。
- 用户要刷新某个 MIDI 对应的乐器 JSON。
- 在替换乐器或渲染 WAV 之前，需要先确认 channel/program。

## 目录约定

- `assets/data/<歌曲名>/<文件名>.mid`
- `assets/data/<歌曲名>/<文件名>.json`
- `assets/data/<歌曲名>/<文件名>.wav`

## 操作步骤

1. 确认目标 MIDI 文件路径。
2. 先检查同目录同名 JSON 是否存在。
- 若 JSON 已存在且用户未要求刷新：直接读取 JSON 并解读。
- 若 JSON 不存在，或用户明确要求刷新：执行第 3 步。
3. 运行分析脚本：

```bash
uv run --project music-skill/scripts music-skill/scripts/analyze_instruments.py \
  --input "assets/data/<歌曲名>/<文件名>.mid" \
  --json-output "assets/data/<歌曲名>/<文件名>.json"
```

4. 解读结果：
- 输出格式为 `Channel X -> Program Y: Instrument Name`。
- 通道范围是 0-15。
- 通道 9 为打击乐通道。
- Program 范围是 0-127。

## 完成检查

- JSON 与 MIDI 同目录、同 stem，仅扩展名不同。
- 若分析的是编号版本（如 `...01.mid`），JSON 也必须是 `...01.json`。

## 注意事项

- 仅分析 `program_change`，不分析音符内容。
- `(channel, program)` 会去重输出。
- 文件不存在时应立即报错，不继续后续流程。
