# 体素美术任务书 —— 交给 Sol（原代号 Astra）

> **交付状态（2026-11-26）：`TASK-ART-009`/`010`/`011` 与 `TASK-ART-012` 界面贴图/图标已交付并接入；ART-008 的四个长枪 `_lod1.glb` 随 ART-009 补齐；ART-010 补件铁牛近景/LOD1 也已接入。** 本文保留任务规格，后续只做验收与返修。
> **已完成并接入：ART-002 / ART-003 / ART-004 / ART-005 / ART-006 / ART-007。** 本文已删除这些批次的完成项，不再要求 Sol 重做；历史交付留在 Git 和交付目录中。
> **执行方说明：** 3D 美术现由 **Sol** 执行（原代号 Astra）。文件名 `astra_voxel_assets.md` 保持不变，方便其他文档引用；文中旧称一律视为 Sol。
> **配套文件：** `docs/contracts/asset_contract.md`（路径、坐标、预算的冻结契约）、`art_source/asset_manifest.csv`。
> **对接人：** 项目主开发。Sol 只交付资产与生成脚本，不改代码。
> **最重要的一句话：** “完成”= **交付文件**（概念图、.glb、.blend、脚本、渲染图、README）。只交方案、计划、文字描述、“建议这样做”，一律视为**未完成**。
> **裁决顺序：用户最新发言 > 本文 > `asset_contract.md` > AI 的推测。** 如果本文与用户最新要求冲突，以用户发言为准；不要自行扩大限制。

---

## 目录

1. 硬规则（所有资产通用，违反即退回）
2. 工作流程：先出概念图，再照图建模
3. **`TASK-ART-008` 长枪突刺动作与枪风（已交付，待收尾）**
3A. **`TASK-ART-009` 高难度战斗演出收尾**
3B. **`TASK-ART-010` 缺失独立 Boss 3D 资产补完（含三 Boss 特征技能）**
3C. **`TASK-ART-011` 主将新武器「苗刀」、盾刀改型与「五雷正法」闪电特效**
3D. **`TASK-ART-012` 界面贴图与图标（生图，2026-11-26 新增）**
3E. **`TASK-ART-013` 完善全游戏美术：战场地面、第一关营寨、换树、章节 / 结算 / 开场插画、塔图标、Boss 头像、游戏图标、封面、永昌志配图（2026-11-27 新增）**
3F. **`TASK-ART-014` 苗刀模型重做 + 敌方攻击范围提示 VFX（2026-11-27 新增，执行单独立文档）**
4. 交付结构、manifest 与 README
5. 验收清单
6. 优先级与时间
7. 不要做的事
8. 开场指令（直接粘贴给 Sol）

---

## 1. 硬规则（所有资产通用）

### 1.1 体素硬定义

本项目的“体素 / 像素风 3D”不是“低多边形风格”，而是：

1. 所有可见几何由**轴对齐长方体/方块**组成；每个面的法线只能是 ±X、±Y、±Z。
2. 允许不同尺寸的方块拼接；**不允许**任意角度三角面、斜屋面、斜面、倒角、圆柱、圆锥、球体、平滑曲面。
3. 屋顶、拱桥、屋脊起翘、旗面褶皱、圆形粮囤，一律用**阶梯方块**近似。
4. 人物手臂、腿、武器、盾牌也必须是方块/长方体；禁止锥形肢体、圆角肩甲。
5. 平直着色（flat shading），颜色来自色板/顶点色；禁止平滑着色、渐变贴图、PBR 金属反射、法线贴图。
6. 正常 3D 渲染；禁止用降分辨率、马赛克、像素化后处理冒充体素。
7. 精致度来自**方块布局、配色、体素细节**，不是来自加面数或曲面。

**自动判废：** 生成脚本里出现 `bevel`、`subdivision`、`primitive_cylinder_add`、`primitive_uv_sphere_add`、`primitive_cone_add`、任意角度旋转面、`tessellate_polygon` 等，直接判不合格。

### 1.2 冻结色板（16 色，不得增减）

```text
石灰 #B9B3A4   深石 #7A7468   青灰瓦 #4F5A5E   木褐 #6B4B32
深木 #3F2C1E   土黄 #A98A5B   田绿 #5C6B3C     暗绿 #37452A
旗红 #A23A2F   锈铁 #6E6A63   皮甲 #8A6A46     布米 #C9BE9E
水青 #3E5F6B   金   #C9A24A   墨黑 #24211D     肤   #D8B48C
```

- 只能用这 16 色；概念图可略偏色，建模时一律吸附到最近的色板色。
- 自发光只允许用于灯笼、窗光、炉火、特效闪核；必须在 README 的“自发光登记”里列出。
- **禁止纯白 `#FFFFFF` 大色块**；需要高光时用布米或金，面积要小。

### 1.3 坐标、尺度与导出

| 项目 | 规定 |
|---|---|
| 单位 | 1 Blender Unit = 1 m；导出前 Apply All Transforms（Scale = 1,1,1） |
| 原点 | 角色：脚底中心 (0,0,0)；建筑/塔/桥：底面中心；武器：握把中心；特效：见第 3 章 |
| 朝向 | **Godot 正面 +Z；Blender 建模时正面朝 −Y** |
| 网格 | 合并为单一 Mesh；禁止每体素一个 Object；禁止 Ngons；三角面外法线 |
| 材质 | 每个资产 1 个材质；顶点色或 256×256 调色板贴图（最近邻、无 mipmap） |
| 材质参数 | 仅基础色 + 粗糙度 0.85–1.0；禁止金属度、法线贴图；禁止透明混合（旗面可 Alpha Clip 0.5） |
| 导出内容 | 不导出灯光、相机、世界环境、碰撞体、参考图对象、空物体 |
| 动画 | 30 FPS；不烘焙根位移；特效动画名统一为 `play` |
| 命名 | `^[a-z0-9_]+\.glb$`；LOD 后缀 `_lod1`；禁止空格、中文、大写、版本号后缀 |

### 1.4 特效预算

| 类别 | 三角面 | 材质 | 文件大小 |
|---|---:|---:|---:|
| 长枪枪风 `vfx_spear_thrust` | ≤ 300 | 1 | ≤ 0.3 MB |
| 其他特效 | 按 `asset_contract.md` 对应行 | 1 | ≤ 1 MB |

---

## 2. 工作流程：先出概念图，再照图建模

### 2.1 六个步骤

1. **读需求**：只读本文件第 3 章和 `asset_contract.md` 的对应行。
2. **出概念图**：用你的生图功能出 1 张枪风形态板 + 1 张叠加在长枪攻击命中帧上的效果图；标注 +Z 方向、枪尖位置和层次。
3. **体素白模**：Blender 里用轴对齐方块搭 2–3 层向前收束的枪风；不要用 smooth curve、不要用 transparent plane。
4. **上色**：按 1.2 色板；石灰/布米为主，锈铁或金只做尖端小面积；不要纯白。
5. **动作**：先改 4 个长枪模型的 `attack` 为向前突刺，再做 0.20–0.26 s 的 `vfx_spear_thrust` 的 `play`；动作和枪风要能在同一帧读出枪尖方向。
6. **对照验收**：渲染长枪攻击命中帧 + 枪风叠加图；用 `validate_voxel_style.py` 检查轴向和面数；写 README。

### 2.2 概念图自检

- [ ] 不是平面扇形，也不是地面光环；能看出一条沿 +Z 收束的体素枪风。
- [ ] 枪风从枪尖向前，不横扫到角色背后。
- [ ] 颜色在色板内；没有纯白大块、没有彩虹渐变。
- [ ] 叠加图里角色仍是主体；枪风不遮住角色头和脚。
- [ ] 模型/概念图上没有文字、Logo、水印。

---

## 3. `TASK-ART-008` 本轮任务：长枪突刺动作与枪风

### 3.1 用户问题（原话）

> “英雄和小兵的矛戳的动作都很烂，这个也交给sol。”
>
> “给sol的文档里要求其制作矛戳特效。”

当前长枪主将和长枪兵的攻击动作仍是通用挥砍感，枪尖没有向前扎出的重量；同时长枪近战套用了宽扇形刀光。请重做**动作**和**枪风特效**两部分。

**所有长枪单位改为双手持矛**：主将、长枪民兵、长枪士兵、长枪精英都必须让双手落在枪杆上，动作看起来像“端枪/扎枪”，不是单手持标枪。为双手姿势服务，**允许肩甲、披风、手臂、衣摆与枪杆出现有限穿模**；不要求为了零穿模牺牲动作合理性。

### 3.2 交付 A：`vfx_spear_thrust.glb`

| 项目 | 规格 |
|---|---|
| 路径 | `assets/glb/vfx/vfx_spear_thrust.glb` |
| 动画 | `play`，0.20–0.26 s，一次 |
| 原点 | 角色脚底中心 `(0,0,0)` |
| 朝向 | Godot +Z 向前；代码按角色 `rotation.y` 旋转 |
| 形状 | 一条向前收束的枪风，不是扇形/月牙/地面光环 |
| 长度 | 基准向前 2.4 m；主体在 `Z=0.35–2.4` |
| 高度 | 约 `Y=0.80–1.50 m`，枪尖高度约 1.15 m |
| 体素 | 2–3 层轴对齐方块，尖端收窄；可带 2–4 粒碎屑 |
| 面数 | ≤ 300，材质 1 个，文件 ≤ 0.3 MB |
| 颜色 | 石灰/布米为主，锈铁或金只做尖端小面积；禁止纯白大块 |

代码已预留 `spawn_spear_thrust()`：文件存在时自动加载，按 `reach / 2.4` 缩放。文件不存在时当前使用细长临时枪风。

### 3.3 交付 B：重做长枪 `attack` 动作

需要修改的模型（保持其他动画、骨骼、挂点和模型外观不变）：

| 模型 | 对应单位 |
|---|---|
| `assets/glb/units/hero_with_spear.glb` | 长枪主将 |
| `assets/glb/units/militia_spear.glb` | 长枪民兵 |
| `assets/glb/units/soldier_spear.glb` | 长枪士兵 |
| `assets/glb/units/unit_spear.glb` | 长枪精英 |

动作要求：

- 只替换 `attack` 关键帧；`idle` / `walk` / `run` / `hit` / `death` 保持可用。
- 0.34–0.42 s，一次；**枪尖沿 +Z 向前突刺**，不是横挥。
- 起手 0.00–0.08 s 收枪/沉肩；0.08–0.15 s 枪尖到达最前；0.15–0.28 s 回收；0.28–0.40 s 回站姿。
- 命中帧尽量在 **0.10–0.14 s**（代码在 0.10–0.12 s 结算）；如果没有办法完全对齐，在 README 写明实际命中帧。
- 双脚落地，重心前移；不要整个人向前滑、不要根节点位移、不要脚底离地“飘”。
- **双手持矛**：后手握枪杆中后段、前手托住枪杆前段；`idle` / `walk` / `run` / `attack` 至少攻击与待机要能看出双手握杆。允许手臂、肩甲、披风、腰刀与枪杆有限穿模。
- 不要求“零穿模”；只拒绝整根枪穿过头部、明显反关节、枪从身体另一侧穿出这种破坏可读性的错误。
- 枪尖最终位置约在角色前方 2.2–2.6 m。
- 四档动作要有同样的双手端枪节奏；民兵/士兵/精英的枪长度不同，允许枪尖距离略有差异。

### 3.4 代码接入约定

- 主将长枪攻击调用 `BattleRoot.spawn_spear_thrust()`；长枪兵近战也调用同一方法。
- 刀盾/腰刀仍使用 `vfx_slash`，不要把长枪动作改成挥刀。
- 资源不存在时代码回退到细长临时枪风；不要改代码、不要改其他武器动作。
- 路径、原点、+Z 朝向、`play` 动画名必须严格一致；代码按 `reach / 2.4` 缩放，模型根缩放保持 1。

### 3.5 验收

- [ ] Godot 4.7 导入无报错；`vfx_spear_thrust` 只有 `play` 0.20–0.26 s。
- [ ] 长枪主将、长枪民兵/士兵/精英的 `attack` 是向前突刺，不是横向挥砍。
- [ ] 攻击帧脚底稳定，不出现滑步/飘移；双手在枪杆上，姿势像端枪突刺。
- [ ] 允许有限穿模；不得整枪穿头、反关节或从身体另一侧穿出。
- [ ] 夜战 1600×900 截图中枪风沿枪尖方向，不是扇形或地面光环。
- [ ] 附 4 个模型的新攻击帧渲染、枪风叠加图、blend/生成脚本、manifest、README。

## 3A. `TASK-ART-009` 高难度战斗演出收尾

> 这批只做**高难度、代码难以临时拼出的**体素 VFX 与 ART-008 缺件；不改玩法、不改数值、不改代码。

### 3A.1 ART-008 收尾（P0）
- 为 `hero_with_spear`、`militia_spear`、`soldier_spear`、`unit_spear` 补 `_lod1.glb`：保留双手持矛和 attack 动作，远距离不能退回旧单手动作。
- `README_delivery.md`、manifest 与四档 attack 验收渲染已交；本项只剩 LOD1。

### 3A.2 高难度战斗 VFX

| asset_id | 路径 | 动画 | 基准尺寸 | 用途 |
|---|---|---|---|---|
| `vfx_boss_break` | `assets/glb/vfx/vfx_boss_break.glb` | `play` 0.45s | 4×4 m，脚底原点 | Boss 韧性归零、破防冲击波 |
| `vfx_last_stand` | `assets/glb/vfx/vfx_last_stand.glb` | `play` 1.0s | 10×10 m，脚底原点 | 第三章背水一战触发 |
| `vfx_skyfire` | `assets/glb/vfx/vfx_skyfire.glb` | `play` 0.6s | 5×5 m，命中点原点 | 灼烧叠满/天火焚城引爆 |
| `vfx_soul_tide` | `assets/glb/vfx/vfx_soul_tide.glb` | `play` 0.8s | 12×12 m，主将脚底原点 | 英魂怒潮全屏烈焰斩 |
| `vfx_rolling_logs` | `assets/glb/vfx/vfx_rolling_logs.glb` | `play` 0.7s | 3×24 m，城门脚底原点、+Z 朝外 | 城头滚木 |
| `vfx_fire_barrel` | `assets/glb/vfx/vfx_fire_barrel.glb` | `play` 0.5s | 5×5 m，目标点原点 | 火油桶爆炸/灼烧 |
| `vfx_bounce_hit` | `assets/glb/vfx/vfx_bounce_hit.glb` | `play` 0.20s | 0.8×0.8 m，命中点原点 | 弹射飞矢命中提示 |
| `vfx_five_thunder` | `assets/glb/vfx/vfx_five_thunder.glb` | `play` 0.32s | 起点原点、沿 `+Z` 水平长 4.0 m（1.0×1.0×4.0 m） | 主将技能「五雷正法」闪电链电弧段 |
| `vfx_miaodao_slash` | `assets/glb/vfx/vfx_miaodao_slash.glb` | `play` 0.26s | 半径 3.8–4.2 m，脚底原点、+Z 朝前 | 主将新武器「苗刀」大范围刀风 |
| `vfx_boss_poison` | `assets/glb/vfx/vfx_boss_poison.glb` | `play` 0.70s | 5×2.5×5 m，释放点/目标原点 | 第一章 Boss「柳龙光」毒瘴技能 |
| `vfx_boss_cannon` | `assets/glb/vfx/vfx_boss_cannon.glb` | `play` 0.55s | 4.5×3×4.5 m，命中点原点 | 第二章 Boss「刘香」火炮轰击技能 |
| `vfx_boss_slam` | `assets/glb/vfx/vfx_boss_slam.glb` | `play` 0.50s | 5×2×5 m，Boss 脚底原点 | 第三章 Boss「何兆龙」撼山震地技能 |

共同要求：

- 用现有 16 色体素色板；钢灰/石灰为主，暖色只做火星，禁止纯白大块。
- 不导出相机、灯光、透明平面、粒子贴图；用刚性方块/骨骼动画。
- 每个资产 1 材质；三角面按 `asset_contract.md` 对应行；文件 ≤0.5 MB。
- 原点、朝向、动画名严格按表；代码会按半径/长度缩放。
- 每个资产附概念图、blend、生成脚本、三视图/渲染、manifest、README。

### 3A.3 优先级
1. `vfx_boss_break`、`vfx_last_stand`、`vfx_skyfire`（P0，当前系统已在调用点留好）
2. `vfx_rolling_logs`、`vfx_fire_barrel`、`vfx_soul_tide`（P1）
3. `vfx_bounce_hit` + ART-008 LOD1/README（P1 收尾）

### 3A.4 验收
- [ ] Godot 4.7 导入无报错；每资产仅 `play`。
- [ ] 破防/背水/天火/怒潮/滚木/火油在 1600×900 夜战中能读出方向，不遮英雄。
- [ ] 长枪四档 LOD1 仍为双手突刺；远距离无旧单手动作。
- [ ] 所有文件在 `deliver_ART009_<YYYYMMDD>/` 下按 manifest 交付。

## 3B. `TASK-ART-010` 缺失独立 Boss 3D 资产补完

> 这些不是“再加一点细节”，而是当前游戏里仍在用占位/复用模型的正式资产。优先级高于纯装饰。
> **已过时：** 3B 中“代码统一放大 300%”已被 2026-11-27 用户要求覆盖；现在 Boss 按模型实际高度归一到普通倭兵 **1.5 倍（约 2.7 m）**。

### 3B.1 投矛塔已取消（2026-11-25 用户决定）
- 不再制作 `tower_spear_*.glb`。
- 首层攻击塔改为**弓箭塔**：直接复用 `tower_bow.glb` / `tower_bow_{earth,wood,stone}.glb`，塔顶放现有弓箭手模型。
- 因此本任务不需要新塔模型；后续只验收入口和弓箭手站位/比例。

### 3B.2a 第一章 Boss 细节翻新（P0，同路径替换）

第一章 Boss 不是没有资产：`assets/glb/bosses/boss_warlord_feng.glb` 已存在，且已接入；但它原本是 602 三角面的旧版主将，现在代码把 Boss 统一放大到 300%，近景会明显粗糙。

- **路径不变**：继续用 `assets/glb/bosses/boss_warlord_feng.glb`，同步更新 `_lod1.glb`；不要改代码/ID。
- 视觉方向：第一章「倭寇首领·柳龙光」的海寇头目——宽檐/角盔、重甲、长刀或重斧、披风，腰间可配暗绿毒囊/淬毒刀饰以呼应其**用毒特征技能**；保留现有 `idle/walk/attack/hit/death/skill_a/skill_b` 动画名。
- 基准高度 3.4–3.8 m（代码再乘 300%），不要预先按 10 m 建。
- 面数提升到 ≤2500，LOD1 ≤400；1 材质；重点做头部、肩甲、武器和披风轮廓，保证放大后不糊。
- 交付时附 300% 放大近景渲染，证明不是只把旧模型拉大。

### 3B.2 第二章 / 第三章独立 Boss 与三 Boss 特征技能（P0）

当前 `liu_xiang` 复用 `boss_warlord_feng.glb`，`he_zhaolong` 复用 `boss_brute_tieniu.glb`；Boss 模型统一放大 300% 后，复用会非常明显。同时，**三个 Boss 必须各自具备清晰可辨的特征技能动作与体素特效**：

| Boss | 路径 | 视觉方向 | 特征技能与配套 VFX |
|---|---|---|---|
| 倭寇首领·柳龙光 | `assets/glb/bosses/boss_warlord_feng.glb` | 宽檐/角盔、重甲、淬毒兵刃、暗绿毒囊 | **「毒瘴袭」**：`skill_a` 为向前挥斩/掷毒姿势，配 `vfx_boss_poison.glb`（暗绿 `#37452A` / 田绿 `#5C6B3C` 体素毒雾与毒刺方块） |
| 大海盗·刘香 | `assets/glb/bosses/boss_liu_xiang.glb` | 明代海上巨寇：宽檐帽/海风披风/长刀与令旗/火铳，体量更大；不要日式武士 | **「怒海炮轰」**：`skill_a` 为抬铳/挥令旗轰击姿势，配 `vfx_boss_cannon.glb`（旗红 `#A23A2F` / 墨黑 `#24211D` / 金 `#C9A24A` 体素火浪爆裂） |
| 山寇首领·何兆龙 | `assets/glb/bosses/boss_he_zhaolong.glb` | 山寇枭雄：厚甲、长柄重械/山旗，区别于刘香 | **「撼山震地」**：`skill_a` 为双手高举重械猛砸地面，配 `vfx_boss_slam.glb`（深石 `#7A7468` / 土黄 `#A98A5B` / 石灰 `#B9B3A4` 体素裂地冲击波） |
| 三者 `_lod1.glb` | `assets/glb/bosses/*_lod1.glb` | 保留头肩剪影和武器 | — |

- 原点脚底，Godot +Z；现有 Boss 动画名 `idle/walk/attack/hit/death/skill_a/skill_b` 必须齐全。
- 模型本体的基准高度建议 3.4–3.8 m；代码会再统一乘 300%，所以**不要预先按 10 m 建模**。
- 面数 ≤2500，LOD1 ≤400；材质 1 个。
- 两人不能只换颜色；头盔、肩甲、武器、披风轮廓至少有三处差异。

### 3B.3 现有资产的必要收尾（P1）
- ART-008 四档长枪 `_lod1.glb`（见 3A.1）。
- 两名新 Boss 的 manifest、README、概念图、blend、校验脚本。
- 如果时间允许，给 `boss_warlord_feng` / `boss_brute_tieniu` 补 300% 放大后的近景细节；不是新建模型。

### 3B.4 优先级
1. `boss_warlord_feng` 第一章 Boss 细节翻新 + LOD1 + `vfx_boss_poison`
2. `boss_liu_xiang` + LOD1 + `vfx_boss_cannon`
3. `boss_he_zhaolong` + LOD1 + `vfx_boss_slam`
4. ART-008 LOD1/README

---

## 3C. `TASK-ART-011` 新武器「苗刀」、盾刀改型与「五雷正法」闪电特效

> 用户最新部署：英雄新增技能「五雷正法」（需要体素闪电资产）；英雄武器新增大范围「苗刀」；原本的「腰刀」改为「盾刀」。

### 3C.1 英雄新技能「五雷正法」体素闪电链电弧：`vfx_five_thunder.glb`

> 技能设定：「五雷正法」不是垂直落雷，而是**从主将或前一个目标跳跃到下一个敌人的“闪电链”雷击技能**，升级后可增加连锁人数。因此需要一段**可按两点距离缩放拼接的水平电弧段**。

| 项目 | 规格 |
|---|---|
| 路径 | `assets/glb/vfx/vfx_five_thunder.glb` |
| 动画 | `play`，0.28–0.35 s，一次 |
| 原点与朝向 | **电弧起点 `(0,0,0)`，沿 Godot `+Z` 水平向前延伸至 `Z = 4.0 m`**（代码会按相邻目标距离缩放 Z 轴并朝向下一目标连成闪电链） |
| 尺寸 | 基准 `1.0 × 1.0 × 4.0 m`（横截面约 0.8–1.0 m，长度严格 4.0 m） |
| 形状 | 水平锯齿折线状跳跃电弧，在 `Z=0` 到 `Z=4.0` 之间左右/上下轻微折返，周围点缀 3–4 粒迸溅电火花；**严格用轴对齐长方体拼接折线**，禁止圆柱/光柱/透明平面 |
| 颜色 | 金 `#C9A24A` + 水青 `#3E5F6B` 为主，电弧核心可用极小面积布米 `#C9BE9E`；允许核心微弱自发光并在 README 登记；禁止大面积纯白 |
| 预算 | 三角面 ≤ 350，材质 1 个，文件 ≤ 0.35 MB |

### 3C.2 原本「腰刀」改为「盾刀」：`hero.glb`（同路径更新）
- 原先主将默认刀剑模型 `assets/glb/units/hero.glb`（及 `_lod1.glb`）对应武器现正式更名为**「盾刀」**。
- 请在 `hero.glb`（及对应 `_lod1.glb`）左手补上一面体素小盾/藤牌（皮甲 `#8A6A46` / 锈铁 `#6E6A63` 边），右手持单手短刀，保持 `idle/walk/run/attack/hit/death` 动画完整可用。

### 3C.3 新增主将武器「苗刀」：`hero_with_miaodao.glb` + `vfx_miaodao_slash.glb`
- **视觉定位**：修长双手大刀，**攻击范围显著大于盾刀**（适合大开大合横扫割草）。
- **主将模型**：`assets/glb/units/hero_with_miaodao.glb`（及 `_lod1.glb`）：
  - 主将双手握持修长苗刀（刀身长度明显长于盾刀，约 1.8–2.1 m，整体体态参考 `hero_with_spear` 的双手握持思路，但刀身有明显弧度阶梯体素感）。
  - `attack` 动作：**大开大合的双手宽弧横扫 / 斜劈**（0.40–0.48 s，命中帧约 0.14–0.18 s），脚底稳固不滑步。
- **苗刀大范围刀风特效**：`assets/glb/vfx/vfx_miaodao_slash.glb`：
  - 动画 `play` 0.24–0.30 s；原点脚底 `(0,0,0)`，+Z 朝前。
  - **大范围**：水平弧度宽阔（约 130°–150°），基准半径/前伸 **3.8–4.2 m**（明显大于盾刀刀光），2–3 层阶梯体素刀气，石灰/布米为主、金/旗红点缀锋芒。
  - 三角面 ≤ 350，材质 1 个，文件 ≤ 0.35 MB。

### 3C.4 操作手感专项：闪避动作、三段连击与受击/残影体素特效（P1）

> **代码侧已接**：`vfx_five_thunder`、`vfx_miaodao_slash`、`vfx_dash_afterimage`、`vfx_hit_spark` 以及 `hero_with_miaodao` 都有回退路径；资产到位后按文件名自动接管。Boss 的 `vfx_boss_poison/cannon/slam` 也已接代码，缺件时用现有程序化 AoE 兜底。

> 为提升动作割草手感，请配合制作以下高难度动作与体素特效资产：

1. **主将闪避滑步动作 `dash`**（为 `hero.glb`、`hero_with_miaodao.glb`、`hero_with_spear.glb`、`hero_with_bow.glb`、`hero_with_firelance.glb` 补充 `dash` 动画）：
   - 0.22–0.28 s，一次；低重心向前/侧向滑步冲刺动作，不烘焙根位移（位移由代码控制），动作收尾顺滑衔接 `idle`/`run`。
2. **近战三段连击动作 `attack_1` / `attack_2` / `attack_3`**（优先 `hero.glb` 盾刀与 `hero_with_miaodao.glb` 苗刀）：
   - `attack_1`：左向右轻快斜劈（0.28–0.32 s）；
   - `attack_2`：右向左反手横斩（0.28–0.32 s）；
   - `attack_3`：沉肩蓄力重劈/大横扫（0.38–0.44 s，幅度明显更大），让割草有清晰的轻重拍节奏。
3. **闪避残影特效 `assets/glb/vfx/vfx_dash_afterimage.glb`**：
   - `play` 0.25 s；脚底原点；由 3–4 个渐消的水青 `#3E5F6B` / 石灰 `#B9B3A4` 体素残影块组成，表现高速滑步轨迹（三角面 ≤ 200）。
4. **命中爆裂碎屑特效 `assets/glb/vfx/vfx_hit_spark.glb`**：
   - `play` 0.18 s；命中点原点；4–6 粒向外迸溅的体素小方块（金 `#C9A24A` / 布米 `#C9BE9E`），强化刀刀到肉的打击反馈（三角面 ≤ 150）。

## 3D. `TASK-ART-012` 界面贴图与图标（P0，生图；2026-11-26 新增）

> **为什么要做**：用户认为界面“AI 味”重。诊断（`docs/qa/ui_ai_flavor_audit_20261126.md`）结论：界面的“质感”全靠代码画描边和渐变，没有真实材质；图标是“方框里放一个字”。帝国时代 4 那种精致来自**贴图材质**和**画出来的图标**。
> Opus 已把代码改好：**下面每个文件只要按路径放进项目，游戏会自动换上**；文件不存在就继续用代码画的版本。所以**文件名、目录、尺寸、边距必须逐字一致**。
> **本任务全部用你的图片生成功能出图，不做 Blender 场景渲染。** 这是 2D 界面素材，第 1 章“只能轴对齐方块”的规则只对**图标**生效（图标是体素小物件）；**贴图**是平面材质。

### 3D.1 参考图（生图时作为输入图片一起给）

| 用途 | 参考图 |
|---|---|
| 已交付的资源图标（图标风格基准） | `assets/ui/icons/food.png`、`materials.png`、`gold.png`、`troops.png` |
| 主将与武器 | `deliver_ART003_20261124/renders/hero_weapons.png`、`deliver_ART003_20261124/renders/weapon_poses/hero*_idle_01.png`；苗刀、盾刀用 ART-011 交付的模型截图 |
| 三档守军 | `deliver_ART003_20261124/renders/tiers_{spear,sword,archer,gunner}.png` |
| 城池建筑 | `deliver_ART003_20261124/renders/model/<asset_id>/three_quarter.png` |
| 首页背景（整体色调） | `assets/ui/menu_backdrop_1080.png` |

每张图：出 2–4 张候选 → 按本节自检 → 不过就改提示词或换参考图重出，最多 6 轮 → 提示词、参考图、结果记进 `art_source/concepts/prompts.md` 的“ART-012”一节。后期只允许裁切、去底、整体亮度微调，不允许手工重画或拼贴。

### 3D.2 统一风格

- **配色**：只用体素 16 色板里的暖色：墨黑 `#24211D`、深木 `#3F2C1E`、木褐 `#6B4B32`、土黄 `#A98A5B`、布米 `#C9BE9E`、金 `#C9A24A`、旗红 `#A23A2F`、锈铁 `#6E6A63`、石灰 `#B9B3A4`。**不要蓝色、紫色、霓虹色**（蓝色在界面里只留给“我方”阵营标记，代码自己画）。
- **材质**：黑漆木、旧铜、铸铁、旧宣纸——明代器物感（漆器、铜包角、铁钉）。**不要**西式盾牌纹章、哥特花纹、日式纹样、奇幻宝石。
- **光向**：统一左上方 45°，阴影向右下。
- **PNG 透明底**。生图做不出透明底：交纯色底并在 README 写明，由主开发去底。
- 没有任何文字、字母、数字、印章字、符文。

### 3D.3 九宫格贴图 `assets/ui/skin/`（P0）

九宫格：图片四个角原样保留，四条边沿边方向拉伸，中间整块拉伸。所以：
- **四个角**放装饰（铜包角、铁钉）；
- **四条边**必须是沿边方向**可重复**的花纹（直的铜条、顺边木纹），不能有只出现一次的图案；
- **中间区域**必须平、低对比、**偏暗**（卡牌除外），拉伸后看不出变形，上面要压布米色文字；
- 表里“边距”= 角的大小（px）。角饰必须完全落在边距内。

| 文件 | 尺寸 | 边距 | 内容 | 游戏里用在 |
|---|---|---|---|---|
| `panel_heavy.png` | 256×256 | **28** | 黑漆木板：中间深色漆面（约 `#1E1B17`）、极细木纹；四边 6–8 px 旧铜包边；四角铜包角 + 一颗铁钉 | 每屏唯一的重框：弹窗、战斗底部指挥栏、主菜单左侧木牌、过场对话框 |
| `panel_plain.png` | 128×128 | **14** | 暗漆面板：中间约 `#2A2520`，边缘 2 px 古铜细线，**四角无装饰**，边缘轻微磨损 | 所有普通面板 |
| `card_common.png` | 300×360 | **26** | 卡牌：**中间旧宣纸**（布米偏暖、四周略暗），外框**铸铁**（锈铁），四角小铁钉 | 三选一卡·寻常 |
| `card_rare.png` | 300×360 | **26** | 同上，外框**古铜**，四角铜包角 | 三选一卡·稀有 |
| `card_epic.png` | 300×360 | **26** | 同上，外框**鎏金**，四角方折线云纹包角（不要圆滑卷草），外框内侧一道旗红细线 | 三选一卡·史诗 |
| `button_red.png` | 192×56 | **14** | 主按钮：朱漆（旗红，上半部稍亮），2 px 古铜描边，四角无装饰 | 开始游戏、选择、继续等主按钮 |
| `button_red_hover.png` | 192×56 | **14** | 同上，整体提亮约 12%，描边更亮 | 悬停 |
| `button_red_pressed.png` | 192×56 | **14** | 同上，压暗约 15%，去掉上半部亮面 | 按下 |
| `button_dark.png` | 192×48 | **12** | 次级按钮：暗漆木（深木压暗），1 px 古铜细边 | 菜单项、“跳过”等 |
| `button_dark_hover.png` | 192×48 | **12** | 同上，提亮约 10%，描边换金色 | 悬停 |

**卡面说明**：卡上的文字用**深墨色**压在宣纸上。扣除 26 px 边距后的中间区域：上 25% 放图标，中 45% 放卡名和说明，下 20% 放“选择”按钮——这三块不要放纹样。

**提示词骨架**：
```text
flat UI texture for a game, orthographic front view, no perspective, Ming dynasty Chinese lacquerware and aged bronze,
<本张内容>, decoration only in the four corners, straight repeatable edges, plain low-contrast center for text,
warm muted palette (ink black, dark wood, wood brown, ochre, cloth beige, muted gold, banner red, rust iron),
soft light from top-left, transparent background outside the panel
negative: no text, no letters, no symbols, no blue, no purple, no neon, no gems, no western heraldry, no gothic ornament,
no Japanese patterns, no perspective, no glow, no lens flare
```

**自检（每张）**
- [ ] 在图片软件里按九宫格方式横向拉到 3 倍、纵向拉到 2 倍：角不变形、边看不出接缝、中间看不出拉伸
- [ ] 中间压一行布米色字（卡面压墨色字）清楚可读
- [ ] 角饰全部在边距以内
- [ ] 没有蓝、紫
- [ ] 三张卡并排一眼分得出铁 / 铜 / 金

另交 `art_source/concepts/skin_sheet.png`：按实际尺寸拉伸后并排（弹窗 900×600、卡牌 300×360 ×3、按钮 380×60、指挥栏 1560×140）。

### 3D.4 图标 `assets/ui/icons/`（卡牌、兵种 P0；其余 P1）

统一规格：**256×256 透明底**；体素小物件（看得见方块），3/4 俯视，左上光；物件占画面 80%；1–2 px 深色外描边；**和已交付的 4 个资源图标同一风格**；每组并排交一张 `art_source/concepts/icons_<组名>_sheet.png`，大小、光向、描边粗细一致。

**① 卡牌类别 `icons/cards/`（P0，18 个）**——三选一卡面中间的大图标，游戏按卡牌的“类别”字段选图：

| 文件 | 类别 | 画什么 |
|---|---|---|
| `tower.png` | 塔防 | 一座小木箭楼 |
| `formation.png` | 军阵 | 三面并排小方旗 |
| `archery.png` | 弓术 | 拉开的弓 + 一支箭 |
| `firearm.png` | 火器 | 一杆火铳（参照火铳主将的武器） |
| `economy.png` | 经济 | 一叠铜钱 + 一枚元宝 |
| `blade.png` | 刀术 | 一把单手刀（参照盾刀主将的刀） |
| `spear.png` | 枪术 | 长枪枪头（参照长枪主将） |
| `bastion.png` | 城防 | 一段石城墙垛口 |
| `survival.png` | 生存 | 一个药葫芦 |
| `melee.png` | 近战 | 交叉的刀与盾 |
| `support.png` | 辅助 | 一面战鼓 |
| `break.png` | 破韧 | 一面裂开的盾 |
| `technique.png` | 战技 | 一卷竹简兵书 |
| `miaodao.png` | 苗刀 | 一把长柄苗刀（参照 ART-011 苗刀） |
| `element.png` | 元素 | 一团方块火焰 + 一块冰 |
| `burn.png` | 灼烧 | 一个点燃的火油罐 |
| `thunder.png` | 雷法 | 一道方折线闪电 + 一张空白符纸（**符上不要字**） |
| `default.png` | 兜底 | 一枚古铜虎符 |

**② 兵种 `icons/units/`（P0，4 个）**——城池兵营每行兵种前的小图标（34 px 显示，剪影要粗）。画**头盔 + 兵器**半身，参照精英档：`spear.png`、`sword.png`（刀盾）、`archer.png`、`gunner.png`。

**③ 主将技能 `icons/skills/`（P1，3 个）**——战斗指挥栏技能格（72 px 显示）：`skill.png`（E 武器技能：一道方块刀光弧）、`sprint.png`（Shift 闪 / 跑：踏步的靴子 + 三道速度线）、`secondary.png`（R 副技能：一面令旗）。

**④ 主将头像 `icons/weapons/`（P1，5 个）**——指挥栏左侧主将头像（74 px 显示），主将半身持该武器，严格参照对应模型：`sword.png`（盾刀，`hero.glb`）、`spear.png`、`bow.png`、`firelance.png`、`miaodao.png`。

**⑤ 城池建筑 `icons/buildings/`（P1，7 个）**——城池卷宗标题旁的图标，画该建筑模型的缩小 3/4 视图：`farm.png`（农渔大院）、`logging.png`（伐木场）、`trade.png`（市集）、`barracks.png`（兵营）、`armory.png`（铁匠铺）、`wall.png`（城门楼）、`city_hall.png`（宗祠）。

**提示词骨架**：
```text
single game icon, one voxel object built from visible axis-aligned cubes, 3/4 top-down view, centered, fills 80% of the frame,
<物件>, same style as the attached resource icons, matches the attached reference model exactly,
warm muted palette (ink black, dark wood, wood brown, ochre, cloth beige, muted gold, banner red, rust iron, lime white),
soft light from top-left, thin dark outline, transparent background
negative: no text, no letters, no blue, no purple, no glow, no background scene, no pedestal
```

### 3D.5 交付与验收

- 目录 `deliver_ART012_<日期>/`，内部结构与游戏一致：`assets/ui/skin/*.png`、`assets/ui/icons/{cards,units,skills,weapons,buildings}/*.png`；`art_source/concepts/` 放候选、`skin_sheet.png`、各组 sheet；`prompts.md` 加“ART-012”一节；README 写每张贴图的边距、哪些没做到透明底、已知偏差。
- **先交**：`panel_heavy`、`card_*` 三张、`button_red*` 三张、卡牌图标 18 个、兵种图标 4 个；其余随后。
- 验收：
  - [ ] 文件名、目录、尺寸、边距与 3D.3 / 3D.4 逐字一致
  - [ ] 贴图拉伸自检全过；`skin_sheet.png` 无变形
  - [ ] 图标每组并排一致，兵器甲胄与参考模型一致
  - [ ] 全部无文字、无蓝紫

---

## 3E. `TASK-ART-013` 完善全游戏美术（2026-11-27 新增）

> **接入状态（2026-11-27）：已并入 `assets/`。** 36 个 GLB、57 张 PNG 全部导入并接代码：战场地面 v2/海滩/散件、ch01 木栅营寨与草棚、换树；章节选择与战役纪事横幅、结算插画、ch02/ch03 过场、Boss 头像、塔图标、24 条永昌志配图、游戏图标、`docs/press/` 宣传图。`test_runner` 增加存在性断言（逻辑测试 503 项）。
>
> **来源**：用户问“还需要什么美术资产来完善游戏”，Opus 对照 11-26 截图列出 10 项，用户要求**全部交给 Sol**。
> **两种做法，不要混**：
> - **3D 模型**（13.1–13.3）：照第 1 章硬规则建模（轴对齐方块、16 色板、1 网格 1 材质），交 `.glb` + `_lod1.glb` + `.blend` + 生成脚本。**只建模，不摆场景渲染。**
> - **2D 图片**（13.4–13.10）：一律用**生图功能**，严格参照已交付模型（参考图作为输入图片），流程同 ART-012（第 3D 章 3D.1）：每轮 2–4 张候选、自检、最多 6 轮、记入 `prompts.md`；后期只许裁切、去底、整体亮度微调。
> **接入由主开发做**（问题清单 P1-23），Sol 不改代码。**路径、尺寸必须逐字一致。**

### 3E.0 本批通用参考图（生图时作为输入图片）

| 用途 | 参考图 |
|---|---|
| 当前战场 / 城池画面 | `.screenshots/04_battle_hero.png`、`05_battle_strategy.png`、`12_city.png` |
| 主将与武器 | `deliver_ART003_20261124/renders/hero_weapons.png`、`deliver_ART003_20261124/renders/weapon_poses/hero*_idle_01.png`；盾刀、苗刀用 ART-011 交付截图 |
| 守军三档 | `deliver_ART003_20261124/renders/tiers_{spear,sword,archer,gunner}.png` |
| 倭寇 / Boss | `deliver_ART003_20261124/renders/opposing_and_siege.png`、`deliver_ART003_20261124/renders/weapon_poses/enemy_*_idle_01.png`、`boss_*_idle_01.png`；刘香、何兆龙、柳龙光用 ART-010 交付截图 |
| 城门楼与城墙 | `deliver_ART003_20261124/renders/model/gate/three_quarter.png` |
| 整体色调 | `assets/ui/menu_backdrop_1080.png`、`assets/ui/cutscene/ch01_0*.png` |
| 界面风格 | `assets/ui/skin/panel_heavy.png`、`assets/ui/icons/cards/*.png`（ART-012 已交付） |

---

### 3E.1 战场地面与敌人来路（P0，3D）

**问题**：英雄视角下大半个屏幕是 3×2.4 m 的灰色石板方格（`fort_builder.gd` 第 199–211 行用代码铺的），看起来像调试地板；敌人从画面上方（+Z）刷出，那里没有任何“来路”。

**① `assets/glb/fort/battlefield_ground_v2.glb`**
- 覆盖范围：x −19…+19、z −20…+36（38×56 m），**原点在 (0, 0, 8)**，即模型以原点为中心向四周各展开 19 m / 28 m；地面顶面 y = 0.05（比现在的石板略高，主开发会删掉代码铺的石板）。
- 方块粒度：地形 1 m 块为主，细节 0.25 m 块。面数 ≤ 6000（LOD1 ≤ 2500）。
- 内容（从城门 z −20 往敌方 z +36）：
  1. 中间一条 6–8 m 宽的**夯土官道**（土黄、木褐），两条深色车辙（0.25 m 宽、凹 0.05 m），路面有零星碎石；
  2. 官道两侧是**踩秃的草地**（田绿 / 暗绿交错，不规则边缘），越靠城门越秃、越多泥；
  3. 3–5 个**雨后水洼**（水青，0.05 m 下凹，不规则阶梯边缘），放在路边，不放在路中间；
  4. 城门前 z −20…−14 是一片踩实的泥地（深一档的土黄），这里是近战最密集的地方，**不要放任何凸起物**；
  5. 远端 z +28…+36 地面逐渐过渡到沙土（布米偏土黄），接下面的海滩。
- **可走区域不能有凸起高于 0.3 m 的东西**（单位不做爬坡）。凸起物只放在 |x| > 15 的路边。

**② 路边散件 `assets/glb/props/`**（每件 ≤ 400 面，原点底面中心，主开发按需摆放）

| 文件 | 内容 | 尺寸约 |
|---|---|---|
| `stump_a.glb` | 断木桩 | 0.6×0.5×0.6 |
| `cart_broken.glb` | 翻倒的板车（一轮朝天） | 2.4×1.0×1.4 |
| `rock_cluster.glb` | 三块大小不一的石头 | 1.6×0.8×1.2 |
| `grass_tuft.glb` | 一簇高草（暗绿 + 田绿） | 0.6×0.5×0.6 |
| `banner_fallen.glb` | 倒地的破军旗（旗红，旗面无字） | 2.0×0.3×0.8 |
| `spike_barrier.glb` | 拒马（交叉尖木） | 2.0×1.2×0.8 |

**③ 敌人来路 `assets/glb/fort/landing_shore.glb`**
- 放在 z +36…+50、x −24…+24（48×14 m），原点在 (0, 0, 36) 的**前边缘中点**（即模型从原点向 +Z 延伸）。
- 内容：沙滩（布米 / 土黄）→ 浅水（水青，0.1 m 低于沙面）；**两艘靠岸的倭船**（见下）斜插在浅水里；沙滩上散落木箱、绳索、插地的火把杆（火把头用金色，可登记为自发光）。
- 面数 ≤ 5000（LOD1 ≤ 2000）。

**④ `assets/glb/props/wokou_ship.glb`**（倭寇关船，单独一个文件，海滩里也用它）
- 长 10 m、宽 3 m、高 4 m（含桅杆）；船首朝 −Z（朝城门）。
- **体素阶梯船身**（深木、木褐），平底，船头低矮；一根桅杆，**方形帆**用布米色、帆面有横向竹撑条（深木）。
- **不要**日式家纹、旗帜文字、红白配色太艳；船舷挂几个圆盾（锈铁）表现海寇。
- 面数 ≤ 1800（LOD1 ≤ 800）。
- 参考生图：先用生图出一张设定图（侧面 + 3/4），提示词加 `16th century East Asian pirate junk-like boat with a single square sail, blocky voxel` 与负面 `no Japanese crest, no text, no flags with symbols`，自检通过再建模。

**验收**：`renders/compare/battlefield_v2.png`——把 ①③④ 和现有城墙、城门放在一起的**单模型拼合检查图**（白底，正交俯视 + 一张 3/4，不打场景光、不出成品画面），确认尺寸与坐标对得上。

---

### 3E.2 第一关营寨（P0，3D）

**问题**：第一关是嘉靖三十七年（1558），**永昌堡要到 1559 年才建成**，过场里也是“临时木栅营寨”；但现在第一关打的仍是永昌堡的石城墙和城门楼，前后矛盾。

| 文件 | 替换谁 | 尺寸 / 原点 | 内容 |
|---|---|---|---|
| `assets/glb/fort/palisade.glb` | `wall_*.glb`（第一关） | **与 `wall_earth.glb` 完全同尺寸、同原点**（打开它量） | 一排削尖的原木桩（木褐 / 深木，桩高不齐 ±0.25 m），中段用两道横木绑住（布米色绳结），背面有斜撑 |
| `palisade_damaged.glb` | `wall_*_damaged.glb` | 同上 | 2–3 根桩折断或倾斜，缺一个口子，地上散落断木 |
| `camp_gate.glb` | `gate.glb`（第一关） | **与 `gate.glb` 同宽、同原点**；高度降到约 6 m | 两座木搭望台夹一扇木栅门，望台上有草顶（土黄阶梯），无匾额 |
| `camp_gate_damaged.glb` | `gate_damaged.glb` | 同上 | 一侧望台塌了一半，门扇歪斜 |
| `straw_hut.glb` | 城内建筑（第一关） | 4×3×4 m，原点底面中心 | 草棚：四根木柱 + 阶梯草顶，棚下堆几袋粮（土黄） |
| `camp_fire.glb` | — | 1.2×0.8×1.2 m | 一圈石头围的篝火，火焰用旗红 + 金（金登记自发光），可做 `idle` 循环 0.6 s 的火苗跳动 |

- 面数：palisade / 破损 ≤ 1200；camp_gate / 破损 ≤ 1600；straw_hut ≤ 700；camp_fire ≤ 200。各配 LOD1。
- 先用生图出一张“营寨全景设定图”（参照 `assets/ui/cutscene/ch01_01.png`、`ch01_02.png` 的营寨），自检通过再建模，保证与过场插画一致。
- **主开发接入**：第一关城池和战斗时用这套替换石城墙、城门楼与城内建筑（问题清单 P1-23）。

---

### 3E.3 换掉像樱花的树（P0，3D）

**问题**：战略视角下城外的树冠是粉色的（`05_battle_strategy.png` 城外两侧），会被认成樱花——这是日式元素，违反风格锁。

- **同路径覆盖** `assets/glb/props/tree_a.glb`、`tree_b.glb`（尺寸保持约 3.6×4.7×3.4 m，原点不变），再新增 `tree_c.glb`：
  - `tree_a` = **樟树**：粗干、宽圆冠（阶梯），暗绿为主、田绿高光；
  - `tree_b` = **马尾松**：细高干、分三层的平展针叶团（暗绿）；
  - `tree_c` = **竹丛**：6–8 根细竹（田绿）+ 顶部叶簇，高 5 m。
- 树冠**只能用田绿、暗绿**，枝干用木褐 / 深木，**不得出现粉、红、紫、白色的花**。
- 面数各 ≤ 500，配 LOD1。
- 如果换模型后游戏里还是粉色，说明颜色是代码染的——在 README 里写一句，主开发去查。

---

### 3E.4 章节插画（P1，生图）

章节选择页现在三张卡全是文字（`02_chapters.png`）。每关一张横幅插画，也用在进关时的章节卡上。

| 文件 | 尺寸 | 画面 | 史实边界 |
|---|---|---|---|
| `assets/ui/chapters/ch01.png` | 1200×500 | 雨夜，临时木栅营寨（同 3E.2），远处海边倭船火把成排，寨口两名主将剪影（王沛刀盾、王德长枪） | **不能出现石城墙与城门楼**；不画血 |
| `ch02.png` | 1200×500 | 白天阴风，永昌堡石城墙与城门楼（参照 gate），城外海面上刘香的船队，一艘火船冒着黑烟靠近水门 | 刘香围攻为史实，画面为游戏化 |
| `ch03.png` | 1200×500 | 黄昏，孤城远景：永昌堡被敌营火光包围，远处两座邻堡冒烟（已失守），城头旗帜仍在 | 何兆龙之乱、独守八十余日为史实 |

- 构图：主体放在中间 60%，**左右两侧 20% 和下方 30% 是暗部**（卡片会在这些位置压文字），无文字。
- 每张另存一份 1920×800 版本 `ch0N_wide.png`，用于进关章节卡。

---

### 3E.5 塔位图标与主将头像（P1，生图）

**① 塔攻击类型 `assets/ui/icons/towers/`**（256×256 透明底，风格同 ART-012 卡牌图标）——战斗底部塔位卡上的“石 / 弩 / 炮”按钮和城池塔位卷宗

| 文件 | 画什么 |
|---|---|
| `attack_spear.png` | 投石 / 投矛：一筐石块 + 一根短矛 |
| `attack_bow.png` | 一具床弩（参照 `tower_bow`） |
| `attack_cannon.png` | 一门佛郎机炮（参照 `tower_cannon`） |
| `attack_firelance.png` | 一杆三眼火铳（参照 `tower_firelance`） |
| `defense_earth.png` | 一段夯土墙（土黄分层） |
| `defense_wood.png` | 一段木板墙 |
| `defense_stone.png` | 一段条石墙 |

**② Boss 头像 `assets/ui/portraits/bosses/`**（512×512，**风格与 `assets/ui/portraits/wang_pei.png` 一致**：胸像、深色纯底、左上光）——Boss 血条左侧、结算页“本局主将”

| 文件 | 角色 | 参照模型 | 要点 |
|---|---|---|---|
| `warlord_feng.png` | 倭寇首领·柳龙光 | `boss_warlord_feng.glb`（ART-010 翻新版） | 凶悍，持毒刃，刃上有暗绿毒色 |
| `strategist_liu.png` | 海寇军师·柳七 | `boss_strategist_liu.glb` | 阴沉，羽扇或短弓 |
| `brute_tieniu.png` | 巨寇·铁牛 | `boss_brute_tieniu.glb` | 巨汉，肩扛重锤 / 重斧 |
| `liu_xiang.png` | 大海盗·刘香 | `boss_liu_xiang.glb` | 海盗船主，头巾、火绳 |
| `he_zhaolong.png` | 山寇首领·何兆龙 | `boss_he_zhaolong.glb` | 山寇枭雄，重甲 |

- 刘香、何兆龙是史实人物，**长相无史料，按游戏模型设计，不冒充真实肖像**。
- Boss 头像统一朝**左**（和右侧的主将相对）。

---

### 3E.6 结算插画（P1，生图）

结算页背景现在是一个大水印字（`07_results.png`）。

| 文件 | 尺寸 | 画面 |
|---|---|---|
| `assets/ui/results/victory.png` | 1920×1080 | 清晨，城头上守军（三档守军混编）举起兵器，城门紧闭，城外倭寇退向海边；暖金色晨光 |
| `assets/ui/results/defeat.png` | 1920×1080 | 雨中，城门破开，城墙冒烟，一面倒下的旗插在泥里；冷灰色调，无人物特写，**无血** |

- **右侧 55% 是暗部**（结算数据压在这里），主体放在左侧 45%。
- 第一关的剧情杀结局用 `defeat.png` 不合适（当时没有永昌堡城墙），另出一张 `assets/ui/results/ch01_sacrifice.png`：雨停，木栅营寨残破，倒下的旗旁边放着一把刀和一杆长枪（与过场 `ch01_04.png` 同一处，不同角度）。

---

### 3E.7 第二、三关开场插画（P1，生图）

只有第一关有过场。第二、三关各做 2 张开场图，代码用和第一关一样的轮播（只配旁白，不做角色对话）。尺寸 1920×1080，**下方 28% 留暗**（压旁白字幕），参照 ART-006 的做法。

| 文件 | 画面 | 旁白（主开发写进 narrative.json，仅供构图参考） |
|---|---|---|
| `assets/ui/cutscene/ch02_01.png` | 海面上刘香的船队逼近永昌堡，船头火炮 | 崇祯五年，海盗刘香率船队围攻永昌堡。 |
| `ch02_02.png` | 城头上王至彪率义师与巡检司官兵布防（王至彪用士兵档模型加披风，长相按游戏设计） | 王至彪率义师与巡检司官兵共同御敌。 |
| `ch03_01.png` | 夜里，远处两座邻堡火光冲天 | 顺治五年，何兆龙引海盗船千余来犯，永兴堡、宁村所相继被攻破。 |
| `ch03_02.png` | 城内粮仓前，守军分发所剩不多的粮食，人群疲惫但城头灯火未灭 | 唯永昌堡严防八十余日。 |

---

### 3E.8 游戏图标（P2，生图；比赛提交需要）

现在的 `assets/icon.png` 是平面像素图，还写着“永昌”两个字，和体素风格不符。

- `assets/icon.png`：**512×512**，透明底；体素城门楼（参照 gate）正面 3/4，门洞里透出暖光，城楼顶一面旗红小旗；**无文字**。缩到 32×32 时剪影仍能认出是城门。
- 另交 `assets/icon_256.png`、`icon_128.png`、`icon_64.png`、`icon_32.png`（从 512 缩放后，32 px 那张如果糊了可以单独再生一张更简化的）。
- 主开发会用它生成 Windows 的 `.ico`。

---

### 3E.9 封面与宣传图（P2，生图；比赛提交需要）

| 文件 | 尺寸 | 内容 |
|---|---|---|
| `docs/press/cover_1920x1080.png` | 1920×1080 | 以首页背景为基础（同构图、同人物），**上方中间留出标题位置**（约宽 50%、高 25% 的平整天空） |
| `docs/press/cover_1920x1080_title.png` | 1920×1080 | 同上，但主开发会在标题位置加“永昌堡”标题字——**Sol 不加字**，只交无字版 |
| `docs/press/cover_square_1080.png` | 1080×1080 | 正方形构图：刀盾主将居中，身后城门楼 |
| `docs/press/banner_1200x400.png` | 1200×400 | 横幅：城墙全景 + 四名主将小剪影 |

- 游戏截图由主开发截，不需要 Sol 做。

---

### 3E.10 永昌志配图（P2，生图）

“永昌志”有 24 个条目，现在都是纯文字。每条一张 **640×360** 小插图，放 `assets/ui/codex/<id>.png`。史实条目画**场景**，不画具体人物长相；玩法条目画**游戏里的东西**（体素风格）。

| id | 条目 | 画什么 |
|---|---|---|
| `ycb_built_1559` | 永昌堡的兴建 | 工匠搬条石筑墙，脚手架 |
| `wangpei_wangde_1558` | 王沛、王德抗倭牺牲 | 雨中木栅营寨远景（同 3E.2） |
| `wangpei_wangde_battle_1558` | 王沛、王德抗倭牺牲（战事） | 营寨口两个背影迎向倭船火把 |
| `ycb_scale` | 堡城尺度与防御结构 | 永昌堡城墙俯视长卷 |
| `ycb_city_layout` | 城内河渠、农田与石桥 | 城内河渠 + 石桥 + 田 |
| `ycb_never_breached` | “永昌堡从未被攻破”之说 | 夕阳下完整的城门楼 |
| `wokou_raids_1553` | 嘉靖年间温州倭患 | 海边村落远处的倭船 |
| `ch01_fictional` | 筑堡前夕的营寨守御 | 营寨篝火边的乡勇 |
| `voxel_art` | 方寸匠心·体素堡城 | 体素城池微缩景观（俯视） |
| `liuxiang_siege_1632` | 崇祯五年刘香围攻永昌堡 | 用 3E.7 `ch02_01` 的同一场景另一角度 |
| `hezhaolong_siege_1648` | 顺治五年何兆龙之乱 | 用 3E.7 `ch03_01` 的同一场景另一角度 |
| `ycb_four_gates` | 四门四水门 | 一座水门：拱洞下有小船通过 |
| `ycb_wall_structure` | 石砌夯填的堡墙 | 城墙剖面：外侧条石、内侧夯土 |
| `ycb_canals` | 二渠通舟 | 城内水渠上的小船 |
| `ycb_farmland` | 堡内良田 | 城墙内侧的稻田 |
| `game_dual_mode` | 英雄与战略双模式 | 左半近景主将、右半俯视战场 |
| `game_shared_defense` | 共享城防与四塔位 | 城墙前四座塔一字排开 |
| `game_limited_resources` | 有限粮材与一次性收取 | 粮袋、原木、元宝堆在一起（参照资源图标） |
| `game_unit_tiers` | 扩编与精训 | 民兵 / 士兵 / 精英三人并排 |
| `game_card_builds` | 关底掉卡与流派构筑 | 三张卡牌摊开（参照 `card_*` 贴图，卡面无字） |
| `game_tech_tree` | 永昌武库 | 兵器架上的刀枪弓铳 |
| `game_disasters` | 天灾预警 | 暴雨中的城墙 + 闪电 |
| `game_boss_skills` | 主将特征技能 | 三名 Boss 剪影 |
| `game_accessibility` | 可读性与辅助选项 | 简洁的城门剪影 + 大号阵营色环（我方蓝、敌方红） |

---

### 3E.11 优先级、交付与验收

| 优先级 | 内容 | 截止 |
|---|---|---|
| **P0** | 3E.1 战场地面 / 散件 / 海滩 / 倭船；3E.2 营寨；3E.3 换树 | **11-29** |
| P1 | 3E.4 章节插画；3E.5 塔图标 + Boss 头像；3E.6 结算插画；3E.7 开场插画 | 11-30 |
| P2 | 3E.8 游戏图标；3E.9 封面；3E.10 永昌志配图 | 12-02 |

- 交付目录 `deliver_ART013_<日期>/`，内部结构与游戏一致（`assets/glb/**`、`assets/ui/**`、`docs/press/**`）。
- README：3D 部分写每个模型的尺寸、原点、面数、替换关系；2D 部分写每张图的留白区域、参照了哪些模型、已知偏差。
- 验收：
  - [ ] 3D 全部过 `validate_voxel_style.py`；面数在上限内；同尺寸替换件与原件原点一致
  - [ ] 地面可走区域无 > 0.3 m 凸起；树冠无粉 / 红 / 紫 / 白
  - [ ] 第一关相关的所有画面（营寨、章节图、结算图、永昌志）**都没有石城墙和城门楼**
  - [ ] 2D 全部无文字、无血；人物与参考模型一致；留白区域符合各表要求
  - [ ] 文件名、目录、尺寸逐字一致

---

## 4. 交付结构、manifest 与 README

```text
deliver_ART008_<YYYYMMDD>/
  art_source/concepts/spear_thrust_shape.png
  art_source/concepts/spear_thrust_overlay.png
  art_source/blend_files/vfx_spear_thrust.blend
  art_source/blend_files/hero_with_spear.blend
  art_source/blend_files/militia_spear.blend
  art_source/blend_files/soldier_spear.blend
  art_source/blend_files/unit_spear.blend
  art_source/blender_scripts/gen_spear_thrust.py
  art_source/blender_scripts/validate_voxel_style.py
  assets/glb/vfx/vfx_spear_thrust.glb
  assets/glb/units/hero_with_spear.glb
  assets/glb/units/militia_spear.glb
  assets/glb/units/soldier_spear.glb
  assets/glb/units/unit_spear.glb
  renders/spear_thrust_overlay.png
  renders/attack_hero.png
  renders/attack_militia.png
  renders/attack_soldier.png
  renders/attack_elite.png
  art_source/asset_manifest.csv
  README_delivery.md
```

### 4.1 `asset_manifest.csv`

列顺序固定：

```csv
asset_id,category,source_script,blend,glb,bounds_x,bounds_y,bounds_z,tris,materials,animations,author_ai,human_edits,license,prompt_ref,status,notes
```

- 特效 `animations` 填 `play`；模型填 `attack` 等现有动作；`author_ai` 填 `GPT-6.2 Sol`；`license` 填 `项目自制`。
- `status` 用 `delivered`；`notes` 写明“AI 概念图仅作参考，未入包；枪风由主开发接入”。

### 4.2 `README_delivery.md` 必须包含

1. 本批 asset_id 与新建/重做。
2. 原点、朝向、基准长度、动画时长与命中帧。
3. 自发光登记（如果有）。
4. 概念图到模型的偏差说明。
5. 复现命令：`blender --background --python ...`。
6. `validate_voxel_style.py` 输出与三角面/材质/动画清单。
7. 已知风险。

### 4.3 体素校验脚本

必须交付并运行 `validate_voxel_style.py`，逐面检查法线是否只沿 ±X/±Y/±Z；失败时非 0 退出。不得只交渲染图。

---

## 5. 验收清单

**通用**

- [ ] 路径/文件名与本文一致，大小写一致。
- [ ] 1 材质、1 网格，无相机/灯光/空物体/参考图对象。
- [ ] 原点正确；Scale = 1；正面朝 Godot +Z。
- [ ] 尺寸误差 ≤ 5%；三角面不超预算。
- [ ] 只用 1.2 色板；无贴图噪点/渐变/纯白大块。
- [ ] `validate_voxel_style.py` 通过。
- [ ] Godot 4.7 导入无报错、无材质/动画丢失。
- [ ] 模型与概念图上没有任何文字。

**长枪专项**

- [ ] `vfx_spear_thrust` 向前 2.4 m，主体 Y 0.80–1.50 m，不贴地、不是扇形。
- [ ] 2–3 层体素枪风，尖端收窄；不是纯白/亮橙大光晕。
- [ ] `play` 0.20–0.26 s；结尾体素完全消失；无根位移。
- [ ] 4 个长枪模型的 `attack` 是向前突刺；命中帧约 0.10–0.14 s（或 README 说明实际值）。
- [ ] 攻击时脚底稳定，不滑步、不飘；双手在枪杆上。
- [ ] 允许有限穿模；不得整枪穿头、反关节或从身体另一侧穿出。
- [ ] 英雄/民兵/士兵/精英各一张攻击帧渲染；英雄枪风叠加图在夜战里可读。

**常见退回原因：** Blender 朝 +Y 导致背对镜头、原点在脚底以上、每体素一个 Object、动画名写成 `Play`、多个材质、用圆柱/球体做枪风、用透明平面冒充枪风、单手持矛冒充双手、攻击带根位移/滑步、只交方案没交文件。

---

## 3F. `TASK-ART-014` 苗刀模型重做 + 敌方攻击范围提示 VFX

> **执行单：`docs/handoff/sol_art014_miaodao_and_enemy_telegraph.md`。** 本批只交 4 个 GLB：
> - `assets/glb/units/hero_with_miaodao.glb` / `_lod1.glb`：修正 2.9 m 骑枪感，苗刀总长收短到 1.35–1.55 m；
> - `assets/glb/vfx/vfx_enemy_telegraph_melee.glb` / `vfx_enemy_telegraph_ranged.glb`：地面扇形/直线攻击提示，`play` 动画，按攻击距离缩放。
> 路径、原点、动画名和验收标准以执行单为准；Sol 不改代码。

---

## 6. 优先级与时间

| 优先级 | 内容 | 截止 | 主开发动作 |
|---|---|---|---|
| P0 | `vfx_boss_break` / `vfx_last_stand` / `vfx_skyfire` + `vfx_five_thunder`（五雷正法闪电） + ART-008 LOD1/README | 2026-11-27 | 接入破防/背水/天火/五雷正法 |
| P0 | `boss_warlord_feng`（柳龙光）翻新 + `boss_liu_xiang` / `boss_he_zhaolong` + 各自特征技能 VFX（`vfx_boss_poison` / `vfx_boss_cannon` / `vfx_boss_slam`） | 2026-11-28 | 替换复用 Boss 模型并接入特征技能 |
| P0 | 英雄武器「苗刀」`hero_with_miaodao` + `vfx_miaodao_slash`，原 `hero.glb` 改为左手持盾「盾刀」 | 2026-11-28 | 接入苗刀与盾刀主将 |
| P1 | `vfx_rolling_logs` / `vfx_fire_barrel` / `vfx_soul_tide` / `vfx_bounce_hit` | 2026-11-29 | 接入城防机关与怒潮/弹射 |
| P1 | 主将 `dash` 闪避动作 + 盾刀/苗刀三段连击 `attack_1/2/3` + `vfx_dash_afterimage` / `vfx_hit_spark` | 2026-11-30 | 接入闪避滑步、三段连招与打击碎屑 |
| **P0** | **ART-012 界面贴图**：`panel_heavy`、`card_{common,rare,epic}`、`button_red*`；**卡牌类别图标 18 + 兵种图标 4**（生图） | **2026-11-28** | 放入即生效，重拍截图 |
| P1 | ART-012 其余：`panel_plain`、`button_dark*`、技能 / 主将头像 / 建筑图标 | 2026-11-30 | 放入即生效 |
| **P0** | **ART-013**：战场地面 v2 + 散件 + 海滩 + 倭船；第一关营寨；换树 | **2026-11-29** | 替换战场地面、第一关换营寨 |
| P1 | ART-013：章节插画、塔图标、Boss 头像、结算插画、第二三关开场图 | 2026-11-30 | 接入页面 |
| P2 | ART-013：游戏图标、封面、永昌志配图 | 2026-12-02 | 提交材料 |
| **P0** | **ART-014**：`hero_with_miaodao` 重做 + `vfx_enemy_telegraph_melee` | **2026-11-28** | 删除苗刀临时压短补丁，接入近战提示 |
| P1 | ART-014：`vfx_enemy_telegraph_ranged` | 2026-11-29 | 接入远程敌人开火提示 |
| 冻结 | 只修阻断性 bug | 2026-12-04 | 打包、提交 |

- 开始前回一条“接单确认”：列出 asset_id、预计时间。
- 尺寸/命名/路径/动画变更：先在 README 提出，主开发改 `docs/contracts/asset_contract.md` 后才算数，不得直接改代码。

---

## 7. 不要做的事

- 不改 `scripts/**`、`content/**`、`scenes/**`、UI、数值、AI 行为。
- 不做已完成批次（ART-002/003/004/005/006/007）的重做；ART-008 的模型/枪风已交付，只补 LOD1/README，不要重做整套。
- 特效不用粒子贴图、光晕、拖尾、屏幕后处理；枪风必须是体素几何。
- ART-012 的界面贴图与图标用生图出，**不做 Blender 场景渲染**；贴图里不要文字。
- ART-013：3D 部分只建模（可以出白底单模型检查图），2D 部分只用生图；第一关相关画面不出现石城墙和城门楼；树冠不得出现粉 / 红 / 紫 / 白。
- 不做音效、音乐、配音。
- 不使用第三方 IP、网络图片、商业游戏素材、无授权纹理；概念图不入包。
- 不只交计划或文字方案。

---

## 8. 开场指令（直接粘贴给 Sol）

```text
你是本项目的体素美术执行方（Sol / GPT）。本轮做 TASK-ART-009 / TASK-ART-010 / TASK-ART-011。

先读：
- docs/handoff/astra_voxel_assets.md 第 1、3、3A、3B、3C、4、5 章
- docs/contracts/asset_contract.md 的对应资产行

P0：
- 第一章 boss_warlord_feng.glb（柳龙光）同路径细节翻新 + LOD1，体现用毒风格，并制作特征技能特效 vfx_boss_poison.glb（毒瘴）。
- 第二章 boss_liu_xiang.glb + LOD1，并制作特征技能特效 vfx_boss_cannon.glb（怒海炮轰）。
- 第三章 boss_he_zhaolong.glb + LOD1，并制作特征技能特效 vfx_boss_slam.glb（撼山震地）。
- vfx_five_thunder.glb：主将新技能「五雷正法」体素闪电链电弧段（起点原点、沿 +Z 水平长 4.0m，1.0×1.0×4.0m，play 0.32s，代码按目标间距缩放连成闪电链）。
- 英雄武器调整：原 hero.glb（腰刀）改为「盾刀」（左手加盾牌、右手单手刀）；新增大范围双手武器「苗刀」hero_with_miaodao.glb（+LOD1）及大范围刀风 vfx_miaodao_slash.glb（半径 3.8–4.2 m）。
- vfx_boss_break.glb / vfx_last_stand.glb / vfx_skyfire.glb。
- hero_with_spear / militia_spear / soldier_spear / unit_spear 的 _lod1.glb + README/manifest。

P1：
- vfx_rolling_logs、vfx_fire_barrel、vfx_soul_tide、vfx_bounce_hit。
- 操作手感专项：主将全武器补充 `dash` 闪避滑步动画（0.25s）；盾刀与苗刀补充三段连击 `attack_1/2/3`；制作 `vfx_dash_afterimage.glb`（闪避残影）与 `vfx_hit_spark.glb`（受击火星碎屑）。

追加说明：
- 首层弓箭塔已复用 `tower_bow` + 现有弓箭手，不再需要新塔模型。
- 新 Boss 模型本体按 3.4–3.8m 建，不要再预先乘 300%，游戏代码会统一放大。

用户要求：这是游戏，优先战斗可读性；用现有体素色板，允许有限穿模，不做透明平面/粒子贴图/纯白大闪。
不改代码、不改数值、只交资产文件；每个资产附概念图、blend、生成脚本、manifest、README。

追加 TASK-ART-012（读第 3D 章）：界面贴图与图标，全部用生图功能出图，不做 Blender 渲染。
- 九宫格贴图 assets/ui/skin/：panel_heavy(256², 边距28)、panel_plain(128², 14)、card_common/rare/epic(300×360, 26；中间旧宣纸，外框铁/铜/鎏金)、
  button_red / _hover / _pressed(192×56, 14；朱漆)、button_dark / _hover(192×48, 12)。四角放装饰、四边可重复、中间平而暗（卡牌中间是纸）。
- 图标 assets/ui/icons/（256² 透明底，体素小物件，与已交付的 food/materials/gold/troops 同风格）：
  cards/ 18 个（按卡牌类别）、units/ 4 个、skills/ 3 个、weapons/ 5 个（主将头像）、buildings/ 7 个。
- 暖色色板，无蓝紫、无文字；文件名与尺寸必须逐字一致，放进项目就会自动生效。
P0 先交：panel_heavy、三张卡面、三张红按钮、卡牌图标 18 个、兵种图标 4 个。

追加 TASK-ART-013（读第 3E 章，按 3E.11 的优先级）：
P0（3D 建模，不做场景渲染）：
- battlefield_ground_v2.glb（38×56 m，原点 (0,0,8)，夯土官道 + 车辙 + 秃草地 + 水洼，可走区无 >0.3 m 凸起）+ 6 个路边散件；
- landing_shore.glb（敌人来路的海滩）+ wokou_ship.glb（靠岸的倭船，方形帆，无家纹无字）；
- 第一关营寨：palisade / palisade_damaged（与 wall_earth 同尺寸同原点）、camp_gate / camp_gate_damaged（与 gate 同宽同原点）、straw_hut、camp_fire；
- 同路径覆盖 tree_a（樟）/ tree_b（马尾松），新增 tree_c（竹丛）：树冠只用田绿、暗绿，不要粉色。
P1（生图，严格参照模型）：章节插画 3 张、塔图标 7 个、Boss 头像 5 张、结算插画 3 张、第二三关开场图 4 张。
P2（生图）：游戏图标（体素城门，无字）、封面 4 张、永昌志配图 24 张。
史实边界：第一关（1558）永昌堡尚未建成，相关画面一律是木栅营寨；不画血；史实人物长相按游戏模型设计。
```
