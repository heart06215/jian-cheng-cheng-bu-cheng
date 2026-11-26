# Gemini 文案交接（2026-11-25）

> **状态（2026-11-26 收尾）：** 章节叙事、章节短文案、Boss 文案已完成第二轮统一润色并接入。ch01 过场恢复为 **7 条台词 / 4 张插画 / 4 个头像**；ch02/ch03 各 5 条台词，均使用现有 4 张插画与头像回退。**这是游戏文案，不按史料审查；不要为了“虚构/史实”标签牺牲可读性和游戏感。** 相关文件：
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
| `content/chapters/chapters.json` | `name`、`era`、`season_note`、`desc`、`objective`、`history_status` | `id`、`enemy_scale`、`wall_hp`、`battle_seconds`、`boss_id`、`scripted_defeat_at`、`opening_enemies`、经济数值 |
| `content/bosses/bosses.json` | `name`、`desc`、`historical_note` | `id`、`hp/damage/range/interval/speed`、`mechanics` 及数值、`model_path` |

改完必须保持合法 JSON / UTF-8；不要写注释，不要改缩进风格以外的结构。

---

## 2. 过场接入约束（P1-19 / ART-006）

`narrative.ch01.cutscene` 现在是 **7 条台词、4 张插画、4 个头像**：

| 台词条 | 插画 | 头像 |
|---|---|---|
| 1–2 | `ch01_01.png` | 乡勇 / 王沛 |
| 3–4 | `ch01_02.png` | 王德 / 王沛 |
| 5 | `ch01_03.png` | 族中老人 |
| 6–7 | `ch01_04.png` | 无（旁白） |

**必须保留每条台词的 `image` / `portrait` 字段。** 只改 `speaker` / `text` 时不要删除这两个键；如果确实要改段落结构，先和主开发说，不要单独删图。

> 2026-11-26 复核：ch01 已用满 4 张插画（ch01_01/02/03/04）与 4 个头像（乡勇/王沛/王德/族中老人）；ch02/ch03 复用同一套插画，但各自保留独立台词与旁白。无 `portrait` 的旁白行按代码回退显示，不黑屏。

---

## 3. 背景与游戏化处理

- 这是游戏，不是史料；章节年代、人物和战役只作为世界观背景，允许游戏化演绎。
- 保持三章内部设定不互相打架即可：ch01 是筑堡前营寨，ch02 是刘香围攻，ch03 是长期围困。
- 不需要在每段文案里反复写“虚构/演绎”，也不需要为了合规牺牲台词节奏；Boss 是不是历史人物由你自己判断怎么写得更像游戏角色。
- `is_fictional` / `historical_note` 只是数据字段；保留它们不影响文案，但**不要把它们当审查门槛**，也不要要求主开发或 UI 额外加“（虚构）”。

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

## 6. 2026-11-26 交付记录

- 修改：`content/narrative/narrative.json`、`content/chapters/chapters.json`、`content/bosses/bosses.json`。
- ch01 过场：7 条台词，使用 `ch01_01/02/03/04` 四张插画与乡勇/王沛/王德/族中老人四个头像。
- ch02/ch03：各 5 条台词，复用现有插画并保留独立旁白；无头像的旁白行走代码回退。
- 章节目标改为与当前玩法一致（ch01 不再写“援军抵达”，改为“拖住敌军、掩护撤离”）；ch02 里程碑改为“水门告急”，对应实际水门侧袭事件。
- 未改 `id`、经济/战斗数值、`boss_id`、`scripted_defeat_at`、`opening_enemies`、`model_path`、`image`/`portrait` 结构；`is_fictional`/`historical_note` 保留。
- 三章 `disclaimer` 均补“游戏化演绎”说明；史实年份、人物与战果仍以 `docs/history/sources.md` 为准；逐条文案依据见 `docs/history/copy_sources.md`。
- 回归：逻辑 387 / 场景 73 全通过；`scene_smoke` 确认过场可构建、不黑屏。

---
