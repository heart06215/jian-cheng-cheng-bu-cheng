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
- 局外发展点数按比例提高起始资源与储量（占位平衡，上限 60 点计入）。

## 4. 城防与塔

- `DefenseService`：`max_hp / hp / repair_ratio / repair_cost / regen_per_sec / damage_multiplier`。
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
     └─ HeroUnit        手动输入 / 战略模式规则 AI / 闪避 / 技能 / 复活
```

伤害唯一入口 `Battlefield.apply_damage(source, target, amount)`：

1. 目标已死或战斗结束则忽略；
2. 英雄造成伤害时刷新 `hero_aggro_until`；
3. `target.receive_damage()`；
4. 目标死亡后进行击杀计数、战利品、Boss 判定、英雄死亡回调（只执行一次）。

AOE 伤害使用快照遍历，避免边遍历边删除。

### 仇恨规则

- 敌人每 0.35–0.6 秒重选目标。
- 英雄在 7 m 内 → 附近敌人可转火英雄；英雄攻击后 6 秒内，12 m 内敌人可转火。
- 不满足条件时：普通敌人选 42 m 内最近友军；无友军则走向城墙并在墙前攻击。
- 攻城槌：优先攻击 3.2 m 内友军，否则直取城墙。

### 友军

- 只能战前招募；战中 `Barracks` 不存在补兵接口（HUD 也不提供）。
- 出击：从城门前生成，走到各自锚点；近战锚点在前（Z 更大），远程在后。
- 兵种路线：`horde`（造价 ×0.62、生命 ×0.78、伤害 ×0.8）或 `elite`（×1.55 / ×1.5 / ×1.38）。
- 战中强化只改现存单位属性，不改变路线、不生成新兵。

## 6. 敌潮、Boss、强化

- `WaveDirector`：开战 0.4 s 后先来 8 个，随后刷新间隔 0.55 → 0.18 秒、每批 2 → 7 个；活体上限 150（`balance.enemy_alive_cap`）。
- 敌人属性随进度成长：生命 `×(1+0.5p)`、伤害 `×(1+0.22p)`。
- `BossDirector`：预设随机一名主将；`kills ≥ 阈值` 或 `battle_time ≥ 保底时间` 时刷新，且仅一次；Boss 出现后普通敌潮继续。
- 胜负：Boss 死亡 → 斩将胜；计时结束且城防 > 0 → 坚守胜；城防归零 → 失败（同帧按城防优先）。
- `RogueliteDirector`（代码在 `battle_root.gd`）：每 18 击杀触发一次三选一，暂停全局；强化效果累加到 `Run.modifiers`，现存友军/英雄立即刷新属性。
- 随机可复现：`Run.seed_value` + 标签哈希（`Run.rng_tag()`）分别驱动产业储量、敌潮、Boss、强化。

## 7. 评分与存档

- `base_score = 0.7 × clamp(kills / kill_reference) + 0.3 × clamp(wall_hp / wall_max)`。
- 发展点：`round(growth_base × score + (胜利 ? victory_bonus : 0))`。
- 胜利/失败都写一次成绩；`Meta.grant_battle_result()` 只由结算流程调用一次。
- 存档：`user://meta_progress.json`，含 `version` 与安全默认值。

## 8. 内容与资产接口

- 所有数值在 `content/**/*.json`；代码只通过 `Content` 读取。
- 单位/敌人/塔/Boss/英雄的模型路径为 JSON 字段 `model_path`；`VoxelModel` 加载失败时静默回退灰盒。
- 动画名：`idle / walk / attack / hit / death`；Boss 额外 `skill_a / skill_b`；塔 `idle / fire`。
- 动画速度跟随 `GameClock`：战略模式 0.25、弹窗 0；攻击/受击/技能有动作锁，不会被行走动画立即覆盖。
- 表现层：主将冲锋地面预警带、技能范围圈、城墙受击/英雄倒地镜头震动；战略模式显示塔射程圈与兵力统计。
- 辅助流派：战旗/治疗光环按“英雄 9 米内”逐帧生效；火油罐为 `R` 键副技能。
- 远景人群：`FarHorde` 用 MultiMesh 渲染 320 个纯视觉士兵，不参与战斗。
- 性能基准：`tests/benchmark.tscn` + `docs/qa/performance_results.md`。
- 完整规范：`docs/contracts/asset_contract.md`。

## 9. 已知缺口 / 未实现（与比赛排期对应）

| 项 | 状态 | 说明 |
|---|---|---|
| 正式体素美术 | A 包已接入 | Blender 5.3 参数化生成；`art_source/asset_manifest.csv`；B/C 包待做 |
| 音效/音乐 | 已实现 | `scripts_tooling/gen_audio.py` 生成；`AudioManager` 接入 UI/战斗/主将与胜负 |
| 第二/三章内容 | 已开放 | 共用地图，季节/资源/难度/目标不同，全部标注虚构模拟 |
| 天灾预警与抉择 | 已实现 | `content/events/events.json` + 备战期预警弹窗；防灾/硬扛影响库存、储量、产业倍率 |
| 局外科技树界面 | 已实现 | `content/tech/tech.json` + `scripts/ui/tech_tree.gd`；开局由 `Flow.apply_run_bonuses()` 应用 |
| 被动回血科技 | 逻辑已具备 | `DefenseService.set_regen()` 可用，未接科技购买入口 |
| Windows 发行包 | 已完成初版 | `builds/windows/yongchang.exe`（109 MB，内嵌 pck，已验证启动） |
| 手机适配 | 未开始 | 输入已抽象为 `InputAdapter` 动作 |

## 10. 测试

| 命令 | 覆盖 |
|---|---|
| `--headless --path . --quit-after 300 res://tests/test_runner.tscn` | 60 项逻辑断言：内容、产业、有限储量、城防、评分、路线、时钟、Boss 触发 |
| `--headless --path . --quit-after 900 res://tests/scene_smoke.tscn` | 26 项场景断言：准备界面、招募/路线/塔型、战斗部署、修复、施工、强化、战略模式、结算 |
| `--headless --path . --quit-after 5000 res://scenes/battle/battle.tscn --smoke` | 完整战斗→结算冒烟；自动选卡、自动复活 |
| `--path . res://tests/visual_check.tscn` | 六个界面截图，供人工检查布局 |

修改规则/数值后必须同时更新测试断言。

## 10.1 缺口与未完成项

完整清单见 `docs/qa/gap_register.md`；本文 §9 只是“功能是否存在”，不代表质量与赛事证据已完成。

## 11. 性能策略（已验证部分）

- 友军/敌人只与静态层碰撞（`mask=1`），同队之间用轻量分离力避免卡死；分离力上限 1.35 m/s，低于移动速度，防止人堆互相顶住。
- 城垛使用 `MultiMeshInstance3D`；其余灰盒为共享材质。
- 目标：150 个真实敌人 + 4 塔 + 36 友军稳定 60 FPS；实测数据待正式美术接入后压测登记到 `docs/qa/test_matrix.md`。

## 12. 规则不变式清单（代码审查用）

1. 开战只能由玩家在准备界面点击；不存在经营倒计时。
2. 战前/战中共享同一批 `reserves`；不可能通过等待获得无限资源。
3. 战中不提供招募、补兵、改路线接口；卡牌也不生成士兵。
4. 战略模式必须同时减速战斗、生产、施工与倒计时。
5. 三选一出现即全局暂停，选择后恢复进入前速度。
6. 城墙/城门只有一条耐久；归零后修复与被动回血都无效。
7. 被动回血默认关闭，必须由科技开启。
8. 塔改造施工期间该塔停火且城墙受伤加成。
9. 击杀评分与战利品不区分击杀者；同一敌人只结算一次。
10. 结算只发一次奖励，重复调用不会重复加发展点。
