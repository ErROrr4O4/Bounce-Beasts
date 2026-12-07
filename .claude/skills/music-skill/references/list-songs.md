---
name: list-songs
description: "列出 assets/data/ 下所有歌曲 bundle，并读取 JSON 展示各版本乐器信息。Use when: 列曲库、看乐器分布、比较原曲与修改版。Triggers: 曲子, 歌曲, 列出, 乐器, list songs, show songs"
argument-hint: "可选：指定 assets/data/ 下某首歌目录名"
---

# 列出曲库与乐器信息

## 何时使用

- 用户询问当前有哪些歌曲。
- 用户想查看某首歌原版/改版的乐器分布。
- 用户想知道改版相对原版的乐器变化。

## 操作步骤

1. 列出 `assets/data/` 下所有 bundle 子目录。
2. 对每个 bundle 检查关键文件：
- 原版 `<name>.mid/.json/.wav`
- 改版 `<name>01.mid/.json/.wav`、`<name>02...`
3. 如缺失 JSON/WAV，先调用 `organize-midi-data-bundles` 补齐。
4. 读取每个 JSON 的 `instruments`，提取 `channel/program/instrument_name`。
5. 输出汇总：按歌曲、按版本展示乐器表。
6. 对每个改版补一句差异总结（哪些通道从什么改成了什么）。

## 输出格式建议

- 曲库总览
- 每首歌分块：原版 + 改版
- 每个版本用表格：`channel | program | instrument`
- 改版下追加“修改说明”一句话

## 注意事项

- 通道 9 为打击乐，解释时单独标注。
- program 使用 0-127 规则。
