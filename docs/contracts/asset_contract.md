# 资产接口契约（v1.1，2026-11-23 更新：城池建筑与甲胄三档预算）

> 适用范围：所有进入游戏的 3D 体素模型、动画与素材清单。
> 变更流程：先改本文并通知代码侧，再改资产；违者返工。
> 关联任务：`TASK-ART-009`/`010`/`011` 已于 2026-11-26 交付并接入；ART-002~011 全部进入 `assets/glb/`，含 Boss、苗刀、闪避/连击动作与高难度 VFX。

---

## 1. 坐标与尺度

| 项 | 规定 |
|---|---|
| 单位 | 1 Blender Unit = 1 m（导出后 1 Godot Unit = 1 m） |
| 上方向 | Y+（glTF / Godot 约定） |
| 正面 | Godot 中 **+Z**；Blender 建模时正面朝 **−Y**（代码用 `rotation.y = atan2(dir.x, dir.z)`，即模型 +Z 为前） |
| 原点 | 角色：脚底中心；建筑/塔：底面中心；武器：握把中心 |
| 变换 | 导出前 Apply Scale/Rotation（Scale = 1,1,1） |
| 网格 | 单一 Mesh、三角面、外法线、无重叠共面闪烁；**仅允许轴对齐长方体/方块组合** |

## 1.1 像素3D几何（硬约束）

- “像素3D / 像素风3D”=轴对齐方块组合，不是低多边形、不是低模加平滑光。
- 每个三角面法线的最大分量必须 ≥ 0.999（只沿 ±X/±Y/±Z）；斜屋面、倒角、圆柱、圆锥、锥形肢体、任意角度多边形一律拒收。
- 屋顶/拱门/斗拱/旗面褶皱用阶梯方块近似。
- 平直着色；允许纯色方块或 16/32px 低分辨率像素贴图（最近邻、无 mipmap）；禁止平滑着色、模糊贴图、PBR 反射。
- 交付必须含 `validate_voxel_style.py`，逐面检查法线并以非 0 退出报告失败。

## 2. 文件与目录

```text
assets/glb/units/      hero.glb, unit_spear.glb, unit_sword.glb, unit_archer.glb, unit_gunner.glb
assets/glb/weapons/    hero_sword.glb, hero_spear.glb, hero_bow.glb, hero_firelance.glb
assets/glb/enemies/    enemy_grunt.glb, enemy_raider.glb, enemy_bowman.glb, enemy_ram.glb
assets/glb/bosses/     boss_warlord_feng.glb, ...
assets/glb/fort/       wall_kit.glb, wall_{earth,wood,stone}[_damaged].glb, gate.glb, gate_damaged.glb, bastion.glb, ground_tile.glb,
                       barracks.glb, smithy.glb, market_stall.glb, granary.glb, city_hall.glb, logging_camp.glb,
                       farm_fishery.glb, watchtower.glb, riverbank.glb, bridge.glb
                       （house_*.glb 已弃用：城内不再有民居，2026-11-23）
assets/glb/towers/     tower_bow.glb, tower_cannon.glb, tower_firelance.glb
assets/glb/props/      tree_a.glb, rock_a.glb, barricade.glb, banner.glb, cart.glb, well.glb, field_patch.glb
```

命名规则：`^[a-z0-9_]+\.glb$`；LOD 后缀 `_lod1`。禁止空格、中文、大写、版本号后缀。

> **交付目录必须带空 `.gdignore`。** 例如 `deliver_SOL_PLAYTEST_20261128/.gdignore`。否则 Godot 会扫描交付副本，触发重复 UID，导致主工程导入中断。2026-11-28 已遇到一次。

## 3. 材质与色板

- 每个资产 1 个材质。
- 颜色优先顶点色/基础色；如使用调色板贴图，必须 256×256、最近邻、无 mipmap。
- 仅允许基础色 + 粗糙度（0.85–1.0）；禁止金属度、法线、发光（旗面/灯火可用自发光，需登记）。
- 禁止透明混合；旗面允许 Alpha Clip（阈值 0.5）。

## 4. 动画契约

| 名称 | 循环 | 时长 | 说明 |
|---|---|---|---|
| `idle` | 是 | 1.5–2.0 s | 呼吸/待机 |
| `walk` | 是 | 0.7–0.9 s | 原地踏步，无根位移 |
| `attack` | 否 | 0.35–0.6 s | 40%–60% 为命中帧 |
| `hit` | 否 | ≤ 0.3 s | 受击抖动 |
| `death` | 否 | 0.8–1.2 s | 结束贴地 |
| `dodge` | 否 | 0.2–0.3 s | 仅英雄 |
| `fire` | 否 | 0.2–0.4 s | 仅防御塔 |
| `skill_a` / `skill_b` | 否 | 0.6–1.5 s | 仅 Boss |

- 30 FPS 采样；动作名大小写敏感。
- 根骨骼固定于原点；引擎负责位移与朝向。
- 同一模型的所有动作必须来自同一骨架。

## 5. 性能预算

| 类别 | LOD0 三角面 | LOD1 三角面 | 材质 | 文件 |
|---|---|---|---|---|
| 英雄 | ≤ 1200 | ≤ 250 | 1 | ≤ 1.5 MB |
| 普通单位 | ≤ 800 | ≤ 200 | 1 | ≤ 1 MB |
| Boss | ≤ 2500 | ≤ 400 | 1 | ≤ 2 MB |
| 塔 | ≤ 1600 | ≤ 300 | 1 | ≤ 1 MB |
| 城墙段 | ≤ 900 | ≤ 200 | 1 | ≤ 1 MB |
| 道具 | ≤ 500 | ≤ 100 | 1 | ≤ 0.5 MB |
| 功能建筑（兵营/铁匠铺/市集/粮仓/伐木场/望楼） | ≤ 1400 | ≤ 300 | 1 | ≤ 1 MB |
| 农渔大院（农田 + 渔港合并） | ≤ 1800 | ≤ 350 | 1 | ≤ 1.2 MB |
| 宗祠、城门楼 | ≤ 2000 | ≤ 400 | 1 | ≤ 1.5 MB |
| 河岸段 | ≤ 600 | — | 1 | ≤ 0.5 MB |
| 石桥 | ≤ 1200 | ≤ 250 | 1 | ≤ 1 MB |
| 普通单位·士兵档 | ≤ 600 | ≤ 160 | 1 | ≤ 1 MB |
| 普通单位·民兵档 | ≤ 450 | ≤ 120 | 1 | ≤ 1 MB |

- 单个角色节点结构：`MeshInstance3D + Skeleton3D + AnimationPlayer`（不得有额外的逐体素节点）。
- 静态资产不得包含脚本或动画。

## 6. 游戏侧加载规则

1. `content/**/*.json` 的 `model_path` 指向模型；角色/敌人/Boss/塔/英雄文件不存在时回退灰盒，不报错。场景/道具模型在 P2 接入。
2. `VoxelModel` 会在模型内递归查找 `AnimationPlayer`。
3. 若动作缺失：不播放对应动作并静默降级，不崩溃。
4. 单位由代码生成胶囊碰撞：英雄/步兵半径 0.45、高 1.6；攻城槌 0.9 / 1.6；Boss 1.1 / 3.0。
5. 武器挂点骨骼名：`weapon_r`；模型原点在握把。

## 7. 清单（`art_source/asset_manifest.csv`）

列顺序固定：

```text
asset_id,category,source_script,blend,glb,bounds_x,bounds_y,bounds_z,tris,materials,animations,author_ai,human_edits,license,prompt_ref,status,notes
```

- `animations` 用 `|` 分隔。
- `author_ai` 填模型名（如 `GPT-6.2 Astra`）。
- `license` 必须为 `项目自制` 或有可核实许可；第三方素材必须附许可文本。
- `status`：`wip` / `delivered` / `accepted` / `rejected`。

## 8. 历史与合规

- 任何历史人物/建筑命名必须与 `content/historical_codex/codex.json` 一致。
- 虚构内容必须带“（虚构）”标识或 `is_fictional` 字段。
- 禁止将无来源的史实宣称写进模型名、动画名、manifest 备注。
- 禁止 AI 直接生成并使用的第三方风格模仿（如“我的世界同款贴图包”）。

## 特效与飞行物（v1.2，2026-11-24）

| asset_id | 路径 | 动画 | 建模尺寸 | 面数上限 |
|---|---|---|---|---|
| vfx_explosion | `assets/glb/vfx/vfx_explosion.glb` | `play` 0.55 s | 半径 1 m（代码缩放） | 400 |
| vfx_burn | `assets/glb/vfx/vfx_burn.glb` | `idle` 循环 0.6 s、`end` 0.25 s | 人高 1.8 m，原点脚底 | 120 |
| vfx_blast_scorch | `assets/glb/vfx/vfx_blast_scorch.glb` | `play` 3 s | 半径 1 m | 60 |
| vfx_revive | `assets/glb/vfx/vfx_revive.glb` | `play` 0.6 s | 人高 1.8 m | 120 |
| proj_cannonball | `assets/glb/props/proj_cannonball.glb` | 无 | 0.35 m | 60 |
| proj_firepot | `assets/glb/props/proj_firepot.glb` | 无 | 0.4 m | 80 |
| gate_damaged | `assets/glb/fort/gate_damaged.glb` | 无 | 同 gate.glb | 2000 |

主将身体（`hero.glb`、`hero_with_*.glb`）动画名 `dodge` 改为 `run`（循环 0.45–0.55 s）。文件不存在时代码回退到现有效果。

## v1.3 追加（2026-11-24 晚）

| asset_id | 路径 | 动画 | 面数上限 |
|---|---|---|---|
| menu_backdrop | `assets/ui/menu_backdrop.png`（2560×1440）、`menu_backdrop_1080.png` | — | — |
| vfx_upgrade | `assets/glb/vfx/vfx_upgrade.glb`（占地 4×4 m 建模） | `play` 1.2 s | 250 |
| proj_bullet | `assets/glb/props/proj_bullet.glb` | 无 | 30 |
| vfx_muzzle_smoke | `assets/glb/vfx/vfx_muzzle_smoke.glb` | `play` 0.5 s | 80 |
| vfx_gun_hit | `assets/glb/vfx/vfx_gun_hit.glb` | `play` 0.2 s | 60 |

## v1.4 追加（2026-11-24 夜）：2D 图片（生图）

| 用途 | 路径 | 尺寸 |
|---|---|---|
| 首页背景 | `assets/ui/menu_backdrop.png` / `_1080.png` / `_bg_only.png` | 2560×1440 / 1920×1080 |
| 第一关过场插画 | `assets/ui/cutscene/ch01_01.png` … `ch01_04.png` | 1920×1080 |
| 对话头像 | `assets/ui/portraits/{wang_pei,wang_de,xiangyong,elder}.png` | 512×512 |
| 资源图标 | `assets/ui/icons/{food,materials,gold,troops}.png` | 256×256，透明底 |

以上全部由 Sol 用生图功能出图（严格参照模型），不做 Blender 场景渲染。文件不存在时代码回退到现有效果。


## v1.5 追加（2026-11-24 夜）：近战刀光 `TASK-ART-007`

| asset_id | 路径 | 动画 | 建模基准 | 面数上限 |
|---|---|---|---|---|
| vfx_slash | `assets/glb/vfx/vfx_slash.glb` | `play` 0.28 s，一次 | 角色脚底原点，+Z 朝前；120° 前向月牙，外半径 2.2 m，主体 Y 0.75–1.45 m | 400 |
| vfx_slash_spin | `assets/glb/vfx/vfx_slash_spin.glb` | `play` 0.34 s，一次 | 同上原点；360° 分段月牙，外半径 2.2 m，不要均匀圆盘 | 500 |

- 刀光必须由轴对齐体素方块组成，禁止透明平面/粒子/纯白大光晕。
- 代码优先加载资产；文件不存在时才回退现有 ImmediateMesh 临时效果。


## v1.6 追加（2026-11-25）：长枪突刺 `TASK-ART-008`

| asset_id | 路径 | 动画 | 建模基准 | 面数上限 |
|---|---|---|---|---|
| vfx_spear_thrust | `assets/glb/vfx/vfx_spear_thrust.glb` | `play` 0.20–0.26 s，一次 | 角色脚底原点，+Z 朝前；向前 2.4 m、主体 Y 0.80–1.50 m | 300 |

- `hero_with_spear.glb`、`militia_spear.glb`、`soldier_spear.glb`、`unit_spear.glb` 的 `attack` 改为向前突刺；保留其他动画与骨骼。
- 代码优先加载 `vfx_spear_thrust`；文件不存在时回退细长临时枪风。
- 长枪 `attack` 的命中帧按 **0.10–0.14 s（约 25–35%）** 作为本任务例外，便于对接代码 0.10–0.12 s 的结算。


## v1.7 追加（2026-11-25）：高难度战斗演出 `TASK-ART-009`

| asset_id | 路径 | 动画 | 基准尺寸 | 面数上限 |
|---|---|---|---|---|
| vfx_boss_break | `assets/glb/vfx/vfx_boss_break.glb` | `play` 0.45 s | 4×4 m，脚底原点 | 300 |
| vfx_last_stand | `assets/glb/vfx/vfx_last_stand.glb` | `play` 1.0 s | 10×10 m，脚底原点 | 500 |
| vfx_skyfire | `assets/glb/vfx/vfx_skyfire.glb` | `play` 0.6 s | 5×5 m，命中点原点 | 300 |
| vfx_soul_tide | `assets/glb/vfx/vfx_soul_tide.glb` | `play` 0.8 s | 12×12 m，脚底原点 | 600 |
| vfx_rolling_logs | `assets/glb/vfx/vfx_rolling_logs.glb` | `play` 0.7 s | 3×24 m，城门脚底原点、+Z 朝外 | 400 |
| vfx_fire_barrel | `assets/glb/vfx/vfx_fire_barrel.glb` | `play` 0.5 s | 5×5 m，目标点原点 | 300 |
| vfx_bounce_hit | `assets/glb/vfx/vfx_bounce_hit.glb` | `play` 0.20 s | 0.8×0.8 m，命中点原点 | 120 |

- 全部使用体素几何、现有 16 色板；禁止透明平面/粒子贴图/纯白大闪。
- ART-008 四档长枪模型的 `_lod1.glb` 必须保留双手突刺动作。


## v1.8 追加（2026-11-25）：缺失正式 3D 资产 `TASK-ART-010`

| asset_id | 路径 | 动画 | 基准 | 面数上限 |
|---|---|---|---|---|
| boss_liu_xiang | `assets/glb/bosses/boss_liu_xiang.glb` | `idle/walk/attack/hit/death/skill_a/skill_b` | 3.4–3.8 m，脚底原点，+Z | 2500 |
| boss_he_zhaolong | `assets/glb/bosses/boss_he_zhaolong.glb` | 同上 | 3.4–3.8 m，脚底原点，+Z | 2500 |

- 每个资产需 LOD1；Boss 本体不要再乘 300%，游戏代码统一放大。
- 首层攻击塔已改为弓箭塔，复用 `tower_bow` + 现有弓箭手；不再新建投矛塔资产。

### 第一章 Boss 细节翻新（同路径）
- `assets/glb/bosses/boss_warlord_feng.glb` 与 `_lod1.glb` 原地替换；动画名保持 `idle/walk/attack/hit/death/skill_a/skill_b`。
- 基准高度 3.4–3.8 m，面数 ≤2500（LOD1 ≤400），适配游戏内 300% 放大后的近景。


## v1.9 追加（2026-11-26）：主将苗刀/盾刀、五雷正法与 Boss 特征技能 `TASK-ART-011`

| asset_id | 路径 | 动画 | 基准尺寸 | 面数上限 |
|---|---|---|---|---|
| hero（盾刀改型） | `assets/glb/units/hero.glb` / `_lod1.glb` | `idle/walk/run/attack/hit/death` | 左手藤牌、右手单手刀；脚底原点、+Z | 1200 |
| hero_with_miaodao | `assets/glb/units/hero_with_miaodao.glb` / `_lod1.glb` | `idle/walk/run/attack/hit/death` | 双手苗刀 1.8–2.1 m；脚底原点、+Z | 1400 |
| vfx_miaodao_slash | `assets/glb/vfx/vfx_miaodao_slash.glb` | `play` 0.26 s | 半径 3.8–4.2 m，脚底原点、+Z | 350 |
| vfx_five_thunder | `assets/glb/vfx/vfx_five_thunder.glb` | `play` 0.32 s | 起点原点、沿 +Z 长 4.0 m | 350 |
| vfx_dash_afterimage | `assets/glb/vfx/vfx_dash_afterimage.glb` | `play` 0.25 s | 脚底原点 | 200 |
| vfx_hit_spark | `assets/glb/vfx/vfx_hit_spark.glb` | `play` 0.18 s | 命中点原点 | 150 |
| vfx_boss_poison | `assets/glb/vfx/vfx_boss_poison.glb` | `play` 0.70 s | 5×2.5×5 m，释放/目标点原点 | 350 |
| vfx_boss_cannon | `assets/glb/vfx/vfx_boss_cannon.glb` | `play` 0.55 s | 4.5×3×4.5 m，命中点原点 | 350 |
| vfx_boss_slam | `assets/glb/vfx/vfx_boss_slam.glb` | `play` 0.50 s | 5×2×5 m，Boss 脚底原点 | 350 |

- 闪电链代码按 `(A→B)` 距离缩放 `vfx_five_thunder` 的 Z 轴并拼接；资产未到位时使用程序化电弧兜底。
- 主将缺 `hero_with_miaodao` 时回退 `hero.glb`；苗刀刀风缺件时回退现有 `vfx_slash`。
- 所有 VFX 必须以体素几何和现有色板制作，禁止透明平面、粒子贴图、纯白大闪。

## 界面贴图与图标（ART-012，2026-11-26；Sol 生图，放入即生效）

| 类型 | 路径 | 尺寸 / 九宫格边距 |
|---|---|---|
| 重框 | `assets/ui/skin/panel_heavy.png` | 256×256，28 |
| 普通面板 | `assets/ui/skin/panel_plain.png` | 128×128，14 |
| 卡牌 | `assets/ui/skin/card_{common,rare,epic}.png` | 300×360，26 |
| 主按钮 | `assets/ui/skin/button_red{,_hover,_pressed}.png` | 192×56，14 |
| 次按钮 | `assets/ui/skin/button_dark{,_hover}.png` | 192×48，12 |
| 卡牌类别图标 | `assets/ui/icons/cards/<key>.png`（key 见 `UIKit.CARD_ICON_KEYS`，另加 `default`） | 256×256 透明底 |
| 兵种图标 | `assets/ui/icons/units/{spear,sword,archer,gunner}.png` | 256×256 |
| 技能图标 | `assets/ui/icons/skills/{skill,sprint,secondary}.png` | 256×256 |
| 主将头像 | `assets/ui/icons/weapons/{sword,spear,bow,firelance,miaodao}.png` | 256×256 |
| 建筑图标 | `assets/ui/icons/buildings/{farm,logging,trade,barracks,armory,wall,city_hall}.png` | 256×256 |

边距写在 `UIKit.SKIN_MARGINS`，改尺寸要同时改代码。

## ART-013（2026-11-27）

| 类型 | 路径 | 规格 |
|---|---|---|
| 战场地面 | `assets/glb/fort/battlefield_ground_v2.glb` | 38×56 m，原点 (0,0,8)，顶面 y 0.05，≤6000 面 |
| 敌人来路 | `assets/glb/fort/landing_shore.glb` | 48×14 m，原点 (0,0,36) 前边缘中点，≤5000 面 |
| 倭船 | `assets/glb/props/wokou_ship.glb` | 10×3×4 m，船首 −Z，≤1800 面 |
| 路边散件 | `assets/glb/props/{stump_a,cart_broken,rock_cluster,grass_tuft,banner_fallen,spike_barrier}.glb` | 各 ≤400 面 |
| 第一关营寨 | `assets/glb/fort/{palisade,palisade_damaged,camp_gate,camp_gate_damaged,straw_hut,camp_fire}.glb` | palisade 同 `wall_earth`、camp_gate 同 `gate` 的尺寸与原点 |
| 树 | `assets/glb/props/tree_{a,b,c}.glb` | 约 3.6×4.7×3.4 m，树冠只用田绿 / 暗绿 |
| 章节插画 | `assets/ui/chapters/ch0{1,2,3}.png`、`ch0N_wide.png` | 1200×500、1920×800 |
| 塔图标 | `assets/ui/icons/towers/{attack_spear,attack_bow,attack_cannon,attack_firelance,defense_earth,defense_wood,defense_stone}.png` | 256×256 透明底 |
| Boss 头像 | `assets/ui/portraits/bosses/{warlord_feng,strategist_liu,brute_tieniu,liu_xiang,he_zhaolong}.png` | 512×512 |
| 结算插画 | `assets/ui/results/{victory,defeat,ch01_sacrifice}.png` | 1920×1080 |
| 开场插画 | `assets/ui/cutscene/ch0{2,3}_0{1,2}.png` | 1920×1080 |
| 游戏图标 | `assets/icon.png`（512）、`icon_{256,128,64,32}.png` | 透明底 |
| 封面 | `docs/press/{cover_1920x1080,cover_1920x1080_title,cover_square_1080,banner_1200x400}.png` | 见文件名 |
| 永昌志配图 | `assets/ui/codex/<id>.png` | 640×360 |

## ART-014（2026-11-27，执行单 `docs/handoff/sol_art014_miaodao_and_enemy_telegraph.md`）

| 类型 | 路径 | 规格 |
|---|---|---|
| 苗刀主将 | `assets/glb/units/hero_with_miaodao.glb`、`_lod1.glb` | 身高 1.85–1.95 m；苗刀总长 1.35–1.55 m；包围盒 z ≤1.70 m；保留 `weapon_r` 与全部动作名 |
| 近战范围提示 | `assets/glb/vfx/vfx_enemy_telegraph_melee.glb` | 1 m 半径 90° 地面扇形；`play` ≈0.55 s；根节点地面 +Z 朝前；≤600 面 |
| 远程范围提示 | `assets/glb/vfx/vfx_enemy_telegraph_ranged.glb` | 1 m 长 ×0.35 m 宽地面长条+箭头；`play` ≈0.70 s；根节点地面 +Z 朝前；≤600 面 |

## 音乐（ACE-Step 1.5，2026-11-27）

`assets/audio/bgm/{bgm_menu,bgm_prep,bgm_battle_ch01,bgm_battle_ch02,bgm_battle_ch03,bgm_boss,bgm_cutscene_ch01,bgm_results,sting_victory,sting_defeat}.ogg`，48 kHz 立体声 OGG Vorbis q6、约 −16 LUFS；循环曲导入 `loop=true`，过场与提示音单次播放。规格与 seed 见 `docs/handoff/music_acestep.md`、`assets/audio/SOURCES.md`；ACE-Step 1.5 模型/代码 MIT。
