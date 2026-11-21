# 历史文案与 UI 短文案任务书 —— 交给 Antigravity / Flash 文案工作流

> **任务编号：** `TASK-COPY-001`
> **输入来源：** `content/historical_codex/codex.json`、`requests/开发大纲.md` §2、温州博物馆与温州市地方志链接
> **禁止：** 新编史实、把游戏机制写成历史记载、使用无法核实的“史载/据记载”措辞
> **交付：** 一个 JSON 文案表 + 一份来源核对表

---

## 1. 你可以写什么

| 类别 | 数量 | 长度限制 | 说明 |
|---|---|---|---|
| 章节名与一句话副标题 | 3 | 名称 ≤ 10 字，副标题 ≤ 18 字 | 当前占位名可改，但不得声称是史实事件 |
| 章节开场（3–5 句） | 3 | ≤ 180 字 | 先讲处境，再讲目标；不写人物对话 |
| 章节目标提示 | 3 | ≤ 60 字 | 与玩法一致：守城防/撑到时间/斩将 |
| 历史图鉴正文 | 5 条 | 每条 ≤ 120 字 | 只能基于给定 `claim/source`，不得扩写新事实 |
| 天灾事件提示 | 4 | 标题 ≤ 8 字，正文 ≤ 70 字 | 预警 → 选择 → 后果，数据由代码控制 |
| 局内强化卡文案 | 14 张 | 名称 ≤ 6 字，说明 ≤ 30 字 | 只描述效果，不写数值以外的承诺 |
| UI 短提示 | 20 条 | ≤ 24 字 | 按钮、错误提示、模式说明 |
| Boss 登场台词 | 3 条 | ≤ 30 字 | 必须标注“虚构”，不得冒充史料人物 |

**不要写：** 长篇小说、人物传记、真实历史人物的虚构对白、任何“据史料记载”的断言。

---

## 2. 三条硬约束

1. **史实/虚构分流**
   - 史实条目只能改写 `codex.json` 中已有 `source_url` 的 `claim`，不得增加年份、人名、战果。
   - 虚构内容必须在文案内显式出现“虚构”或“演绎”字样，例如：“本关为历史背景下的虚构推演。”
   - 不确定的内容写成“相传/后世记忆/地方叙事”，并标注 `confidence: low`。

2. **不写数值承诺**
   - 卡牌描述不写“+25%”这类具体数值（数值在 `content/upgrades/upgrades.json`，由代码显示）。
   - 不写“必胜/无敌/永不失败”等与规则冲突的文案。

3. **长度与可读性**
   - 中文标点，避免文言堆砌；面向普通玩家，不要求明史知识。
   - UI 文案单行不超过 24 个汉字；按钮不超过 6 个汉字。

---

## 3. 输入文件与必须阅读

```text
requests/开发大纲.md                  §2 历史背景与考据纪律
content/historical_codex/codex.json   现有 claim / source_url / confidence
docs/contracts/asset_contract.md      §8 历史与合规
docs/TECH.md                          玩法规则与不可违反的约束
```

史料链接（只能引用，不得改写为“新发现”）：

- 温州博物馆：https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx
- 温州市地方志：https://wzszw.wenzhou.gov.cn/art/2021/8/2/art_1258562_58875662.html

---

## 4. 输出格式（必须是合法 JSON）

文件：`content/text/zh_CN.json`

```json
{
  "meta": {
    "version": 1,
    "author": "Antigravity/Flash",
    "reviewed_by_human": false
  },
  "chapter.ch01.name": "筑堡之后·初守",
  "chapter.ch01.intro": "……",
  "chapter.ch01.objective": "……",
  "codex.ycb_built_1559.body": "……",
  "event.storm.title": "暴雨将至",
  "event.storm.body": "……",
  "upgrade.eco_farm.name": "精耕细作",
  "upgrade.eco_farm.desc": "……",
  "ui.battle.strategy_hint": "……",
  "ui.error.not_enough_resources": "资源不足",
  "boss.warlord_feng.intro": "……（虚构）"
}
```

键名规则：`类别.标识.字段`，全小写，用点分隔；不得改键名。

---

## 5. 来源核对表（与文案一起交付）

文件：`docs/history/copy_sources.md`

| 文案键 | 类型（史实/虚构） | 依据链接 | 依据原句或转述 | 可信度 |
|---|---|---|---|---|
| `codex.ycb_built_1559.body` | 史实 | 温州博物馆链接 | 转述：1559 年建成 | medium |
| `chapter.ch01.intro` | 虚构演绎 | 开发大纲 §2.2 | 建堡后的模拟守城 | — |

- “史实”行必须有可打开的链接；打不开的链接一律降级为 `low` 并注明“待核”。
- “虚构演绎”行必须写清改编自哪条史实背景。

---

## 6. 验收清单

- [ ] JSON 可被 `JSON.parse` 解析，无尾逗号
- [ ] 键名与本文档 §4 完全一致，没有新增未定义键
- [ ] 每条史实文案都能在来源核对表中找到对应行
- [ ] 没有出现“据史料记载”但来源为空的情况
- [ ] 没有把英雄技能、塔型、Boss 写成历史事实
- [ ] UI 文案长度符合限制
- [ ] 已标注“虚构”的章节/Boss 文案不少于规定数量
- [ ] 人工复核后再合并，不允许直接覆盖现有 `content/*.json`

---

## 7. 交接语（可直接粘贴）

```text
任务：TASK-COPY-001 历史与 UI 文案
先读：docs/handoff/README.md、docs/TECH.md、content/historical_codex/codex.json
只写：content/text/zh_CN.json 与 docs/history/copy_sources.md
禁止：新编史实、把玩法写成史实、写具体数值、改代码或 content 数值文件
要求：史实/虚构分流；每条史实有链接；UI 单行 ≤ 24 汉字
交付前按任务书 §6 自查。
```
