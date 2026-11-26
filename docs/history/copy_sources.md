# 文案来源核对表（2026-11-26）

> 对应文案：`content/narrative/narrative.json`、`content/chapters/chapters.json`、`content/bosses/bosses.json`、`content/historical_codex/codex.json`。
> 规则：史实行必须有可打开来源；游戏化台词、战斗过程与机制说明一律标“虚构演绎”，不冒充史料。

| 文案键 | 类型 | 依据链接 | 依据原句或转述 | 可信度 |
|---|---|---|---|---|
| `chapter.ch01.intro` | 史实背景 + 虚构演绎 | [温州博物馆](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) | 1558 年王沛、王德叔侄在抗倭战斗中牺牲；营寨、兵力与交战过程为游戏化演绎 | high（人物/年份）/ —（战斗） |
| `chapter.ch02.intro` | 史实背景 + 虚构演绎 | 《永昌堡十三进士与抗倭纪略》第012页；[温州博物馆](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) | 崇祯五年（1632）海盗刘香围攻永昌堡，王至彪率义师与巡检司官兵御敌 | medium |
| `chapter.ch03.intro` | 史实背景 + 虚构演绎 | 《永昌堡十三进士与抗倭纪略》第012页；[温州博物馆](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) | 顺治五年（1648）何兆龙引海盗船千余来犯，永兴堡、宁村所被破，永昌堡独守八十余日 | medium |
| `narrative.ch01.cutscene` | 虚构演绎 | 开发大纲 §2.2；温州博物馆 | 王沛、王德抗倭殉国为史实；柳龙光、台词、营寨战斗为游戏创作 | — |
| `narrative.ch02.cutscene` | 虚构演绎 | 开发大纲 §2.2；《永昌堡十三进士与抗倭纪略》第012页 | 刘香围城为史实背景；“水门告急”、哨兵/乡勇台词为游戏创作 | — |
| `narrative.ch03.cutscene` | 虚构演绎 | 开发大纲 §2.2；《永昌堡十三进士与抗倭纪略》第012页 | 何兆龙围城与八十余日孤守为史实背景；族中老人、守将台词为游戏创作 | — |
| `boss.warlord_feng.desc` | 虚构演绎 | 开发大纲 §8.2 | 柳龙光为游戏虚构的倭寇头目；毒刃、号角、围寨为玩法设定 | — |
| `boss.liu_xiang.desc` | 史实身份 + 游戏化 | 《永昌堡十三进士与抗倭纪略》第012页 | 刘香为明末海盗，1632 年围攻永昌堡；炮火轰城、火船逼门为玩法演绎 | medium |
| `boss.he_zhaolong.desc` | 史实身份 + 游戏化 | 《永昌堡十三进士与抗倭纪略》第012页 | 何兆龙为明末清初山寇，1648 年引海盗船千余来犯；连破邻堡为史料转述 | medium |
| `codex.ycb_built_1559` | 史实 | [温州博物馆](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) | 1558 年 12 月施工，1559 年 11 月建成 | high |
| `codex.wangpei_wangde_1558` | 史实 | [温州博物馆](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) | 1558 年王沛、王德叔侄在抗倭战斗中牺牲 | high |
| `codex.ycb_scale` | 史实 | [温州博物馆](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) | 南北 757 m、东西 449 m、周长 2412 m、堡墙高约 5.6 m、敌台 12 座、四门四水门 | high |
| `codex.ycb_canals` / `ycb_farmland` | 史实 | [温州博物馆](https://www.wzmuseum.cn/Art/Art_96/Art_96_4206.aspx) | 城内二渠贯穿南北、与外河相通；堡内良田 150 亩 | high |
| `codex.liuxiang_siege_1632` | 史实 | 《永昌堡十三进士与抗倭纪略》第012页 | 崇祯五年刘香围攻永昌堡，王至彪率义师与巡检官兵御敌 | medium |
| `codex.hezhaolong_siege_1648` | 史实 | 《永昌堡十三进士与抗倭纪略》第012页 | 顺治五年何兆龙引海盗船千余来犯，独永昌堡严防八十余日 | medium |
| `game_*` 图鉴条目 | 玩法演绎 | 本项目设计文档 | 双模式、共享城防、有限资源、卡牌、武库等均为玩法抽象，非史料 | — |

## 说明

- 史实条目保留 `source_url` 与 `source_excerpt`；`confidence=medium` 的条目在提交前仍需人工复核链接可用性。
- 游戏台词中不写“据史料记载”“史载此战”等无来源断言；章节 `disclaimer` 已注明“游戏化演绎”。
- ch02 的“水门告急”对应实际水门侧袭事件；ch03 的“背水一战”对应 `last_stand_at` 事件。
