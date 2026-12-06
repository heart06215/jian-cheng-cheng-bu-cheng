# 技术设计（TECH v0.1）

> 对应实现：Godot 4.7.2 + GDScript；首版目标 Windows 10/11。
> 需求基线：`requests/开发大纲.md`（70 项锁定决策）。本文只描述**已实现**内容；未实现项见 §9。
> 若本文与大纲冲突，以大纲为准，并在此登记冲突与处理。

---

## 1. 运行方式

```text
autoload: GameClock / Content / Meta / Run / Economy / InputAdapter / Flow
主场景:   scenes/menus/main_menu.tscn
```

状态机（`scripts/core/game_flow.gd`）：

```text
MAIN_MENU → CHAPTER_SELECT → PREPARATION → COMBAT → RESULTS → META(主菜单) → ...
```

- 切场景统一走 `Flow`；`Run` 保存单局上下文（章节、seed、阵容、塔型、武器、局内倍率）。
- `Economy` 是跨准备/战斗的同一个账本；战前采尽的储量不会在战中重新出现。
- 启动默认无边框窗口铺满当前屏幕（`Meta.borderless`）；英雄模式鼠标使用 `MOUSE_MODE_CONFINED_HIDDEN`，避免移出窗口后瞄准失效。
- UI 字体：正文 `assets/fonts/NotoSansCJKsc-Regular.otf`、标题 `NotoSerifCJKsc-Bold.otf`、剧情 `LXGWWenKai-Medium.ttf`（均为 SIL OFL），不再依赖系统字体；用 `scripts_tooling/subset_fonts.py` 按游戏文本生成子集，当前三套合计约 2.4 MB。

## 2. 时间系统（硬约束）

| 状态 | GameClock.scale | 影响 |
|---|---|---|
| 英雄模式 | 1.0 | 移动、攻击、生产、倒计时 |
| 战略模式 | 0.25 | 同上，全部同步减速（含战役倒计时） |
| 三选一弹窗 | 0.0 | 全部游戏系统暂停；UI 仍响应点击 |

实现要点：

- 所有战斗节点用 `GameClock.game_delta(delta)` 推进；单位移动把速度乘以 `GameClock.time_scale()`，再由物理帧积分。
- 禁止任何系统读取 `Time.get_ticks_msec()` 做战斗计时。
- 镜头过渡使用真实 `delta`（手感），不参与游戏计时。
- 暂停不依赖 `get_tree().paused`，避免 UI 一起冻结。

## 3. 资源与经济

- `Economy.stock`：当前可用；`Economy.reserves`：本局剩余可采上限。
- 产出：`actual = min(remaining_reserve, rate × level × season × policy × (1+yield) × dt)`。
- `Economy.try_spend()` 是唯一扣资源入口；失败返回 `false` 且不扣。
- 战利品只来自 `enemies.json` 标 `special` 的单位，自动入库，与击杀者无关。
- 产业升级成本：`base_cost × (1 + 0.7 × 当前等级)`，上限 5 级。
- 局外发展点数按比例提高起始资源与储量（上限 60 点计入）。

## 4. 城防与塔

- `DefenseService`：`max_hp / hp / repair_ratio / repair_cost / regen_per_sec / damage_multiplier`。
- 城墙血量按旧值三分之一：ch01 12000、ch02 15333、ch03 17333；`balance.wall.max_hp` 同步为 14000。
- 城墙档位兑现耐久：`balance.wall.tier_hp_bonus` 土 0% / 木 +12% / 石 +30%，与防御塔建材加成、卡牌/科技 `wall_max_hp` 相加后乘章节基础耐久；城墙升级跨关继承。
- 防御塔建材升级同时加固共享城墙：每座木塔 +2%、石塔 +4% 城防上限。
- 上限提升时当前耐久同步补足新增差额（不是只保持百分比）；城破后不再因上限变化回血。
- 城墙与城门共用一条 HP（视觉局部受损不产生第二条生命值）。
- 修复：无冷却、固定比例（默认 25%）、固定高昂成本；不递增、不递减。
- 被动回血：默认 0；只有解锁科技后 `set_regen()` 才会生效；25% 模式下同步变慢；HP 归零后不能复活。
- 施工期间：所有塔中只要有一座在施工，`damage_multiplier = 1.5`（城墙显著减防），施工塔停火。
- 塔型改造：战中付费 + 8 秒游戏时间施工；完成前保持旧塔型停火。

## 5. 单位与战斗

继承链：

```text
CharacterBody3D
 └─ CombatUnit          通用生命/攻击/朝向/分离/死亡
     ├─ AllyUnit        自动寻敌，不区分敌人类型
     ├─ EnemyUnit       优先友军 → 城防；英雄近身/攻击后吸引附近仇恨
     │   └─ BossUnit    冲锋 + 召唤
     └─ HeroUnit        手动输入 / 战略模式规则 AI / 短按闪避 / 长按疾跑 / 技能 / 复活
```

伤害唯一入口 `Battlefield.apply_damage(source, target, amount)`：

1. 目标已死或战斗结束则忽略；
2. 英雄造成伤害时刷新 `hero_aggro_until`；
3. `target.receive_damage()`；
4. 目标死亡后进行击杀计数、战利品、Boss 判定、英雄死亡回调（只执行一次）。

AOE 伤害使用快照遍历，避免边遍历边删除。

近战命中距离严格等于武器标称距离，和刀光/枪风/苗刀刀风的实际半径一致；不再额外按体型半径外扩。鼠标坐标先夹到视口内再投影，配合无边框窗口与 `CONFINED_HIDDEN` 指针，保证攻击方向稳定。

### 仇恨规则

- 敌人每 0.35–0.6 秒重选目标。
- 英雄在 6.5 m 内 → 附近敌人可转火英雄；英雄攻击后 4 秒内，11 m 内敌人可转火；贴脸友军仍优先（距离优势 0.3 m）。
- 所有普通敌军都以城门为唯一攻墙目标（`wall_runner=true`，`wall_point=城门中心`），默认绕过英雄/友军直扑城门；被英雄/友军攻击或贴脸 5 米内时短暂反击 3 秒。Boss 仍使用独立索敌 AI。
- 普通敌军仍优先攻击存活单位；没有存活防守者时全体转向城墙。

### 友军

- 主要靠战前招募；战中兵营不开放，但「义兵补阵」卡可立即补 3 名随机兵种（临时超编上限 `capacity + 6`）。
- 出击：从城门前生成，走到各自锚点；近战锚点在前（Z 更大），远程在后。
- 兵种路线：`horde`（造价 ×0.62、生命 ×0.78、伤害 ×0.8）或 `elite`（×1.55 / ×1.5 / ×1.38）。
- 友军倒地后不移除，14 秒后在城门前复活；HUD 显示存活/总数；倒地期间不计入防守者。
- 兵营支持“撤回 1 / 全部撤回”，按 `Run.recruit_ledger` 的购买时单价退款；开战后禁用。
- 战中强化只改现存单位属性，不改变路线。

## 6. 敌潮、Boss、强化

- `WaveDirector`：开战 0.4 s 后先来 8 个，随后刷新间隔 0.55 → 0.18 秒、每批 2 → 7 个；活体上限 150（`balance.enemy_alive_cap`）。
- 敌人属性随进度成长：生命 `×(1+0.5p)`、伤害 `×(1+0.22p)`。
- `BossDirector`：预设随机一名主将；`kills ≥ 阈值` 或 `battle_time ≥ 保底时间` 时刷新，且仅一次；Boss 出现后普通敌潮继续。
- 胜负：Boss 死亡 → 斩将胜；计时结束且城防 > 0 → 坚守胜；城防归零 → 失败（同帧按城防优先）。
- 战场边界：`ARENA_X=44.2`、`ARENA_Z_MIN=-18`、`ARENA_Z_MAX=59.8`；左右各扩 30%，Z 向远程扩 30%；城墙正面宽度同步扩到 ±44.2，并补两侧翼墙。所有单位、击退、冲刺与敌方出生点统一夹取。
- 无尽守城位于关卡选择页的无尽模式入口，可直接挑战。`content/endless/endless.json` 配置前 10 分钟敌潮密度和全局数值成长，10 分钟后敌军数值继续提升。敌将首轮 60 秒登场，按种子确定的顺序循环，击退后的间隔从 45 秒缩至最低 18 秒。轮次同时提高敌将生命、普攻、技能伤害和韧性。城防归零后结算，单局功勋封顶 60，独立记录无尽战绩。
- Boss 视线：所有锁定技能要求目标在射程内且 `has_line_of_sight()`；无合法目标时 Boss 向城门移动/攻墙，不隔墙放大招。
- 卡牌来源：战前宗祠三选一（从全部符合条件的战斗卡中抽取）、章节配置的开场/半程批次、Boss 掉卡；**击杀数不再触发卡牌**（2026-11-28 删除）。强化效果累加到 `Run.modifiers`，现存友军/英雄立即刷新属性。
- 随机可复现：`Run.seed_value` + 标签哈希（`Run.rng_tag()`）分别驱动产业储量、敌潮、Boss、强化。

## 7. 评分与存档

- `base_score = 0.7 × clamp(kills / kill_reference) + 0.3 × clamp(wall_hp / wall_max)`。
- 发展点：`round(growth_base × score + (胜利 ? victory_bonus : 0))`。
- 武库成本：26 节点总成本 595（全部减半）；教程临时科技 9 个；章节首通 +30 功勋；三章打完完成度约 61%–66%，目标 6–8 局点满。
- 余资折算：粮 10:1、材 10:1、金 5:1，单局封顶 40；失败 ×0.6；结算页滚动显示，武库可带 `Flow.pending_next_chapter` 直接继续下一关。
- 胜利/失败都写一次成绩；`Meta.grant_battle_result()` 只由结算流程调用一次。
- 存档：`user://meta_progress.json`，含 `version` 与安全默认值。

## 8. 内容与资产接口

- 所有数值在 `content/**/*.json`；代码只通过 `Content` 读取。
- 单位/敌人/塔/Boss/英雄的模型路径为 JSON 字段 `model_path`；`VoxelModel` 加载失败时静默回退灰盒。
- 动画名：`idle / walk / attack / hit / death`；主将额外 `attack_1 / attack_2 / attack_3 / dash / skill`，弓额外 `draw / draw_hold / release`；Boss 额外 `skill_a / skill_b`，以及各自的 `charge_windup / charge_run / slam_windup / slam_impact / volley_windup / volley_release / poison_cast / cannon_windup / cannon_fire / summon`；塔 `idle / fire`。
- 动作锁包含 `attack / attack_1 / attack_2 / attack_3 / dash / hit / skill / skill_a / skill_b / draw / draw_hold / release` 与 Boss 机制动作；英雄攻击后 0.45 秒内 `_animate_walk` 不再用 idle/walk 覆盖，避免“只有特效没有动作”。
- 技能伤害时机：伤害不再按下技能键立即结算，而是按 `animation_timing.json` 的命中帧排队（盾刀/长枪第 5 帧、弓第 11 帧、火铳第 6 帧、苗刀第 7 帧，30 FPS）。起手先扣冷却并播放特效，命中帧统一结算伤害、牵引、破甲与镜头震动；回归见 `tests/combat_rules.gd::_test_skill_hit_timing`。
- 破阵突刺：起手留在原地，命中帧才位移到突刺终点并结算伤害；冲锋特效按实际突刺距离沿 +Z 缩放。英雄死亡时清空未结算技能，战斗结束后不再补出伤害。
- 普攻命中帧：普通三段也按 `animation_timing.json` 排队结算（盾刀 4/5/5、长枪 4/5/7、苗刀 4/4/6，30 FPS），并按 1.45 倍播放速度折算延迟。盾刀第二段是盾击：1.15 推力、1.5 削韧倍率、0.6 秒 50% 减速。
- 动画速度跟随 `GameClock`：战略模式 0.25、弹窗 0；攻击/受击/技能有动作锁，不会被行走动画立即覆盖。
- 表现层：主将冲锋地面预警带、技能范围圈、城墙受击/英雄倒地镜头震动；战略模式显示塔射程圈与兵力统计。
- Boss 预警：五款 `vfx_boss_telegraph_*.glb` 接入 `delayed_aoe()` / `show_charge_warning()`；圆形按 1 m 归一化半径缩放，冲锋直道宽 2r、长=冲刺距离+2r。命中判定使用同一半径（圆心/线段距离），预警不受 `reduced_vfx` 裁剪。冲锋预警用 `assets/glb/vfx/charge_warning.gdshader` 按真实扫掠线段裁成圆头胶囊，箭头与伤害同起点/同长度/同半径；美术模型和程序化 BoxMesh 共用同一 shader。
- Boss 冲锋扫掠：每个物理帧按“上一采样点 → 当前位置”结算，结束时补扫最后一段，避免直道末端漏判；同一次冲锋用 `_charge_hit_ids` 让每个单位只扣一次血，原地卡住或线段重叠不会重复伤害。回归见 `tests/combat_rules.gd::_test_aoe_edges` / `_test_boss_telegraphs`。
- 盾刀格挡：按住右键/Q，正面约 120° 内伤害 ×0.65，举盾移速 ×0.6；格挡命中播放 `vfx_shield_block.glb`，HUD 显示“格挡中”。
- 伤害统计：`BattleRoot.damage_stats` 按英雄/友军/防御塔/其他累计，结算页显示数值与占比。
- 辅助流派：战旗/治疗光环按“英雄 9 米内”逐帧生效；火油罐为 `R` 键副技能。
- 卡牌与图鉴：`content/upgrades/upgrades.json` 当前 66 张、`content/evolutions/evolutions.json` 8 条；`content/historical_codex/codex.json` 24 条（史实条目带来源，玩法条目标 `is_fictional`）。
- 章节事件：ch01 使用 `prep_cards=2`、`opening_card_batch=1`、`mid_card_batch=1`；ch02/03 用 `prep_cards=3`、`mid_card_batch=1` + Boss 卡，`boss_kill_no_end` 让柳龙光可击杀但不提前结束，撑到 180 秒撤离即胜利；ch02 `flank_event_at` 触发水门侧袭；ch03 `last_stand_at` 触发背水一战。
- 章节敌潮：`chapters.json` 的 `enemy_pool` 限定每章可刷敌人；ch01 不刷攻城槌，ch02 含精锐，ch03 含攻城槌。
- 远景人群：`FarHorde` 用 MultiMesh 渲染 320 个纯视觉士兵，不参与战斗；更新频率按画质 0.24/0.36 秒分档。
- 伤害数字：固定 48 个 `Label3D` 池循环复用，避免密集命中反复分配节点。
- 过场对话：`show_cutscene` 用字典持有 finish/advance 回调，避免 lambda 捕获空 Callable；继续/跳过在同一入口收尾。过场改为手动“继续”，不再自动跳场景；`advance` 对 220ms 内的重复触发去重，避免点击+触摸/键位同帧触发跳过两张。
- 界面字体：`UIKit.font()` / `title_font()` / `flavor_font()` 分别读取 Noto Sans、Noto Serif Bold、霞鹜文楷；`project.godot` 的 `gui/theme/custom_font` 设正文字体。
- 界面皮肤：`UIKit.skin_or()` / `icon_texture()` 优先读取 `assets/ui/skin/*.png` 与 `assets/ui/icons/**`（ART-012），缺失时回退 `AoeFrame` 程序绘制。
- 场景/叙事美术：`FortBuilder` 按章节切换 ch01 木栅营寨（`palisade`/`camp_gate`/`straw_hut`）与石堡；战场优先用 SOL-GS-01 的 9 类 8 m 地面模块按 `content/ground_layout.json` 拼 110 格，缺失时回退 `battlefield_ground_v2` + `landing_shore`。章节选择、战役纪事、结算、过场、永昌志分别在 `assets/ui/chapters|results|cutscene|codex/` 按 id 自动取图，文件缺失时回退旧程序绘制。
- 单位光圈/血条：友军/敌军/英雄脚底光圈由 `BattleRoot` 的单个 `MultiMeshInstance3D` 绘制；头顶血条底槽与友/敌填充各一个 MultiMesh，按相机朝向逐实例定位。单位自身不再创建脚圈和血条 MeshInstance。
- 随机昼夜：`Run.start()` 用 `time_of_day` 种子标签固定选出 `day/dusk/night`；`scripts/world/lighting_preset.gd` 提供天空、太阳、补光、雾、曝光与 glow 参数，备战与决战场共用 `Run.time_of_day`，同一随机种子可复现。
- 战略号令：`BattleRoot.use_ally_order()` 提供固守/突击/回防，持续 8 秒、冷却 18 秒；`AllyUnit.think()` 按号令切换目标范围、追击或回城；HUD 仅在战略模式显示三个号令按钮。
- 性能基准：`tests/benchmark.tscn` + `docs/qa/performance_results.md`。
- 完整规范：`docs/contracts/asset_contract.md`。

## 9. 已知缺口 / 未实现（与比赛排期对应）

| 项 | 状态 | 说明 |
|---|---|---|
| 正式体素美术 | ART-002~014 + SOL-GS 已接入 | Blender/Sol 交付；独立 Boss、五种主将武器、拉弓/长枪三段/盾刀格挡、地面模块、技能图标与技能特效、ch01 营寨与界面/叙事插画均已完成 |
| 音效/音乐 | 已实现 | 14 个 CC0 音效 + 10 首 ACE-Step 1.5 音乐；`AudioManager` 按界面/关卡切曲并淡入淡出；测试退出已显式释放播放器 |
| 备战/章节 UI | 已实现 | 章节选择一屏显示；主武器五列对齐；塔位单击切正面镜头；产能建筑卷宗贴底；宗祠只出战斗卡 |
| 第二/三章内容 | 已开放 | 共用地图，季节/资源/难度/事件不同；ch02 水门侧袭、ch03 背水一战 |
| 天灾预警与抉择 | 已实现 | `content/events/events.json` + 备战期预警弹窗；防灾/硬扛影响库存、储量、产业倍率 |
| 局外科技树界面 | 已实现 | `content/tech/tech.json` 26 节点 + `scripts/ui/tech_tree.gd`；开局由 `Flow.apply_run_bonuses()` 应用 |
| 被动回血科技 | 已接入 | `def_regen` 科技 → `Run.regen_unlocked` → `DefenseService.set_regen()` |
| 存档迁移 | 已实现 | `Meta.SAVE_VERSION=2`；旧档自动补齐城池/补给/塔型并回退非法画质/分辨率 |
| 自动画质 | 已实现 | 设置可选“自动”；每 2 秒采样，低于 50 帧降档，连续 6 秒高于 72 帧恢复 |
| 色盲友好 | 已实现 | 我方蓝、敌方橙，可在设置切换 |
| 界面缩放/键位重绑 | 已实现 | `Meta.ui_scale` 100/115/130%；`Meta.keybinds` 覆盖移动/技能/副技能/战略键，`InputAdapter.reload_bindings()` 即时生效 |
| 窗口分辨率 | 已实现 | `Meta.RESOLUTION_MODES` 六档（1280×720～3840×2160，含 1366×768）；选择后切窗口模式并居中，超出屏幕时按屏幕尺寸裁剪；与全屏/无边框互斥 |
| Windows 发行包 | 已打包 | `--export-release "Windows Desktop"` 生成单文件 `builds/windows/建城成不成.exe`；v0.3.5 三平台包已包含该 exe |
| 手机适配 | 已打包/已复测 | Android 与 Dora Debug APK 可安装；已在 MuMu 模拟器完成菜单→章节→备战→战斗复测（低画质 ARM64 转译约 50–60 FPS）；Release 仍需发布 keystore |

## 10. 测试

| 命令 | 覆盖 |
|---|---|
| `--headless --path . --quit-after 700 res://tests/test_runner.tscn` | 532 项逻辑断言：内容、产业、有限储量、城防、评分、路线、时钟、科技、卡牌、城池继承、存档迁移/回滚 |
| `--headless --path . --quit-after 2400 res://tests/endless_rules.tscn` | 无尽规则回归：敌潮成长、敌将轮换、后期数值、城破结束、功勋封顶、战役统计隔离 |
| `--headless --path . --quit-after 2600 res://tests/scene_smoke.tscn` | 101 项场景断言：准备界面、招募/路线/塔型、战斗部署、修复、施工、强化、战略模式、章节事件、伤害池、结算 |
| `--headless --path . --quit-after 4000 res://tests/combat_rules.tscn` | 94 项战斗规则：弹道/穿透/暂停/AI/卡池/活体预算/同帧裁决/零友军与零资源边界 |
| `--headless --path . --quit-after 5000 res://scenes/battle/battle.tscn --smoke` | 完整战斗→结算冒烟；自动选卡、自动复活 |
| `--path . res://tests/visual_check.tscn` | 六个界面截图，供人工检查布局 |

本地一键回归：`powershell -ExecutionPolicy Bypass -File scripts_tooling/run_tests.ps1`。

修改规则/数值后必须同时更新测试断言。

## 10.1 缺口与未完成项

完整清单见 `docs/qa/gap_register.md`；本文 §9 只是“功能是否存在”，不代表质量与赛事证据已完成。

## 11. 性能策略（已验证部分）

- 友军/敌人只与静态层碰撞（`mask=1`），同队之间用轻量分离力避免卡死；分离力上限 1.35 m/s，低于移动速度，防止人堆互相顶住。
- 城垛使用 `MultiMeshInstance3D`；其余灰盒为共享材质。
- 伤害数字固定池、远景人群降频、`projectile_limit` 并发上限、自动画质降档。
- 目标：150 个真实敌人 + 4 塔 + 36 友军稳定 60 FPS；历史实测见 `docs/qa/performance_results.md`。本轮新增结构优化未重跑基准，提交前需在窗口环境复测。

## 11.1 手机端底层与 UI 适配（2026-11-30）

- 平台识别：`Platform` 自动单例；Android/iOS 或 `--mobile` 时启用移动层，桌面保持键鼠。
- 显示：横屏、`stretch/aspect=expand`、安全区内缩、默认 1.0× UI（设置可调）；Android 覆盖渲染后端为 `gl_compatibility`，并启用 ETC2/ASTC 导入。
- 战斗输入：左下透明虚拟摇杆写 `HeroUnit.touch_move`；右下弧形按钮（攻击、技能、闪避、火油、格挡、疾跑开关、战略）直接调用主将/战场接口；按钮采用深色半透明圆形 + 单字图标 + 冷却数字。触屏 Y 轴向上为正（与 WASD 一致），12% 死区 + 1.35 次幂响应曲线，200×200 摇杆区域、半径 80；英雄侧对摇杆输出做一阶平滑，避免触摸采样跳变。
- 决战 HUD：隐藏塔位卡、塔位名称/状态 3D 标签与空塔基；底部指挥栏收窄到左侧主将/技能区，右侧留给触摸按钮。
- 自动瞄准：移动端 `_update_aim()` 锁定射程内最近敌人，无敌人时朝移动/当前朝向；蓄力弓仍按按住/松开触发。
- 备战：3D 城池增加 `InputEventScreenTouch` 点选；菜单、章节、卡牌、武库沿用 Godot Control 的触摸事件。新手招募教学用 `Run.total_units() >= 18` 判断，撤回兵力会取消勾选。
- 短屏/安全区：章节卡在高度 ≤760 或宽高比 ≥2 时压缩横幅/描述/目标行；设置/图鉴/操作指南等长面板使用可滚动 `modal_frame`；桌面窗口选项在手机端隐藏。
- 导出：`export_presets.cfg` 含 Android preset；Debug APK 可直接安装，Release 需要用户自己的发布 keystore。Android/Dora 启动图标使用 `assets/ui/android/icon_192.png`、`icon_432_foreground.png`、`icon_432_background.png`（游戏城门图标）；Windows 导出文件名固定为 `建城成不成.exe`。
- 画质自动检测（2026-12-02）：启动时按 CPU 核心、物理内存、GPU 名称和屏幕像素选择 `low / medium / high`；设置页可手动固定或“重新检测硬件”。掌机固定低画质，桌面默认高画质。
- 三档不改变手机分辨率：统一 1440×810（物理屏 ≤1366 宽时 1280×720），切换档位不会让文字/构图忽大忽小。
- 三档差异：低档关阴影/辉光/SSAO/MSAA；中档开辉光、关阴影/SSAO/MSAA；高档开阴影/辉光/SSAO（手机高档仍关 MSAA）。低/中档用 1 个 MultiMesh 接触阴影保住角色“脚踩地面”的观感，高档用真实方向光阴影。
- 为缩小档位观感差：远景人群三档都保留；雨粒子 120/140/160；VFX 8/9/10、伤害数字 4/6/12；LOD 38/45/52 m。
- 移动端同屏敌军上限：低 20、中 32、高保持章节原值；投射物上限同步降到 64/96。
- 低画质普通敌军/友军只加载 LOD1 单模型，节点与骨骼数量减半；主将/Boss 仍用完整模型。
- 普通敌军死亡后进入按兵种分类的对象池，复用时只刷新数值和状态，不再反复实例化 GLB。
- 普通友军/敌军 AI 决策降到 20 Hz（`ai_tick_interval=0.05`）；远离英雄 28 m 的单位跳过完整 `CharacterBody3D` 碰撞，直接积分位置。
- 低画质远处动画冻结、燃烧 GLB 省略、敌方攻击提示改为单 Mesh 扁片；焦痕 3 秒、伤害数字池 16。
- 旧存档若无 `quality_explicit` 会自动重新检测；玩家手动改画质后才固定其选择。
- 场景小件（树/石/田畦/苇丛）批量合并为 MultiMesh，优先使用 LOD1 资产，减少 WorldLOD 脚本与 draw call。
- Debug APK 每 2 秒在 logcat 输出 `[性能] fps/process/physics/nodes/draws/prims/quality`，用于实机回归。MuMu（x86_64 + ARM 转译）受宿主机负载影响波动较大；真实 ARM 设备待测。

## 11.2 Dora 掌机（吉祥机）适配（2026-12-01）

- 识别：`Platform.is_handheld()` 命中 `--dora`/`--handheld`、`force_handheld`、设备型号关键字（dora/auspice/jixiang/吉祥）或移动端小屏（≤1024×768）。
- 显示：掌机把 `Window.content_scale_size` 覆盖为 800×600（4:3），640×480 物理屏等效 0.8 倍缩放；`UIKit.fs()` 统一字号 ×1.15。
- 输入：`InputAdapter` 增加 `dash`（Space / RB）、`pause`（Esc / Start）、RT 轴映射到 `sprint`；菜单依赖 Godot `ui_*` 焦点导航，弹窗 EscCatcher 同时接受 B。
- 战斗：掌机不创建 `MobileControls`；`HeroUnit.auto_aim_input` 在无鼠标移动时自动锁定最近敌人，轨迹球移动则恢复鼠标瞄准。
- 战法可见性：滚木落点从城墙根（z=-20，16:9 画面之外）前移到城门前 10 m；滚木用一排带浅色木茬的程序化原木滚入敌阵，火油用无光照火球 + 火舌 + 烟，二者都不受 `reduced_vfx` 影响。
- UI：主菜单/章节/备战/战斗 HUD/战况/结算/武库/设置均有掌机分支；公共 `modal_frame` 在掌机上强制滚动并把宽度夹到视口内，桌面端长面板可开启限高滚动（设置页已启用）。
- 画质：掌机固定 `quality=low`（800×600 + 低画质档）；玩家手动改过的画质会保留。不再默认 `reduced_vfx`，滚木/火油等战法特效即使低特效也强制显示（`_spawn_glb_vfx(..., critical=true)` + 程序化保底）。
- 导出：`export_presets.cfg` 新增 `Dora Handheld (Android)`（arm64-v8a，`builds/dora/建城成不成-Dora.apk`）。
- Dora SSR 开源适配：根目录 `init.lua` 用 `Dora.GodotNode` 加载同目录 `project.godot`（1600×900，按 Dora 视图等比缩放）；`.dora/repo.json` 与 `.dora/banner.png` 提供项目资料；`project.godot` 桌面/移动统一 `gl_compatibility`，`config/features` 含 `4.7`，无 C#。已在 Dora SSR 1.10.2 Windows x64 OpenGL 中实跑主菜单。

## 11.3 战场两侧布景（2026-12-01）

- 战场 ±44.2 m 扩宽后，原 38 m 宽 `battlefield_ground_v2` 两侧只剩纯色地面；SOL-GS-01 接入后由 `FortBuilder._build_ground_tiles()` 按 `content/ground_layout.json` 铺 110 格 8 m 模块（x±44 / z−20…60），掌机与低画质改用 LOD1；`_build_flank_grass_mesh()` 仅作为模块缺失时的回退，用 2 m 顶点色草块补齐（单 Mesh、无碰撞、不投影）。
- 翼墙外新增水乡村落：`house_a/b/c`、`straw_hut`、`watchtower`、`well`、`cart`、`lantern_post`、稻田 `field_patch`、竹丛与树林（`tree_a/b/c`，沿用现有 LOD1）。
- 草/苇/田块用 `MultiMeshInstance3D` 批量绘制；掌机实例数减半，装饰不投影。
- 海滩外延：`wokou_ship` 三艘压在水面，远端低丘 + 树列；远景人群仍站在 z 62–96 的陆地上，海面从其后开始。
- 装饰物全部位于 `|x| > 47` 或 `z > 96`，不进入可行走战区；`_build_field_decor()` 中原本落在新战区里的树已外移。

## 11.4 操作手感补充（2026-12-01）

- **跑图 / 出手朝向分离**：桌面手动模式下，无攻击/技能/举盾/蓄力意图时，主将以 `15 rad/s` 平滑转向移动方向；按下攻击、技能、副技能或举盾时，`_aim_snap_until = now + 0.24s` 内锁向鼠标 `aim_dir`，出手瞬间先转身再结算，消除侧身/倒退跑。
- **攻击前踏步**：近战出刀沿朝向施加前冲冲量，盾刀/长枪 2.0、苗刀 3.0（约 0.3–0.45 m），配合实时生效帧采样，减少追移动目标挥空。
- **已有 POL-08 项复核**：动画倍速锁定时长、移动取消后摇、近战生效帧采样、阶梯微击退、右键举盾、满蓄提示、闪避推挤屏蔽、镜头 2.2 m 瞄准前瞻、战斗音效 0.93–1.07 随机音高均已生效。
- 自动模式与掌机自动瞄准不受朝向改动影响：仍保持朝敌人/瞄准方向。
- 自动验证（`tests/combat_rules.gd::_test_combat_feel`）：移动朝向误差 0.39 rad（平滑过渡、非瞬移）、出手转向误差 0.00 rad、护盾可见、满蓄准星 1.44×、镜头前瞻 2.20 m、顿帧 0.08×、前踏冲量 2.00、音效音高 0.93–1.07 随机。
- 战法观感：滚木先从城头高度（y≈5.4）砸下 0.26 s，再向前滚 1.0 s；火油先抛桶 0.22 s 再引爆，火团改为体素自发光方块。证据：`.screenshots/32_rolling_logs.gif`、`33_fire_barrel.gif`、`34_tactics_sheet.png`。
- 弓：只能蓄力攻击。按住开始蓄力，至少 0.35 s 后松开才射箭；点按或不足 0.35 s 松开取消，不再有速射。伤害随蓄力时长线性提升，**2 s 满蓄封顶**（约 0.9×→1.9× 伤害，满蓄额外获得穿透/重箭）。自动战斗的弓 AI 按 0.85 蓄力处理。
- ch01 护撤计分：`ScoringService.escort_score()` 使用 护撤 35% + 城防 45% + 击杀 20%，其余章节仍为击杀 70% + 城防 30%；结算页读取 `score_mode/score_weights` 显示权重。
- 卡牌节奏：ch01 `opening_card_batch=3`、`mid_card_batch=2`；ch02/ch03 均为 1/1（`content/chapters/chapters.json`）。
- ch01 数值：`enemy_alive_cap=80`、`wall_hp=12000`、`wall_damage_reduction=0.10`；教学要求 18 人 + 2 座塔。旧平衡数据需按三分之一城墙重新探针。
- 城墙档位与命中边缘复核（2026-12-02）：木墙/石墙分别提供 +12%/+30% 城防上限；Boss 预警与命中半径统一。旧记录的 60% 城防数据已被城墙三分之一调整覆盖。
- 章节级城墙减伤：`Flow.apply_run_bonuses()` 读取 `chapter.wall_damage_reduction` 写入 `Run.modifier("wall_damage_reduction")`。

## 12. 规则不变式清单（代码审查用）

1. 开战只能由玩家在准备界面点击；不存在经营倒计时。
2. 战前/战中共享同一批 `reserves`；不可能通过等待获得无限资源。
3. 战中兵营不开放、不能改路线；唯一例外是「义兵补阵」卡立即补 3 名随机兵种。
4. 战略模式必须同时减速战斗、生产、施工与倒计时。
5. 三选一出现即全局暂停，选择后恢复进入前速度。
6. 城墙/城门只有一条耐久；归零后修复与被动回血都无效。
7. 被动回血默认关闭，必须由科技开启。
8. 塔改造施工期间该塔停火且城墙受伤加成。
9. 击杀评分与战利品不区分击杀者；同一敌人只结算一次。
10. 结算只发一次奖励，重复调用不会重复加发展点。
