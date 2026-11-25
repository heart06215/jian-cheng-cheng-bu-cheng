# Gemini 文案交接（2026-11-25）

> **状态：** Gemini 已接手章节叙事、章节短文案与 Boss 文案，当前正在改工作区里的：
> - `content/narrative/narrative.json`
> - `content/chapters/chapters.json`
> - `content/bosses/bosses.json`
>
> **主开发（DeepSeek）不覆盖这些文案文件。** 本文只给 Gemini 的改稿边界和接入约束；旧的 DeepSeek 示例稿已删除，以工作区 JSON 为准。

---

## 1. 可以改的字段

| 文件 | 可以改 | 不要改 |
|---|---|---|
| `content/narrative/narrative.json` | `title`、`intro`、`disclaimer`、`milestones[].title/text`、`cutscene[].speaker/text`、`victory`、`defeat`、`support.*.name/desc` | 键名、数组顺序、`at`、`image`、`portrait` |
| `content/chapters/chapters.json` | `name`、`era`、`season_note`、`desc`、`objective`、`history_status` | `id`、`enemy_scale`、`wall_hp`、`battle_seconds`、`boss_id`、`scripted_defeat_at`、`opening_enemies`、经济数值、`is_fictional` |
| `content/bosses/bosses.json` | `name`、`desc`、`historical_note` | `id`、`hp/damage/range/interval/speed`、`mechanics` 及数值、`model_path`、`is_fictional` |

改完必须保持合法 JSON / UTF-8；不要写注释，不要改缩进风格以外的结构。

---

## 2. 过场接入约束（P1-19 / ART-006）

`narrative.ch01.cutscene` 目前是 **7 条台词、4 张插画、4 个头像**：

| 台词条 | 插画 | 头像 |
|---|---|---|
| 1–2 | `ch01_01.png` | 乡勇 / 王沛 |
| 3–4 | `ch01_02.png` | 王德 / 王沛 |
| 5 | `ch01_03.png` | 族中老人 |
| 6–7 | `ch01_04.png` | 无（旁白） |

**必须保留每条台词的 `image` / `portrait` 字段。** 只改 `speaker` / `text` 时不要删除这两个键；如果确实要改段落结构，先和主开发说，不要单独删图。

---

## 3. 史实边界

- ch01：嘉靖三十七年（1558）王沛、王德抗倭殉国；永昌堡次年（1559）才建成。**不要把 ch01 写成“在永昌堡内守城”**。
- ch02：崇祯五年（1632）刘香围攻永昌堡，王至彪率义师与巡检司官兵御敌。
- ch03：顺治五年（1648）何兆龙引海盗船来犯，永昌堡独守八十余日。
- 只依据 `docs/history/sources.md` 和 `content/historical_codex/codex.json`；年份、人名、战果、伤亡数字不得新增。
- 虚构 Boss 的 `is_fictional: true` 必须保留；文案里要能让玩家看出这是游戏化人物，不要写成史书原话。
- 游戏化战斗数值、技能、季节、具体对话均属演绎，不要写成“史载此战如此”。

---

## 4. 文风

- 短句、画面感、明代海防质感；不堆文言，不用现代网络语。
- 开场 ≤ 180 字；单条里程碑 ≤ 60 字；Boss 说明 ≤ 80 字；UI 提示 ≤ 24 字。
- 章节名/短标题可以文学化，但不要改变玩法事实：守城门、撑时间、斩敌首、护族人。
- 卡牌/辅助文案必须和实际效果一致；不要写“必胜/无敌/永不失败”。

---

## 5. 交付与验收

1. 直接改上述三个 JSON；不需要改代码。
2. 跑一次：
   ```text
   Godot --headless --path . --quit-after 600 res://tests/test_runner.tscn
   Godot --headless --path . --quit-after 1800 res://tests/scene_smoke.tscn
   ```
3. 确认 ch01 过场仍能显示 4 张图与头像，不黑屏。
4. 在提交说明里写：改了哪些文件、是否动了史实口径、是否保留 `image/portrait` 与 `is_fictional`。

---

## 6. 当前已知待确认

- Gemini 当前版本把部分 Boss 名的“（虚构）”后缀去掉了；`is_fictional` 字段仍在。如果 UI 没有额外标注，请保留名称或描述里的虚构提示。
- 旧文档里“ch01 在永昌堡内初守”的示例已经过期，以 1558 年筑堡前营寨为准。
