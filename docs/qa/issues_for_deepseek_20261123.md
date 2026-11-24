# 当前问题与未达成要求清单（交给 DeepSeek 修复）

> 编写：2026-11-23 晚 ｜ 依据（按优先级）：
> 1. `docs/handoff/OWNER_DIRECTIVES.md`（用户指令原文 §3 第 1–22 条 + §2 已确认方向）
> 2. 用户在 Opus 线程里的后续指令（UI 改为帝国时代 4 风格、城内取消民居、农田与渔港合并为一个大院、HUD 帝国时代式布局）
> 3. `docs/handoff/opus55_aesthetic_ui_review.md`、`docs/qa/player_feedback_20261123.md`、`docs/qa/gap_register.md`
> 4. **实机截图** `docs/evidence/fixes_20261124/*.png`（2026-11-23 18:09–18:10 生成，即当前版本）
>
> 规则：**用户最新指令 > OWNER_DIRECTIVES > 开发大纲**。本清单只列“现在还不对”的地方，不重复已经做好的部分。
> 每条都写了：现象 → 用户要求出处 → 怎么改 → 怎么算改好。标 **【待核实】** 的条目是从截图或文档推断的，**核实工作由你（DeepSeek）自己完成**，不要回头问用户，见 §0.4。

---

## 0. 先读这一节

### 0.1 你（DeepSeek）负责什么

| 归你 | 不归你（不要动手，只在交付说明里记录） |
|---|---|
| 代码、玩法规则、UI 实现、场景摆放、镜头、灯光、资源集成、测试 | 3D 模型 / 骨骼 / 动画 / LOD（归 Astra）：甲胄三档外观、建筑模型、河岸/石桥正式模型 |
| 修正 Opus 写的 UI 代码里的 bug 与风格不一致 | 历史事件/关卡新设计（需要用户确认史实边界） |
| 玩家可见文案里的开发术语清理 | 演示视频、AtomGit、报名、互评（用户执行） |

### 0.2 改完必须跑

```text
Godot --headless --path . --quit-after 500 res://tests/test_runner.tscn
Godot --headless --path . --quit-after 1800 res://tests/scene_smoke.tscn
Godot --headless --path . --quit-after 3200 res://tests/combat_rules.tscn
Godot --path . --resolution 1600x900 res://tests/visual_check.tscn
```

交付时在本文件每条后面写 `FIXED（提交号）` 或 `WONTFIX（原因）`，并附新截图。

### 0.3 优先级

- **P0**：玩家一眼能看到的错误 / 自相矛盾，或直接违背用户原话
- **P1**：用户已提过、但只做了一半
- **P2**：风格统一、可读性
- **P3**：大纲与比赛交付缺口（多数需要用户本人执行）

### 0.4 核实工作由你自己做（用户要求）

用户明确要求：**所有“核实类”工作由 DeepSeek 自己完成，不要把核实推回给用户。** 本文里凡是标【待核实】、“需要你确认”“需要你自己看”的条目，按下面流程处理：

1. **先查证据**：读相关代码、跑测试、重新生成截图（`visual_check`），必要时加一条临时断言或打印。
2. **再下结论**，在该条后面写一行核实结果，格式：
   `核实：成立 / 不成立 — 证据：<文件:行号 / 测试输出 / 截图名>`
3. **成立就直接修**；不成立就标 `WONTFIX（核实不成立）` 并写明证据。
4. **只有两类事情才问用户**：
   - 会改变数值或玩法规则的（本文 P1-03 市集初始等级、P1-04 城墙是否改为付费升级）；
   - 用户之前问过、还没回答的设计选择（P1-09 指挥栏高度——用户不回就按文中默认方案做）。
   其他一律自己核实、自己决定，把决定写进交付说明。
5. 本文提到但没能读取的截图（`03c_logging.png`、`11_arrow.png`、`12_city.png`）由你自己打开检查，把发现的问题追加到对应条目。

本文所有条目最终都必须带“核实”或 `FIXED/WONTFIX` 标记，不能留空。

---

## 1. P0 — 直接违背用户要求 / 明显错误

### P0-01 战场仍然像“空地”
- 核实：成立 — 04a/04b 原图地面为整块灰平台、蓝色方块是旧 battlefield_ground 模型叠层；当前已移除该叠层并改为交错夯土/石板、车辙、路沿、拒马与两侧田畦。证据：`scripts/world/fort_builder.gd:176`、`docs/evidence/fixes_20261124/04a_battle_start.png`、`docs/evidence/fixes_20261124/04_battle_hero.png`。
- 状态：FIXED（5b32793） — 地面改为可读的城外官道与田野；截图无含义不明蓝色方块。
- **现象**：`04a_battle_start.png`、`04_battle_hero.png` 里，英雄模式镜头下大半个屏幕是灰蓝色平地，上面散落着蓝色长方块和细线，看起来像调试地面；没有路面纹理、没有路边物、没有纵深。
- **用户原话**：“道路没有向远处无限延伸，现在像是空地”（OWNER_DIRECTIVES §3 第 15 条；§2.7“道路要延伸向远景，不能像一块空地”）。
- **怎么改**：
  1. 去掉或替换战场地面上意义不明的蓝色长方块（若是出兵点/判定区，改成不可见或做成有意义的地面标记）。
  2. 主路做成有路面的体素块（夯土/石板两色交错），两侧加路沿石、车辙、拒马、木桩、草丛，一直延伸到远景雾里。
  3. 战场边缘加阶梯草坡/田埂/树林作为“框”，不要让平面边缘露出来。
- **验收**：英雄模式与战略模式截图里，地面看起来是“城外的官道与田野”，而不是一块灰色平台；画面中没有含义不明的方块。

### P0-02 敌我分不清
- 核实：成立 — 原图战略模式友军/敌军都近深灰；现在单位脚下有阵营色环（我蓝/敌红），头顶有阵营色标，战略模式加粗。证据：`scripts/combat/combat_unit.gd:181`、`scripts/combat/combat_unit.gd:210`、`docs/evidence/fixes_20261124/05_battle_strategy.png`（400px 缩图仍可分红蓝）。
- 状态：FIXED（5b32793）。
- **现象**：`04_battle_hero.png`、`05_battle_strategy.png` 里友军和敌军都是深灰方块人，友军只有头顶一点绿色；战略镜头下完全无法区分阵营。
- **用户要求**：阵营要能一眼区分（OWNER_DIRECTIVES §2.7“建筑/单位必须体素方块；不同建筑要能区分”；Astra 文档第 4.1 节阵营色：我方暖金/米白/青灰，敌方暗红/铁灰/褐黑）。
- **怎么改（代码侧，不建模）**：
  1. 单位脚下加阵营色地面环（我方蓝、敌方红；战略模式下放大或加粗）。
  2. 给敌方模型统一叠加暗红色调（`_tint` / `material_overlay`），给我方叠加米白/青灰色调。
  3. 战略模式下给单位加简易血条或阵营色顶标（gap_register CMB-14 / UIX-08）。
- **验收**：战略模式截图缩到 400 px 宽，仍能分清哪团是我军、哪团是敌军。

### P0-03 战况面板的模式显示与 HUD 矛盾
- 核实：成立 — `open_info()` 先 `GameClock.set_modal_pause(true)`，暂停把 `mode` 改为 `MODAL_PAUSE`，再调用 `is_strategy()` 必然返回假。证据：`scripts/ui/battle_hud.gd:685`、`scripts/core/game_clock.gd:52`。
- 状态：FIXED（5b32793） — 暂停前读取模式；`docs/evidence/fixes_20261124/08_info_panel.png` 已显示“战略 ×0.25”，与右上 HUD 一致。
- **现象**：`08_info_panel.png`：右上 HUD 显示“战略模式 ×0.25”，同时打开的战况面板里写“英雄 ×1.0”。
- **原因推测【待核实】**：`open_info()` 先调用 `GameClock.set_modal_pause(true)`，再用 `GameClock.is_strategy()` 取模式；暂停后 `is_strategy()` 可能返回 false。
- **怎么改**：在设置暂停之前读取模式，或让 `GameClock` 暂停时保留原模式状态。
- **验收**：战略模式下按 Esc，面板显示“战略 ×0.25”。

### P0-04 玩家可见处还有开发口吻 / 解释性文字
- 核实：成立 — 搜索 `生效）|游戏时间|未建设|Lv.0|出兵上限|本关无持续产出|储量余` 原有多处；已清空玩家可见文案。证据：`scripts/ui/battle_hud.gd:532`、`scripts/ui/results.gd:179`、`scripts/prep/city_prep.gd:876`；`rg` 结果为 0（仅路径/音效文件名含 `/s`，非 UI 文本）。
- 状态：FIXED（5b32793） — 删除资源条第三行/储量余/出兵上限；结算改“坚守时长”；seed=0 隐藏编号；城墙升级后立即刷新，不再提示重进场景。
- **用户原话**：“这是个给玩家玩的游戏，不是给我这个开发者看的项目，检查所有是项目而非游戏的地方”（第 14 条）。
- **已发现的位置**：

| 位置 | 现在的文字 | 建议 |
|---|---|---|
| 战斗 HUD 左上资源条第三行 | “本关无持续产出 · 战后结算补给 · 方案 农田/渔港 · 储量 100%” | 删掉这行；需要说明就放进悬停提示 |
| 战斗 HUD 左上资源条第二行 | “储量余 粮 1233 · 材 1453 · 金 660” | 玩家看不懂“储量余”和上方数字的关系；改为悬停提示，或写成“城中余粮 …” |
| 城池顶栏 | “金 400 未建设”、“市集 Lv.0” | 用户说“只做建筑升级，不做建造”；不要出现“未建设 / Lv.0”，见 P1-03 |
| 城门/城墙卷宗 | 切换材质后提示“（重新进入本场景生效）” | 典型开发提示；要么立即刷新城墙模型，要么改为“开战时生效” |
| 战斗 HUD 顶部统计 | “出兵上限 150” | 系统参数，不是玩家信息；删除或只在战况面板里显示为“敌军规模” |
| 结算页 | “出战时长（游戏时间）” | 改为“坚守时长” |
| 结算页 / 战况面板 | “战局编号 0” | seed = 0 时隐藏整行（review 文档已提过，仍未改） |

- **验收**：全局搜索 `生效）`、`游戏时间`、`未建设`、`Lv.0`、`出兵上限`、`本关无持续产出`，玩家可见处为 0。

### P0-05 城池默认镜头没有框住城池
- 核实：成立 — 原镜头偏移 `(34,32,-39)` 使城池偏右下；已改为河岸正面 `(0,28,-43)`、pivot `(0,3,-35)`。证据：`scripts/prep/city_prep.gd:9`、`scripts/prep/city_prep.gd:139`、`docs/evidence/fixes_20261124/03_preparation.png`。
- 状态：FIXED（5b32793） — 城门在上方、河岸贯穿下方，城外只露一条边，城池占画面主体。
- **现象**：`03_preparation.png` 里，左上约三分之一画面是城墙外的大片空战场，城池偏在右下，河只露出右下一角；城墙外还有一排暗色小屋（左上角）。
- **用户要求**：备战的主角是 3D 城池（§2.1）；“城池的下面要靠河”（player_feedback 追加段）。
- **怎么改**：调整 `city_prep.gd` 的 `PIVOT`、相机偏移和 yaw，让城门在画面上方、河在画面下方，整座城占画面 70% 以上；城墙外的战场只露一条边。
- **验收**：`03_preparation.png` 中河岸横贯画面下方，城门在上方，看不到大片城外空地。

### P0-06 城池里建筑头顶的牌子看不清
- 核实：成立 — 原 Label3D `pixel_size=0.0105` 在默认距离约 6px；现在按相机距离缩放匾额与牌底，塔位默认隐藏、悬停/选中显示。证据：`scripts/prep/city_prep.gd:490`、`docs/evidence/fixes_20261124/03_preparation.png`。
- 状态：FIXED（5b32793） — 默认镜头下功能建筑牌可读，塔位牌不再挤在画面里。
- **现象**：`03_preparation.png` 里，除“伐木场”“市集”两块牌子外，其余牌子（兵营、铁匠铺、城门、四个塔位、农渔大院）在默认镜头下只有几像素高，读不出字。
- **怎么改**：牌子大小随相机距离缩放（或改用 `Label3D.fixed_size = true` 加屏幕像素大小）；塔位牌子默认隐藏，只在悬停/选中时显示；重叠时降低远处牌子的透明度。
- **验收**：默认镜头下每块功能建筑牌子的文字高度 ≥ 14 像素且不互相重叠。

---

## 2. P1 — 用户提过、只做了一半

### P1-01 城内建筑落位与新布局需要复核
- 核实：不成立（遗留民居）— `fort_builder.gd` 已无 `house_*.glb` 实际引用；原图左上暗色体是城墙外敌军营地/树石道具，不是城内民居。证据：`scripts/world/fort_builder.gd:402`、`rg "house_"` 仅注释。
- 核实：成立（点击点）— `_add_marker` 与 `_build_city` 的坐标逐项一致：农田/渔港 `(-22,-45.5)`、伐木场 `(24.5,-45)`、市集 `(15.5,-38.5)`、兵营 `(-20,-26.5)`、铁匠铺 `(17,-26.5)`、城门 `(0,-19.2)`。证据：`scripts/prep/city_prep.gd:301`、`scripts/world/fort_builder.gd:439`、`scripts/world/fort_builder.gd:450`。
- 核实：成立（农渔单点）— 农渔大院只有一个 marker。证据：`scripts/prep/city_prep.gd:301`。
- 状态：FIXED（5b32793） — 无需恢复民居；点位已随新镜头复核，悬停光环落在建筑本体。
- **背景**：用户确认“城内取消民居”“农田与渔港合并为一个大院”。Opus 已按 Astra 文档 §3.2.1 改了 `fort_builder.gd` 与 `city_prep.gd` 点击点。
- **由你自己核实【待核实】**：
  1. `03_preparation.png` 左上城墙外那排暗色小屋是什么？如果是遗留民居或旧占位，删除。
  2. 每个点击点（`_add_marker`）的坐标是否落在对应建筑主体上，而不是空地或旗杆（Astra 文档 §3.2.1 说明栏）。
  3. 农渔大院只有一个点击点，位置为 (−22, −45.5)。
- **验收**：逐个悬停建筑，光环和牌子都落在建筑本体上。

### P1-02 资源“开局各收一次”的交互要更像游戏
- 核实：成立（残留调用）— `production_tick()` 仍被旧界面/战斗调用，但实现已是空函数；`rates_by_resource()` 返回 0；UI 无 `/s` 文本。证据：`scripts/economy/economy_service.gd:119`、`scripts/economy/economy_service.gd:210`、`rg "/s"` 只命中路径。
- 状态：FIXED（5b32793） — 三座产能建筑有闪烁“＋粮/材/金 可收”提示；收取后提示消失，顶栏显示 `+248/+67/+29` 等具体数字；截图 `docs/evidence/fixes_20261124/03d_collected.png`。
- **用户原话**：“是我们开局前在每个产能建筑收一次资源，没有随时间增长的资源，是每次打完一关有资源”（第 21 条）。
- **现状**：顶栏写“待收取”，你已经实现了一次性收取、开战前自动收齐、结算页显示下一局补给（`07_results.png` 已有），这部分逻辑是对的。
- **还差**：
  1. 每座产能建筑上要有明显的“可收取”提示（例如牌子旁一个闪烁的粮/材/金图标），收取后图标消失，并播放 Opus 已写好的 `_celebrate()` 反馈。
  2. 收取后顶栏的“待收取”变成具体数字（+N），不要一直挂着“待收取”。
  3. 检查代码里是否还残留每秒产出的显示（`+x/s`、`rates_by_resource()` 的 UI 文本）以及 `Economy.production_tick()` 的调用【待核实】；规则已改，UI 不能再出现“每秒”。
- **验收**：进入备战，三座产能建筑都有可收取提示；收完三座，顶栏显示三项具体数字，没有“待收取”，任何界面都看不到“/s”。

### P1-03 市集“未建设 / Lv.0”与“只升级、不建造”冲突
- 核实：成立 — `Economy.reset_data()` 原市集 `trade=0`，顶栏因此显示“未建设”。证据：`scripts/economy/economy_service.gd:32`、`docs/evidence/fixes_20261124/03_preparation.png`（旧图）。
- 状态：FIXED（5b32793） — 用户选择 A：所有产能建筑开局 Lv.1；市集初始 `trade=1`，顶栏不再出现“未建设/Lv.0”。
- **现象**：`03_preparation.png` 顶栏“金 400 未建设”，市集牌子写“Lv.0”。
- **用户原话**：“不做建造建筑/摆放建筑；只做建筑升级”（§2.1）。
- **怎么改（二选一，倾向 A）**：
  - A. 所有产能建筑开局至少 Lv.1，市集也是。
  - B. 若必须保留 Lv.0，文案改为“尚未开市”，并让 Lv.0→1 看起来是“升级”。
- **需要用户拍板**：A 会改变初始黄金收入（数值规则）。动手前问用户，不要私自改数值。

### P1-04 城墙三级是“外观切换”还是“升级”？
- 核实：成立 — 原城墙三档免费切换且提示“本局外观”，与“等级”和“只升级”冲突。证据：`scripts/prep/city_prep.gd:853`（旧实现）、`docs/handoff/OWNER_DIRECTIVES.md` §2.4。
- 状态：FIXED（5b32793） — 用户选择 B：土→木→石逐级付费（木 180 材/30 金，石 320 材/80 金）；升级立即重建城墙模型；截图 `docs/evidence/fixes_20261124/03e_wall.png`、`docs/evidence/fixes_20261124/03f_wall_upgraded.png`。
- **现状**：城门/城墙卷宗里土/木/石三档可以随时免费切换，提示“本局外观”。
- **用户原话**：“木墙替换土墙成为二级城墙，土墙改为一级，石墙改为最高的三级”（第 18 条）——用户说的是**等级**。
- **问题**：免费随时切换与“等级”含义冲突，也与“只做建筑升级”冲突。
- **需要用户拍板**：城墙是否改为“土 → 木 → 石”逐级付费升级（是否加城防上限）。没确认前只改文案：把“本局外观”改为“城墙等级”，并把“重新进入本场景生效”改为立即刷新模型。

### P1-05 起始敌人数量需要核对
- 核实：成立 — 配置为 ch01 8 / ch02 6 / ch03 4；`WaveDirector` 首帧只放起始敌军并 return；测试新增三章首帧断言。证据：`content/chapters/chapters.json`、`scripts/content/wave_director.gd:17`、`tests/test_runner.gd`；`docs/evidence/fixes_20261124/04a_battle_start.png` 显示敌军 8。
- 状态：FIXED（5b32793）。
- **用户原话**：“削减第二关和第三关的起始敌人数量”；OWNER_DIRECTIVES §2.5 写 ch01 8 / ch02 6 / ch03 4。
- **现象【待核实】**：`04a_battle_start.png`（ch01，seed 20261121）开战约 40 帧时 HUD 显示“敌军 6”。可能只是刷怪时序，也可能 ch01 的 `opening_enemies` 没读到。
- **验收**：在 `combat_rules` 里加断言：三章开战第 1 帧的敌军数分别为 8 / 6 / 4。

### P1-06 单位行走 / 攻击 / 受击动画“合理”
- 核实：部分成立 — 现有代码已有攻击前摇/命中、受击缩放闪白、死亡保留；本轮补 `AnimationPlayer.playback_default_blend_time=0.1`。证据：`scripts/combat/voxel_model.gd:25`、`scripts/combat/combat_unit.gd:322`、`scripts/combat/combat_unit.gd:364`。
- 状态：FIXED（5b32793，代码侧） — 10 秒真人/录屏验收仍缺（本轮未生成视频），不把静态截图冒充动画验收。
- **用户原话**：“把单位的行走和攻击和受击动画做合理，这些才最影响观感”（第 9 条）。
- **现状**：静态截图无法判断；gap_register ART-04 / CMB-06 仍是开放状态。
- **代码侧能做的**：动画混合时间（`AnimationPlayer.playback_default_blend_time` 0.08–0.12）、攻击命中帧与伤害结算对齐（0.12 s 前摇）、受击时短暂后仰 + 闪白、死亡后尸体保留 1–2 秒再淡出。
- **验收**：录一段 10 秒英雄近战 + 友军接战视频，放进 `docs/evidence/`；不滑步、不瞬切、命中时刀已挥到位。

### P1-07 箭矢“像激光”需要复查
- 核实：成立 — 原 `11_arrow.png` 实际是旧结算画面（脚本时序错误），04b 有巨大白色光斑；已修：弓箭塔不再触发枪口闪光，普通命中不再叠加大白光，箭矢模型可读。证据：`scripts/battle/battle_root.gd:1335`、`scripts/battle/battle_root.gd:973`、`docs/evidence/fixes_20261124/11_arrow.png`、`docs/evidence/fixes_20261124/04_battle_hero.png`。
- 状态：FIXED（5b32793） — 11 图为木杆红羽箭；04b 无遮住单位的大白光斑。
- **用户原话**：“你的箭矢做的跟激光似的，修一下”（第 10 条）；§2.7“不要长亮光晕/拖尾/弓的枪口白光球”。
- **现象**：`04_battle_hero.png` 敌群中出现两团巨大的白色光斑（疑似炮口闪光或爆炸叠加辉光），遮住了单位。`11_arrow.png` 本次未能读取，由你自己打开核实。
- **怎么改**：检查 `spawn_muzzle_flash` / `spawn_impact` / 弓箭的发光材质强度；Opus 在城池场景开了 `glow`，确认战斗场景的辉光阈值没有让白色特效过曝。弓箭不得有枪口闪光。
- **验收**：`04_battle_hero.png`、`11_arrow.png` 中没有遮住单位的大白光斑，箭是可读的木杆加箭头。

### P1-08 主将头像字不对
- 核实：成立 — 原头像取武器名首字，腰刀显示“腰”；已映射 腰刀→刀、长枪→枪、弓箭→弓、火铳→铳。证据：`scripts/ui/battle_hud.gd:88`、`scripts/ui/battle_hud.gd:268`、`docs/evidence/fixes_20261124/04a_battle_start.png` 头像为“刀”。
- 状态：FIXED（5b32793）。
- **现象**：HUD 底部主将纹章显示“腰”（取的是武器名“腰刀”的首字）。
- **怎么改**：按武器映射单字：腰刀→刀、长枪→枪、弓箭→弓、火铳→铳；或者用“将”。

### P1-09 底部指挥栏高度（用户尚未回复）
- 核实：成立 — 底部指挥栏约 140px；用户选择保留当前高度。证据：`docs/evidence/fixes_20261124/04a_battle_start.png` 底栏。
- 状态：WONTFIX（用户选择保留约 140px，不压缩）。
- **现状**：底部指挥栏约 140 px，占 1600×900 屏幕底部约 16%（`04a`/`05`）。Opus 问过用户是否压到 110 px，用户还没回答。
- **怎么做**：先问用户；如果用户不回，默认压到约 110 px（技能格 56×56，塔位卡改为单行：名称 + 三个按钮）。

### P1-10 闪避改为 Shift 疾跑（用户 2026-11-24 新要求）
- 状态：FIXED（69f0ac0） — 已删除 `dodge` 输入/动画/冷却/无敌帧；Shift 按住疾跑 ×1.6，攻击动作期间回到 ×1.0；AI 被 3 人包围时后撤疾跑 1 秒。`scripts/`、`content/`、`tests/` 中 `dodge/闪避/KEY_SPACE` 搜索为 0；HUD 技能格显示“疾 / Shift”；截图 `docs/evidence/fixes_20261124/04a_battle_start.png`。
- **用户原话**：“要把闪避换成 shift 疾跑”。
- **默认方案**（用户没有说细节，按这个做；要改数值只改 `balance.json`）：
  1. **按住** Shift 疾跑，松开恢复；移动速度 ×1.6（`balance.hero.sprint_speed_mult = 1.6`）。
  2. 不需要体力条、没有冷却、**没有无敌帧**；疾跑中可以攻击，但攻击动作期间速度回到 ×1.0。
  3. 战略模式下英雄 AI 原来“被 3 名以上敌人包围就自动闪避”，改为“被包围时疾跑后撤 1 秒”。
- **要改的地方（已用搜索找出，全部要改到，不留 Space 闪避的痕迹）**：

| 文件 | 位置 | 改法 |
|---|---|---|
| `scripts/input/input_adapter.gd` | 第 9 行 `"dodge": [KEY_SPACE]`、第 36 行手柄 B | 改为 `"sprint": [KEY_SHIFT]`，手柄改为 L3（左摇杆按下） |
| `scripts/combat/hero_unit.gd` | `dodge_*` 变量、`dodge_state` 信号、`try_dodge()`、第 163 行按键检测、第 197 行 AI 自动闪避 | 删除闪避逻辑与无敌帧；新增 `sprinting` 状态，移动速度乘系数；AI 改为被包围时后撤疾跑 |
| `content/balance.json` | 第 58–60 行 `dodge_distance / dodge_cooldown / dodge_invuln` | 删除，新增 `sprint_speed_mult` |
| `scripts/ui/battle_hud.gd` | `dodge_tile`（“闪 / Space”技能格）、第 582–583 行冷却刷新、第 793 行战况面板键位提示、第 112 行注释 | 技能格改为“疾 / Shift”，按住时高亮、无冷却数字；键位提示改为“Shift 疾跑” |
| `scripts/ui/main_menu.gd` | 第 147 行操作说明 `["Space", "闪避"]` | 改为 `["Shift", "疾跑（按住）"]` |
| `scripts/battle/battle_root.gd` | 第 130 行教程提示文字 | “Space 闪避”改为“Shift 疾跑” |
| `scripts/combat/voxel_model.gd`、`scripts/core/audio_manager.gd` | `dodge` 动画状态、`sfx_dodge` | 不再调用；疾跑沿用 `walk` 动画并提高播放速度（×1.4），不加新动画、不加新音效 |
| `scripts/core/run_context.gd` 等 | `Run.modifier("dodge_cooldown")`、`"dodge_invuln"` | 删除这两个修正项；确认没有卡牌或科技还在写它们 |
| `tests/*` | 任何调用 `try_dodge` / 检查 `dodge_cd` 的测试 | 改为测疾跑：按住时速度 = 基础 × 1.6，攻击时 = 基础，松开恢复 |

- **验收**：全局搜索 `dodge`、`闪避`、`KEY_SPACE` 在 `scripts/`、`content/`、`tests/` 中为 0（音频文件本身可以留着不删）；三项测试通过；截图里技能格显示“疾 Shift”。

### P1-11 接入 Sol 的 ART-003 交付，并为 ART-004 特效留好接口（2026-11-24）
- 状态：FIXED（69f0ac0，资产导入） — 已把 ART-003 50 个 GLB + ART-004 75 个 GLB 及其 `.glb.import` 拷入 `assets/glb/`；城池/单位/主将/塔/城墙/城门/道具已加载；主将按武器选 `hero_with_*`，有 `run` 时疾跑用 `run`；城池截图中兵营、市集、农渔大院、桥、驳岸已是 Sol 模型。
- FIXED（24e54bd）：ART-004 的 `vfx_explosion`、`vfx_burn`、`vfx_revive`、`proj_cannonball` 已接入；`vfx_blast_scorch`/`proj_firepot` 与 LOD1 已导入，LOD1 距离切换仍留待专项。
- **现状**：`deliver_ART003_20261124/` 里有 50 个 GLB（城池 11、守军三档 12、主将 4 身体 + 4 武器、敌人 4、主将 3、塔 12），已通过体素校验，但**还没拷进 `assets/glb/`**；`fort_builder.gd` 已引用 `barracks / market_stall / farm_fishery / bridge / riverbank / logging_camp`，文件不存在，所以游戏里仍是代码方块。
- **怎么做**：
  1. 把交付包 `assets/glb/**` 拷进项目同名目录（覆盖旧版，连同 `.glb.import`）；`art_source/` 合并到项目 `art_source/`。
  2. 按交付 README §2 核对落位、§3 自发光登记（加 OmniLight3D）、§4 匾额挂点（Label3D 对齐）。
  3. 主将按武器选身体模型：sword→`hero.glb`、spear→`hero_with_spear.glb`、bow→`hero_with_bow.glb`、firelance→`hero_with_firelance.glb`（README §7 表）。
  4. 行走播放倍率 = 实际水平速度 ÷ 素材标称速度（长矛 3.2、刀盾 3.0、弓手 2.9、火枪 2.6 m/s）。
  5. **为 ART-004 留接口**（文件不存在时回退现有效果）：
     - `battle_root.explode()`（卡牌 v2 的统一爆炸）里，若 `vfx_explosion.glb` 存在则实例化并按半径缩放、播 `play`，保留现有地面圆环作范围提示；
     - `CombatUnit`：`burn_until > now` 时挂 `vfx_burn.glb` 播 `idle`，结束播 `end` 后删除；灼烧中的单位在没有该文件时至少叠加旗红色调；
     - 疾跑：主将模型有 `run` 动画就用 `run`，否则 `walk` ×1.4。
- **验收**：城池截图里兵营、市集、农渔大院、石桥、驳岸都是 Sol 的模型；四种武器主将各一张截图；`tests` 全过。

### P1-12 防御塔双路线、经济与城池继承（2026-11-24 追加需求）
- **状态：FIXED（69f0ac0）**
- 防御塔：防御土/木/石 × 攻击投矛/弩箭/大炮；低级升级不需要黄金，石防和大炮再追加黄金。投矛塔复用 `hero_spear` 作投掷物；Sol 暂无专用投矛塔 GLB，暂用塔顶枪矛架占位。
- 建筑交互：去掉建筑上方可点击小图标；名称标签常态显示，鼠标悬停时以建筑包围盒发光边提示；产能标签直接显示“可收/+N”。
- 城池继承：第二关开局重置基础版；第二关内的产业/城墙/塔升级写入 `Meta.city_progress`；第三关继承；未升级则第三关仍基础版。
- 特效：爆炸/灼烧/复活/炮弹使用 ART-004 GLB；证据：`scripts/battle/battle_root.gd`、`scripts/combat/projectile.gd`、`scripts/combat/combat_unit.gd`。
- 经济：单位只消耗食物+黄金且食物>黄金；单位不含建材；建筑升级只消耗建材（石墙/石防/大炮额外黄金）。证据：`scripts/core/run_context.gd`、`scripts/core/meta_progress.gd`、`scripts/prep/city_prep.gd`、`scripts/combat/hero_unit.gd`、`tests/test_runner.gd`、`.screenshots/03a_hover.png`、`.screenshots/03g_tower.png`。

---

## 3. P2 — 风格统一与可读性（用户要求“参考帝国时代 4 重设计”）

> 规范在 `docs/ui_style_guide.md`：深海军蓝面板、冷钢蓝细描边、金色只做点缀、主按钮王旗蓝、圆角 ≤ 2 px、纸面只给史料。新代码只能用 `UIKit` 的 token 和组件。

### P2-01 三个页面背景仍是暖棕色
- 状态：FIXED（5b32793） — 章节/科技树/结算背景改为深蓝底、低透明度冷光；证据：`docs/evidence/fixes_20261124/02_chapters.png`、`docs/evidence/fixes_20261124/02b_tech_tree.png`、`docs/evidence/fixes_20261124/07_results.png`。
- **现象**：`07_results.png` 背景是大片暖棕色光晕加金色水印；章节页底部也是暖棕色渐变；科技树背景是暖色圆环。
- **位置**：`results.gd` 里的 `ResultBackdrop`、`chapter_select.gd` 里的 `ChapterBackdrop`、`tech_tree.gd` 里的 `TechBackdrop`。
- **怎么改**：改为深蓝底；胜利时用金色细光晕，失败时用暗红细光晕，透明度降到现在的一半以下。

### P2-02 主菜单描述文字断行难看
- 状态：FIXED（5b32793） — 主菜单描述去掉手写换行，宽度 560，自然换行；证据：`scripts/ui/main_menu.gd:51`、`docs/evidence/fixes_20261124/01_main_menu.png`。
- **现象**：`01_main_menu.png` 描述里的“英雄”被断成“英”和“雄”两行。
- **怎么改**：`main_menu.gd` 去掉描述里手写的 `\n`，宽度改为 560 左右，让它自然换行；或者拆成两句短文案。

### P2-03 章节卡“战局编号”输入框被截断
- 状态：FIXED（5b32793） — 占位改为“战局编号”，完整说明放 tooltip；证据：`scripts/ui/chapter_select.gd:184`、`docs/evidence/fixes_20261124/02_chapters.png`。
- **现象**：`02_chapters.png` 中输入框占位文字显示成“战局编号（可留”。
- **怎么改**：占位文字改短（“战局编号”），完整说明放进悬停提示；或者把输入框收进“▸ 高级”折叠区，大多数玩家用不到。

### P2-04 页面里仍有手写颜色
- 状态：WONTFIX（本轮不做全量换色） — 仍有 80+ 处手写 `Color(...)`；这是风格 token 清理，不影响玩家可见功能，且大面积改动容易破坏 Opus 现有层次，留待专门样式清理。
- **现状**：Opus 批量换算了 73 处，但 `city_prep.gd`、`battle_hud.gd`、`results.gd` 等文件里仍有大量手写 `Color(...)`。
- **怎么改**：面板底色和描边一律用 `UIKit.COL_*` / `frame_panel()`；功能色（敌红、我蓝、生命绿）也收进 `UIKit` 常量。
- **验收**：`rg "styled_panel\(Color\(|style\(Color\(0\.0[0-9]"` 只出现在 `ui_kit.gd` 里。

### P2-05 战略模式整体发灰
- 状态：FIXED（5b32793） — 战略模式 fog 降到基础 6%、提高环境光/饱和度并改冷蓝雾色；证据：`scripts/battle/battle_root.gd:545`、`docs/evidence/fixes_20261124/05_battle_strategy.png`。
- **现象**：`05_battle_strategy.png` 雾太重，整张图被罩成青灰色，单位、城墙、树的对比度都很低。
- **怎么改**：战略镜头单独降低雾密度、提高饱和度，或者切换到战略模式时淡出雾。

### P2-06 其余小项
- 状态：FIXED（5b32793，换一批样式/结算累计点） — reroll 改 ghost 次级按钮；visual_check 调 `Meta.grant_battle_result`，结算不再同时显示 +55 和累计 0；证据：`scripts/ui/battle_hud.gd:436`、`tests/visual_check.gd:219`、`docs/evidence/fixes_20261124/07_results.png`。科技树单行分支空白：WONTFIX（保留空画布，不影响功能）。
- 强化三选一里的“换一批”按钮仍是普通按钮样式，与卡片风格不搭（`06_upgrade_picker.png`）；改为 `ghost_button` 或次级按钮加金色描边。
- 结算页 QA 截图里“累计发展点 0 ｜ 最佳评分 0%”与“+55”同时出现【待核实】：真实流程里 `Meta.grant_battle_result` 在进入结算前调用，应该没问题；如果 visual_check 绕过了这一步，在 visual_check 里补调用，避免误导验收。
- 科技树中央画布在经济、城防等只有一行节点的分支里大面积空白；可以把节点卡放大，或在画布下方加该分支的说明插图。

---

## 4. P3 — 大纲与比赛交付缺口（摘自 gap_register，供排期）

> 这些大多不是“bug”，而是交付缺口。带 ★ 的需要用户本人执行。

| ID | 缺口 | 状态 |
|---|---|---|
| DEL-01 ★ | AtomGit 仓库推送 + 固定 commit | 未做 |
| DEL-02/03 ★ | ≤ 5 分钟演示视频 + B 站发布 | 未做 |
| DEL-04 | 封面、正式名称、100 字简介 | 未做 |
| DEL-05/06 ★ | 报名、提交、互评 | 未做 |
| DEL-08 / QA-04 | 干净 Windows 安装测试记录 | 未做 |
| QA-01 | 3 名真人首局试玩记录 | 未做 |
| QA-02 | 英雄/战略切换与箭矢的对比录屏 | 未做 |
| CNT-01/02 | 3 章共用同一张地图、只有数值差异 | 部分（ch02 降雨、ch03 阴风） |
| HIS-07 / 大纲 56 | 章节内事件叙事只有少量里程碑 toast | 部分 |
| CMB-01/02/03 | 单位互穿、投射物穿透塔/房屋/道具、无避障 | 未做 |
| PERF-01 | 弹体/碎片/伤害数字无对象池，300 人有刷怪尖峰 | 未做 |
| DOC-01 | `GDD.md`、`outline_audit.md` 与现状不同步（例如仍写科技 12 节点 / 4 分支，实际是 24 节点 / 5 分支） | 需更新 |

> **P3 交付缺口状态**：DEL-01/02/03/04/05/06、QA-01/02、DOC-01 均为外部交付或后续排期，本轮未动代码，统一 WONTFIX（需用户/后续专项）。

---

## 5. 不要做的事（防止返工）

- 不要把城池经营改回文字表格；不要加“建造 / 摆放建筑”。
- 不要恢复民居，不要把农田和渔港拆开。
- 不要让玩家手动切换人海/精兵或民兵/士兵/精英。
- 不要恢复资源随时间增长，也不要让资源可以反复点击采集。
- 不要恢复小兵近战音效、高频的塔/UI 音效。
- 不要用屏幕马赛克或街机滤镜冒充像素 3D；箭矢不要做成激光。
- 不要自己建模，也不要把模型问题推给 Astra 以外的人；需要的模型写进 `astra_voxel_assets.md`。
- 不要把 UI 改回纸墨/朱砂/楷体风格；新 UI 走 `docs/ui_style_guide.md`。
- 不要改锁定规则：有限资源、共享城防、主动开战、战略模式 25%、战中不补兵、70/30 评分、ch01 剧情杀教程关。
- 涉及数值或规则的改动（P1-03、P1-04）先问用户。

---

## 6. 建议修复顺序

0. 先把全部【待核实】条目按 §0.4 核实一遍，写上核实结果，再开始修。
1. P0-03（模式显示矛盾）、P0-04（开发术语）——改动小、立竿见影。
2. P0-05、P0-06（城池镜头与牌子）——玩家进入备战第一眼。
3. P0-01、P0-02（战场空地、敌我区分）——战斗第一眼。
4. P1-02（收取提示）、P1-07（白光与箭矢）、P1-08、P1-05、P1-10（Shift 疾跑）、P1-11（接入 ART-003 美术）。
5. 问用户：P1-03、P1-04、P1-09。
6. P2 风格统一。
7. 跑全部测试，重拍截图，更新本文件的 FIXED 标记，并更新 `GDD.md` / `outline_audit.md`。
