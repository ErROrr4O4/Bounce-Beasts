---
name: replace-midi-instrument
description: "替换 MIDI bundle 中一个或多个乐器，并将结果保存为 01/02/03... 编号版本，同时补齐 JSON 与 WAV。Use when: 换乐器、批量换通道、保留原曲生成新版本。Triggers: 换乐器, replace instrument, batch replace, 替换多个通道"
argument-hint: "例如：把 assets/data/歌曲名/歌曲名.mid 里的吉他换成钢琴，保存成 01"
---

# 替换 MIDI 乐器并生成新版本

## 何时使用

- 用户说“把 X 换成 Y”。
- 用户希望批量替换多个通道。
- 用户要求保留原始 MIDI，不覆盖，只生成新编号版本。

## 目录约定

- 原始：`assets/data/<歌曲名>/<歌曲名>.mid`
- 改版：`assets/data/<歌曲名>/<歌曲名>01.mid`、`02.mid`...
- 每个改版都要补齐同名 `.json` 与 `.wav`

## 操作步骤

1. 选择源 MIDI（默认原版，也可指定某个编号版）。
2. 先分析当前乐器：

```bash
uv run --project music-skill/scripts music-skill/scripts/analyze_instruments.py \
  --input "<source_midi>" \
  --json-output "<source_json>"
```

3. 在 `general-midi-instrument-codes.md` 中查目标 program。
4. 计算下一个编号版本：

```bash
BUNDLE_DIR="assets/data/<歌曲名>"
BASE="<歌曲名>"
LAST_NUM=$(find "${BUNDLE_DIR}" -maxdepth 1 -type f -name "${BASE}[0-9][0-9].mid" -print \
  | sed -E "s#^.*/${BASE}([0-9]{2})\\.mid$#\\1#" \
  | sort -n \
  | tail -n 1)

if [ -z "${LAST_NUM}" ]; then
  NEXT_STEM="${BASE}01"
else
  NEXT_STEM=$(printf "%s%02d" "${BASE}" "$((10#${LAST_NUM} + 1))")
fi

OUTPUT_MIDI="${BUNDLE_DIR}/${NEXT_STEM}.mid"
```

5. 执行替换。
- 单通道：

```bash
uv run --project music-skill/scripts music-skill/scripts/change_midi_instrument.py \
  --input "<source_midi>" \
  --output "${OUTPUT_MIDI}" \
  --channel <channel> \
  --from-program <from_program> \
  --to-program <to_program>
```

- 批量通道（同目标乐器）：

```bash
cp "<source_midi>" "${OUTPUT_MIDI}"
for channel in <channel_list>; do
  uv run --project music-skill/scripts music-skill/scripts/change_midi_instrument.py \
    --input "${OUTPUT_MIDI}" \
    --output "${OUTPUT_MIDI}" \
    --channel "${channel}" \
    --from-program -1 \
    --to-program <to_program>
done
```

6. 为新版本补齐：
- 调用 `analyze-midi-instruments` 生成 `.json`
- 调用 `midi-to-wav-fluidsynth` 生成 `.wav`

## 完成检查

- 新版本 MIDI 路径存在，且编号正确。
- 新版本 JSON/WAV 与 MIDI 同目录同 stem。
- 汇报中包含：替换通道、替换条数、保留通道、输出路径。

## 注意事项

- 默认不要改通道 9（打击乐），除非用户明确要求。
- `--from-program -1` 表示该通道所有 `program_change` 都替换。
- 若 `from-program` 不匹配，脚本会返回该通道实际 program 列表，修正后重试。
