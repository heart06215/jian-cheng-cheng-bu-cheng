# 体素建模与动画外包任务书 —— 交给 GPT-6.2 Astra

> **任务编号：** `TASK-ART-002`（承接 `TASK-ART-001`，原任务转为“基线资产”）
> **交付给：** GPT-6.2 Astra（体素建模 + 骨骼 + 动画 + Blender Python 参数化脚本）
> **对接人：** 项目总开发（DeepSeek 侧只做代码接入、参数调整与验收）
> **依据文档：** `requests/开发大纲.md` §11.1、§12.4、§13.2、§14；`docs/contracts/asset_contract.md`
> **当前工程状态：** 灰盒/基线体素已可完整游玩；A/B 包由主开发用 Blender 5.3 参数化脚本生成并接入。
> **2026-11-22 更新：** **主开发停止继续手工建模。** 从本版起，英雄、友军、敌人、Boss、城墙、城门、塔、道具、破损状态、LOD 与动画的后续制作和精修，全部交给 Astra。现有 A/B 包只作为“可运行基线”，不得视为最终品质。
> **首版目标：** P0 2026-11-25；P1 2026-11-28；P2 2026-12-02；代码集成冻结 2026-12-04。
> **不在本任务内：** 音效、音乐、配音。音效已换 Kenney/Freesound CC0；Astra 不交付、不修改音频。

> **2026-11-22 像素3D风格责任说明：** 这不是 Astra 单方面的问题。主开发提供的基线/任务书只写了“纯3D体素”，没有把“像素3D”的硬标准写清楚，早期样本本身也偏低模；Astra 按这个样本延展，责任在规格与验收，不在执行方。  
> 本轮 ART-002 的 50 件资产先**暂停接入**（已移出工程并备份到 `（本机临时目录，未纳入仓库）`），双方按下面的“像素3D硬定义”重做；不再用低模。

---

## 0. 一页速览

你要做的不是“再生成一批能跑的低模”，而是**接替主开发，把比赛画面从灰盒提升到可展示的明代海防体素风**。重点不是面数，而是：

1. **一眼认得出**：英雄、长枪、刀盾、弓手、火器、海寇、倭刀手、敌弓手、攻城槌、Boss，在英雄镜头和 60 m 战略镜头下都能靠轮廓和色块区分。
2. **不穿模**：武器不打穿手臂，盾不穿胸甲，披风/下摆不穿腿，攻击/受击/死亡关键帧不互相穿插。
3. **动作对得上**：`attack` 的命中帧在 40%–60%，与代码 0.12 s 前摇和刀光/弹道一致；`death` 结束贴地；不滑步。
4. **能扛 300 人**：合并网格、1 材质、1 骨架、1 动画器；提供 LOD1；不靠每体素一个节点。

三条底线：

- **纯 3D 体素**：只允许轴对齐长方体/方块组合；不是低多边形、斜面挤出、倒角或圆柱。像素画/贴图角色同样不接受。
- **路径、朝向、原点、动画名严格按本文**，否则不会自动替换。
- **只交付资产与生成脚本**，不改 `.gd`、`content/*.json`、UI、数值。

### 0.1 体素硬定义（验收用）

本项目说的“像素风 3D / 体素”不是“低多边形风格”，而是：

- 所有可见几何由**轴对齐长方体/方块**组成；每个面的法线只能是 ±X、±Y、±Z。
- 允许不同尺寸的方块拼接；不允许任意角度的三角面、斜屋面、斜面、倒角、圆柱、圆锥、球体、平滑曲面。
- 屋顶、拱门、斗拱、旗面褶皱等必须用**阶梯方块**近似，不能用一个斜面三角形草草代替。
- 人物手臂、腿、武器、盾牌也必须是方块/长方体；禁止锥形肢体、圆角肩甲。
- 平直着色（flat shading），颜色用色板/顶点色；禁止平滑着色、渐变贴图、PBR 金属反射。
- 正常 3D 渲染；禁止用降低分辨率、马赛克/街机滤镜冒充像素3D。
- 轮廓可以夸张，但不能靠“低模曲面”提升精致度；精致度来自方块布局、配色、体素细节。

如果生成脚本里出现 `tessellate_polygon`、任意角度旋转面、bevel、subdivision、cylinder 等，直接判为不合格。

你不负责：游戏逻辑、数值平衡、UI、音效、音乐、历史文案定稿。历史题材只能使用本任务书给出的虚构标识。

---

## 1. 为什么现在必须外包建模

主开发已经把玩法、战斗、UI、存档和发行链路做完，但继续手工建模的投入产出比太低，且当前基线存在明确问题：

| 现状 | 玩家/评审能看到的问题 | Astra 必须解决 |
|---|---|---|
| 英雄与兵种是方块人 | 脸、头盔、甲片、武器辨识度不足 | 重做头部/肩甲/胸甲/武器轮廓，保留体素粒度 |
| 武器与手臂 | 攻击时刀/枪/弓与手臂、躯干穿插 | 调整握把、挂点、手臂角度与攻击关键帧 |
| 友军/敌人 | 远看都是深色方块，阵营和兵种难分 | 用轮廓、头盔、武器、披风、阵营色块拉开差异 |
| Boss | 体型与杂兵差异不够，技能动作弱 | 3.2 m 重甲轮廓、两种技能前摇/爆发动作 |
| 城墙/城门 | 只有完整状态；破损靠代码隐藏墙段 | **每种墙材只做 1 个破损档**（木/土/石各一），加门扇、瓦砾、开门状态；不做轻损/重损多档 |
| 塔 | 三种塔轮廓接近，开火动作弱 | 三种塔的剪影、开火后坐/火光挂点 |
| 道具/民居 | 能看但缺少明代海防辨识度 | 精修宗祠、民居、旗、拒马、树石；控制面数 |

**结论：建模太难，后续不再由主开发硬做。Astra 接手全部建模、绑定、动画和 LOD。**

---

## 2. 范围

### 2.1 Astra 负责

- 角色/敌人/Boss/塔/城墙/城门/敌台/道具的 **模型、UV/色板、材质、骨骼、权重、动画、LOD**。
- 对现有 A/B 包的精修或替换；允许重做，但必须保留契约路径或提前申请新路径。
- Blender Python 参数化生成脚本、`.blend` 源文件、`.glb` 导出、`asset_manifest.csv` 行。
- 交付前的自检渲染：英雄镜头、战略镜头、关键动作 4 帧、**每种墙材 1 个破损状态**。
- 穿模自检：至少检查 idle / walk / attack / hit / death 的极端帧。

### 2.2 Astra 不负责

- 不改 `scripts/**`、`content/**`、`scenes/**`、UI、数值、AI 行为。
- 不做音效/音乐/配音；音效已由主开发换为 CC0 库。
- 不新增第三方 IP、网络图片、商业游戏素材、AI 无授权纹理。
- 不把历史人物/战役写成史实；Boss 名必须带“（虚构）”或在 manifest 标注。

---

## 3. 视觉目标

- 风格：**明代海防 + 低面数体素**；块面清楚、轮廓优先、少渐变。
- 镜头 A（英雄）：距角色 12–18 m，FOV 48°，斜俯视；观众能看清头盔、肩甲、武器。
- 镜头 B（战略）：高约 60 m；观众靠轮廓和阵营色块区分兵种。
- 同屏：100–300 个真实单位 + 远景视觉人群；模型必须可实例化、可合并、可降级。
- 世界单位：1 m = 1 Blender Unit；角色 1.75–1.9 m；城墙 6 m；塔 5–6 m；Boss 3.2 m。
- 体素粒度：角色 0.10–0.14 m；建筑 0.25 m；地形 1 m。同类必须一致。
- 阵营：
  - 玩家方：暖金、米白、青灰，少量朱砂。
  - 敌方：暗红、铁灰、褐黑；Boss 允许一处高饱和红作为识别点。

### 3.1 色板（16 色，冻结）

```text
石灰 #B9B3A4   深石 #7A7468   青灰瓦 #4F5A5E   木褐 #6B4B32
深木 #3F2C1E   土黄 #A98A5B   田绿 #5C6B3C   暗绿 #37452A
旗红 #A23A2F   锈铁 #6E6A63   皮甲 #8A6A46   布米 #C9BE9E
水青 #3E5F6B   金 #C9A24A    墨黑 #24211D   肤 #D8B48C
```

允许在首批交付时整体微调一次并冻结；之后不得逐资产漂移。

---

## 4. 优先级任务板

> 路径是代码已约定的加载路径，必须逐字一致（大小写敏感）。文件存在即自动替换，不存在则回退基线，不报错。
> 新路径（如破损墙段）先在 `README_delivery.md` 中提出，由主开发接入后再算交付。

### P0（2026-11-25）—— 比赛画面成立的最低要求

| ID | 资产 | 路径 | 必须达到 |
|---|---|---|---|
| `hero` | 主将 | `assets/glb/units/hero.glb` | 头部有脸/盔/巾，肩甲/胸甲/腰带清楚；4 把武器握持不穿手；idle/walk/attack/hit/death/dodge |
| `hero_sword` | 腰刀 | `assets/glb/weapons/hero_sword.glb` | 握把中心为原点，刀尖朝 Godot +Z；刀身不穿腿 |
| `hero_spear` | 长枪 | `assets/glb/weapons/hero_spear.glb` | 2.6 m；枪头/红缨可读；突刺时枪杆不穿胸 |
| `hero_bow` | 弓 | `assets/glb/weapons/hero_bow.glb` | 弓臂/弦清楚；拉弓动作不穿脸 |
| `hero_firelance` | 火铳 | `assets/glb/weapons/hero_firelance.glb` | 铳管/木托/火绳可读；开火后坐动作 |
| `unit_spear` | 长枪兵 | `assets/glb/units/unit_spear.glb` | 长枪剪影一眼可辨；与刀盾兵明显不同 |
| `unit_sword` | 刀盾兵 | `assets/glb/units/unit_sword.glb` | 盾牌在左臂，刀在右手；盾不穿胸 |
| `unit_archer` | 弓手 | `assets/glb/units/unit_archer.glb` | 弓/箭袋可读；射击动作不穿脸 |
| `unit_gunner` | 火器手 | `assets/glb/units/unit_gunner.glb` | 火铳/火药袋可读；与弓手剪影区分 |
| `enemy_grunt` | 海寇 | `assets/glb/enemies/enemy_grunt.glb` | 破布/斗笠/短刀；暗红阵营色 |
| `enemy_raider` | 精锐倭刀手 | `assets/glb/enemies/enemy_raider.glb` | 长刀/轻甲；比杂兵更高更瘦的剪影 |
| `enemy_bowman` | 敌弓手 | `assets/glb/enemies/enemy_bowman.glb` | 弓/箭袋；与友军弓手靠阵营色区分 |
| `enemy_ram` | 攻城槌 | `assets/glb/enemies/enemy_ram.glb` | 木架/铁头/推轮；撞击动作有重量 |
| `boss_warlord_feng` | 海寇首领·冯三（虚构） | `assets/glb/bosses/boss_warlord_feng.glb` | 3.2 m；重甲/披风/大武器；skill_a 冲锋、skill_b 范围攻击 |
| `tower_bow` | 弓弩塔 | `assets/glb/towers/tower_bow.glb` | 弩臂/绞盘可读；idle/fire 后坐 |
| `tower_cannon` | 火炮塔 | `assets/glb/towers/tower_cannon.glb` | 炮管/炮架可读；开火有烟/后坐预留挂点 |
| `tower_firelance` | 火铳塔 | `assets/glb/towers/tower_firelance.glb` | 三眼铳/木架；与火炮塔剪影区分 |
| `wall_kit` | 城墙段 | `assets/glb/fort/wall_kit.glb` | 8×6×2.2 m 一段；城垛/女墙/砖缝；可拼接无缝隙 |
| `gate` | 城门 | `assets/glb/fort/gate.glb` | 门楼/门洞/门扇；门扇可独立隐藏（代码开门） |
| `bastion` | 敌台/塔基 | `assets/glb/fort/bastion.glb` | 4×1×4 m；与墙段咬合 |

### P1（2026-11-28）—— 让场景像永昌堡

> **破损状态口径（2026-11-22 用户确认）：** 一个材质只要 **1 个破损档**；不要做轻损/重损/多段逐步替换。木/土/石各 1 个 `wall_*_damaged.glb` 即可。

| ID | 资产 | 路径 | 说明 |
|---|---|---|---|
| `city_house_a/b/c` | 民居 3 种 | `assets/glb/fort/house_a.glb` 等 | 5×3.5×5 m；青瓦白墙/木门/窗 |
| `city_hall` | 宗祠/大堂（虚构化） | `assets/glb/fort/city_hall.glb` | 10×6×8 m；屋脊/门廊/匾额 |
| `tree_a/b` | 树 2 种 | `assets/glb/props/tree_a.glb` | 4–5 m；低面数 |
| `rock_a` | 岩石 | `assets/glb/props/rock_a.glb` | 1–2 m |
| `barricade` | 拒马 | `assets/glb/props/barricade.glb` | 2.5 m；木刺/绳索 |
| `banner` | 战旗 | `assets/glb/props/banner.glb` | 3 m；旗面可换色，Alpha Clip |
| `cart` | 粮车 | `assets/glb/props/cart.glb` | 2.5 m |
| `well` | 水井 | `assets/glb/props/well.glb` | 1.5 m |
| `field_patch` | 农田块 | `assets/glb/props/field_patch.glb` | 4×4 m，仅装饰 |
| `wall_wood_damaged` | 木质破损墙 | `assets/glb/fort/wall_wood_damaged.glb` | **每种材质只做 1 档**：阶梯坍口/断木/墙脚碎石；碰撞仍由代码整墙处理 |
| `wall_earth_damaged` | 土质破损墙 | `assets/glb/fort/wall_earth_damaged.glb` | 夯土坍口/木桩断裂；只做 1 档 |
| `wall_stone_damaged` | 石质破损墙 | `assets/glb/fort/wall_stone_damaged.glb` | 石砌坍口/碎石；只做 1 档 |
| `gate_damaged` | 破损城门（1 档） | `assets/glb/fort/gate_damaged.glb` | 门扇破裂/门楼缺角；不需要轻损/重损多档 |
| `rubble_a/b` | 瓦砾堆 | `assets/glb/props/rubble_a.glb` 等 | 0.8–1.6 m；配合墙段缺口 |

### P2（2026-12-02）—— 锦上添花，但不能拖垮 P0

- `*_lod1.glb`：所有角色/敌人/Boss/塔/墙段的远景 LOD（角色 ≤ 200 三角面）。
- 兵种变体：同一骨架的“人海/精兵”配色与甲片差异，不新增骨架。
- 追加 2 名虚构主将：不同体型/武器，每人 2 个技能动作。
- 胜利/失败结算背景板（可静态图/低模场景，按 UI 需求）。
- 远景人海极简 LOD：≤ 60 三角面/单位。

**时间不够时：先保 P0 的英雄、4 友军、4 敌人、Boss、3 塔、城墙/城门。P1/P2 可砍。**

---

## 5. 硬性技术规格

| 项目 | 规定 |
|---|---|
| 软件 | Blender 4.2 LTS 或更新；脚本可在该版本无头运行 |
| 单位 | 1 Blender Unit = 1 m；导出前 Apply All Transforms（Scale 1,1,1） |
| 原点 | 角色脚底中心（0,0,0）；建筑/塔底面中心；武器握把中心 |
| 朝向 | **Godot 正面 +Z；Blender 建模时正面朝 −Y**（glTF +Y Up 导出后映射） |
| 网格 | 合并为单一 Mesh；禁止每体素一个 Object；禁止 Ngons；三角面外法线 |
| 材质 | 每个资产 1 个材质；共用 `voxel_palette_256.png`；最近邻、无 mipmap |
| 颜色 | 只用冻结色板；禁止渐变贴图、PBR 金属度、法线贴图 |
| 光照 | 不导出灯光/相机/世界环境；引擎实时打光 |
| 动画 | 30 FPS；动画名固定；不烘焙根位移 |
| 碰撞 | 不导出碰撞体；代码生成胶囊/盒体 |
| 文件 | 角色 ≤ 1.5 MB；普通单位 ≤ 1 MB；Boss ≤ 2 MB；建筑 ≤ 1 MB；整包 ≤ 80 MB |
| 三角面 | 英雄 ≤ 1200；普通 ≤ 800；Boss ≤ 2500；塔 ≤ 1600；墙段 ≤ 900；道具 ≤ 500 |
| 节点 | 角色：1 Mesh + 1 Skeleton3D + 1 AnimationPlayer + 1 材质 |
| 阴影 | 角色投射阴影；LOD1 关闭阴影并在 manifest 注明 |

### 5.1 骨骼与挂点

- 10–14 根骨骼：`root → hips → spine → head`、`shoulder_l/r → arm_l/r`、`leg_l/r`、`weapon_r`（可选 `cape`、`flag_tip`）。
- 每个体素簇刚性绑定到 1 根骨骼，避免拉伸。
- `root` 始终在原点；动画不带根位移。
- 武器挂点：`weapon_r`；武器原点在握把中心，刀尖/枪尖朝 Godot +Z。
- 盾/副手：`shield_l`（如有）；旗：`flag_tip`。

### 5.2 动画名（严格一致）

`idle`、`walk`、`attack`、`hit`、`death`；英雄额外 `dodge`；Boss 额外 `skill_a`、`skill_b`；塔 `idle`、`fire`。

- `idle`：1.5–2 s 循环，呼吸/轻微晃动。
- `walk`：0.7–0.9 s 循环，原地踏步，脚不滑。
- `attack`：0.35–0.6 s，命中帧 40%–60%。
- `hit`：≤ 0.3 s，可叠加。
- `death`：0.8–1.2 s，结束贴地。
- `dodge`：0.2–0.3 s，仅英雄。
- `fire`：0.2–0.4 s，仅塔。
- `skill_a/b`：0.6–1.5 s，Boss。

### 5.3 穿模与姿态验收（新增，必须做）

1. 在 Blender 中渲染 4 张检查图：idle、walk 最大步幅、attack 命中帧、death 结束帧。
2. 武器/盾/披风/下摆与身体不得有明显穿插；允许 ≤ 1 个体素边长的接触。
3. 盾牌在左臂、刀在右手；换武器后握把位置一致。
4. 攻击命中帧的武器尖端/弹道起点与代码挂点一致，不出现“刀还在背后就掉血”。
5. `hit` 不得让武器脱手；`death` 不得让武器悬空。
6. 交付时附 `clipping_checks/` 四张图，文件名 `hero_attack.png` 等。

### 5.4 体素几何自检（必须交付脚本）

在 `art_source/blender_scripts/` 中提供 `validate_voxel_style.py`，对每个 `.blend` 或导出前 Mesh 做：

1. 三角化后逐面读取法线；
2. 断言每个面法线的绝对值最大分量 ≥ 0.999（即只沿 ±X/±Y/±Z）；
3. 断言没有非轴对齐的斜面、倒角、任意三角形；
4. 断言材质为平直着色，无平滑组；
5. 任何一项失败，脚本以非 0 退出，并把失败面数量写进 `README_delivery.md`。

同时附 3 张正交视图渲染：正面、侧面、俯视；验收人应能看出屋顶/拱门/肢体是阶梯方块而不是斜面。

**上一批偏离的根因是主开发规格/样本没有写清“像素3D”，不是执行方单方的问题；新门禁用于双方。**

---

## 6. 当前基线资产与接入方式

- A/B 包已由主开发生成，路径与契约一致，游戏会自动加载；不存在则回退灰盒。
- **Astra 可以直接替换同路径文件**；如果要改路径，先在 `README_delivery.md` 提出，不要擅自改代码/JSON。
- 代码按以下方式消费资产：
  - `content/**/*.json` 的 `model_path` 指向 `.glb`；
  - `VoxelModel` 加载后递归查找 `AnimationPlayer`；
  - 按状态播放 `idle/walk/attack/hit/death`，Boss 查 `skill_a/skill_b`，塔查 `fire`；
  - 模型挂在 `Visual` 节点下，位移/朝向由代码控制；
  - 武器/盾由代码挂到 `weapon_r`/`shield_l`（如模型内没有挂点，代码回退到手部近似位置）。
- 现有基线的问题不是“路径错”，而是“质量不够”；不要为了修路径去改代码。

---

## 7. 交付物

每批交付一个固定结构：

```text
deliver_ART002_P0_20261125/
  assets/glb/units/...
  assets/glb/weapons/...
  assets/glb/enemies/...
  assets/glb/bosses/...
  assets/glb/fort/...
  assets/glb/towers/...
  assets/glb/props/...
  art_source/blender_scripts/*.py
  art_source/blend_files/*.blend
  art_source/asset_manifest.csv
  clipping_checks/*.png
  renders/hero_camera.png
  renders/strategy_camera.png
  README_delivery.md
```

`README_delivery.md` 必须写：

- 本批包含/未包含的 `asset_id`；
- 每个资产是“替换/精修/新增”；
- 新路径申请（如有）；
- 复现命令（`blender --background --python ...`）；
- 穿模检查结果与已知风险；
- 三角面/材质/动画清单。

`asset_manifest.csv` 列顺序固定：

```csv
asset_id,category,source_script,blend,glb,bounds_x,bounds_y,bounds_z,tris,materials,animations,author_ai,human_edits,license,prompt_ref,status,notes
```

`status`：`wip` / `delivered` / `accepted` / `rejected`。不要自行修改已验收行。

---

## 8. 验收清单（逐项打勾）

- [ ] 路径/文件名与本文一致，大小写一致。
- [ ] 1 材质、1 网格（角色另含 1 骨架），无相机/灯光/空物体。
- [ ] 原点在脚底/底面中心；Scale = 1；正面朝 Godot +Z。
- [ ] 尺寸误差 ≤ 5%。
- [ ] 三角面不超预算。
- [ ] 动画名齐全；`attack` 命中帧 40%–60%；`death` 贴地。
- [ ] 色板内取色；无贴图噪点/渐变。
- [ ] 体素门禁通过：所有面法线只沿 ±X/±Y/±Z；无斜面/倒角/圆柱/任意多边形。
- [ ] 正交三视图能看出屋顶/拱门/肢体是阶梯方块。
- [ ] 武器/盾/披风在关键帧不穿模；附 4 张检查图。
- [ ] Godot 4.7 导入无报错、无材质/动画丢失。
- [ ] 英雄镜头与战略镜头各 1 张渲染，能一眼区分兵种。
- [ ] 300 真实单位场景无显著掉帧（与主开发基准对比）。
- [ ] `python scripts_tooling/validate_assets.py` 无错误（只允许明确的缺件警告）。
- [ ] manifest 行完整，`glb` 路径可直接打开。

常见拒收原因：Blender 里朝 +Y / 导出后背对镜头、原点在腰、每体素一个 Object、动画名 `Walk`、材质 5 个、把像素画当模型、武器握在刀身、盾穿胸、死亡后武器悬空。

---

## 9. 时间表与沟通

| 批次 | 内容 | 截止 | 主开发动作 |
|---|---|---|---|
| P0 | 英雄+4 武器、4 友军、4 敌人、Boss、3 塔、墙/门/敌台 | 2026-11-25 | 接入、跑一场、截图验收 |
| P1 | 民居/宗祠/树石/旗/车/井/田、**三材质各 1 个破损墙 + 1 个破损门**、瓦砾 | 2026-11-28 | 场景替换、性能压测 |
| P2 | LOD、兵种变体、2 名额外主将、结算背景 | 2026-12-02 | 最终画质/性能定档 |
| 冻结 | 只修阻断性 bug | 2026-12-04 | 打包、视频、提交 |

- 每批开始前回一条“接单确认”，列出 `asset_id`、替换/新增、预计时间。
- 任何尺寸/命名/路径/动画变更，先改 `docs/contracts/asset_contract.md` 并通知，不得直接改代码。
- 交付后主开发会回写 `status=accepted/rejected` 和问题清单；按清单返工。

---

## 10. 可直接粘贴给 Astra 的开场指令

```text
你是本项目的体素美术执行方（代号 Astra），任务号 TASK-ART-002。
主开发已停止继续手工建模；从本批起，英雄、友军、敌人、Boss、塔、城墙/城门、
道具、破损状态、LOD 与动画全部由你接手。

请先完整阅读：
1) docs/handoff/astra_voxel_assets.md
2) docs/contracts/asset_contract.md
3) art_source/asset_manifest.csv

本批 P0 范围：
hero（含 4 把武器）、unit_spear、unit_sword、unit_archer、unit_gunner、
enemy_grunt、enemy_raider、enemy_bowman、enemy_ram、boss_warlord_feng、
wall_kit、gate、bastion、tower_bow、tower_cannon、tower_firelance。

首要目标不是加面数，而是：
- 一眼区分兵种与阵营；
- 武器/盾/披风在 idle/walk/attack/hit/death 不穿模；
- 攻击命中帧与代码 0.12s 前摇对得上；
- 300 单位可运行。

硬约束：
- 纯 3D 体素，不是低多边形：只允许轴对齐方块/长方体，禁止斜面、倒角、圆柱、锥形肢体、任意角度三角面；
- 上一批 ART-002 已因低多边形被退回；必须以当前游戏内的 TASK-ART-001 体素基线为风格参照；
- 1 材质、合并网格、脚底原点、Godot 正面 +Z / Blender 正面 −Y；
- 动画名严格 idle/walk/attack/hit/death（英雄加 dodge，Boss 加 skill_a/skill_b，塔 idle/fire）；
- 路径严格按任务书 §4，大小写一致；
- 不改 .gd、content/*.json、UI、数值；
- 不交付音效/音乐/配音；音效已由主开发换为 CC0 库。

交付：
- assets/glb/**（.glb）
- art_source/blender_scripts/*.py（可无头复现）
- art_source/blend_files/*.blend
- art_source/asset_manifest.csv
- clipping_checks/（idle/walk/attack/death 各 1 张）
- renders/hero_camera.png、renders/strategy_camera.png
- README_delivery.md

验收：按任务书 §8 逐项自查；P0 截止 2026-11-25。
```

---

## 11. 附：主开发侧的接入边界

- 模型加载：`VoxelModel.setup()`，找不到文件静默回退灰盒。
- 动画状态：`idle/walk/attack/hit/death`；Boss `skill_a/skill_b`；塔 `fire`。
- 武器挂点：`weapon_r`；盾/副手：`shield_l`；旗：`flag_tip`。
- 模型朝向：Godot +Z；代码用 `rotation.y = atan2(dir.x, dir.z)`。
- 碰撞由代码生成；不要导出碰撞体。
- 你不需要改任何代码；只要路径、原点、朝向、动画名正确，模型就会被自动用上。
- 音效与音乐不在本任务内；音效已换 Kenney/Freesound CC0。


---

## 16. 三轮评分后交回 Astra 的仅限事项（2026-11-22）

> 主开发已把可脚本化/可编码的部分做完；以下只保留三轮评分后仍低于 7 的**建模/动画**项。历史事件、关卡、视频、AtomGit、报名/互评不交给 Astra。

### 必做精修（按优先级）

1. **英雄与单位脸部/甲片/握持细节**
   - 现有方块人可读，但脸/盔/甲片仍粗；请在不破坏轴对齐体素的前提下增加体素细节。
   - 武器挂点 `weapon_r` 已存在；重点修握把角度、手部与武器接触。
2. **建筑变体与窗棂/屋脊密度**
   - 家园/宗祠已有奶油墙 + 深蓝阶梯瓦顶；请补窗棂、门簪、屋脊/瓦垄、灯笼等体素层次。
3. **瀑布动态与水面细节**
   - 现有 `waterfall.glb` 是静态阶梯水柱；请提供可循环的水花/泡沫动画或分层水面（仍轴对齐方块）。
4. **三材质破损墙细节**
   - 木/土/石各 **1 个破损档**，不要做轻损/重损多档。
   - 精修缺口边缘、碎砖、断木、墙脚堆积；路径保持 `wall_{wood,earth,stone}_damaged.glb`。
5. **民兵/士兵动作手感**
   - 动作已分化；可再手工 polish 攻击收势、受击回弹和行走步幅，但不得改代码/数值。

### 不要接的事项

- 历史事件/关卡设计（需要用户确认史实边界）。
- UI 纸面化、1280 排版。
- 视频、AtomGit、封面、报名、互评。
- 音效/音乐。


### 2026-11-23 用户补充：甲胄层级必须做出来

> 用户原话：“它做的乡勇级等两个单位过于精致且没有做出外观区分，和精英单位也没有做出显著区分，我们要知道古代背景甲胄是稀罕物。”

**这是当前单位美术的第一优先级，高于继续加花纹。**

- 古代甲胄是稀罕物：民兵/乡勇绝大多数**没有金属甲胄**，不要给每个低档单位加金边、肩甲、精雕头盔。
- **民兵**：布衣/短褐、草鞋/布鞋、布巾或斗笠；武器简陋（木杆枪、旧刀、猎弓）；体型略小；轮廓一眼能看出“没甲”。
- **士兵**：少量皮甲/札甲、简单铁盔、护腕；可拿盾；仍不应满身金边；比民兵多一层甲片和整齐装备。
- **精英**：完整甲胄、护肩、头盔、披风/金边、精致武器；允许明显高饱和识别色。
- 三档必须靠 **轮廓、甲片数量、头盔、武器复杂度、配色** 区分；禁止只换颜色或只缩比例。
- 低档模型必须**减少细节**，不是把精英模型调暗。民兵/士兵的三角面预算也应低于精英。
- 现有 `militia_*`、`soldier_*` 程序化模型不合格：过于精致且与精英近似；按本节重做。
- 交付前附三档并排正交渲染：民兵 / 士兵 / 精英，必须能一眼区分。



### 2026-11-23 城墙材质层级（用户确认）

城墙视觉按三级排列，不再按“木→土→石”的旧顺序：

| 等级 | 材质 | 文件 |
|---|---|---|
| 一级 | 土墙 | `wall_earth.glb` |
| 二级 | 木墙 | `wall_wood.glb` |
| 三级 | 石墙 | `wall_stone.glb` |

- 当前 Astra 的木墙过于精致，因此归为**二级**，不当作一级。
- 土墙是**一级**；石墙是**最高三级**。
- 三种仍各只做 **1 个破损档**（土/木/石各一），不做轻损/重损多档。
- UI 选择顺序为：一级土墙 → 二级木墙 → 三级石墙。

### 2026-11-23 用户补充：建筑要能区分

> 用户原话：“我方城池内部建筑朝向过于一致，建筑外观一致性也过高，无法区分建筑。”

- 民居不能只是同一套屋顶换色；至少 4–6 种可一眼区分的轮廓/屋顶/门面/店铺类型。
- 允许的差异：单层/两层、阶梯山墙、临街铺面、门院、不同屋脊/窗棂/灯笼/招牌。
- 朝向也要有变化：沿街门面朝街，不要全部朝同一方向；仍保持轴对齐体素。
- 不要用贴图/低模斜面制造差异；差异靠体素结构。

---

## 17. 城池建筑全表（2026-11-23 用户确认）

> **用户原话：** “城池的下面要靠河。”
>
> 解释：以玩家进入 3D 城池时的镜头为准，**屏幕下方/南侧、靠镜头的一边必须是河**，不能是草地或空地。河要有水面、石岸、桥/水门/渡口，并在 3D 备战与战略镜头里可见。
>
> 用户还要求：“把所有建筑在 Astra 文档放进去”。以下是完整建筑清单；之前 P1 表确实漏了铁匠铺、粮仓、望楼、兵营、市集、伐木场、渔港、瀑布/水系等，现已补全。

### 17.1 当前实际放置/已有资产

| 分类 | 建筑/资产 | 路径 | 当前状态 |
|---|---|---|---|
| 民居 | 民居 A/B/C，城内 8 栋 | `assets/glb/fort/house_a/b/c.glb` | 已有；需更多变体、朝向/外观区分 |
| 宗祠 | 宗祠/大堂 | `assets/glb/fort/city_hall.glb` | 已有 |
| 生产 | 农田/渔港（合并） | `assets/glb/props/field_patch.glb` ×2 | 农田块已有；**无独立渔港/码头模型** |
| 生产 | 伐木场 | 路径未定 | **无独立模型，当前用民居占位** |
| 生产 | 市集 | 路径未定 | **无独立模型，当前用民居占位** |
| 军事 | 兵营 | 路径未定 | **无独立模型，当前用民居占位** |
| 军事 | 铁匠铺/军械 | `assets/glb/fort/smithy.glb` | 已有；可兼作军械/主武器选择 |
| 仓储 | 粮仓 | `assets/glb/fort/granary.glb` | 已有 |
| 防御 | 望楼 | `assets/glb/fort/watchtower.glb` | 已有 |
| 防御 | 城墙（土/木/石） | `assets/glb/fort/wall_earth/wood/stone.glb` | 已有；土1、木2、石3 |
| 防御 | 破损墙（土/木/石各1） | `assets/glb/fort/wall_*_damaged.glb` | 已有；只做 1 档 |
| 防御 | 城门/门楼 | `assets/glb/fort/gate.glb` | 已有 |
| 防御 | 破损城门（1档） | `assets/glb/fort/gate_damaged.glb` | 资产包已有；场景未全部接入 |
| 防御 | 敌台/塔基 | `assets/glb/fort/bastion.glb` | 已有 |
| 防御 | 塔（3 型 × 3 材质） | `assets/glb/towers/tower_{bow,cannon,firelance}_{earth,wood,stone}.glb` | 已有 |
| 生活 | 水井/粮车/拒马/战旗 | `assets/glb/props/well/cart/barricade/banner.glb` | 已有 |
| 植被 | 树 A/B、岩石 | `assets/glb/props/tree_a/b.glb`、`rock_a.glb` | 已有 |
| 水系 | 瀑布 | `assets/glb/fort/waterfall.glb` | 已有静态体素瀑布 |
| 水系 | 城内河渠 | 代码盒体 | 已有；无独立河岸/桥模型 |
| 水系 | **城池下方河流/桥/水门/渡口** | 代码盒体 | **本轮临时用代码盒体补了河/桥/岸；需要 Astra 做正式模型** |
| 瓦砾 | 墙脚碎石/断木 | `assets/glb/props/rubble_a/b.glb` | 资产包里有，场景目前主要用代码盒体 |

### 17.2 Astra 需要补/重做

| 优先级 | 资产 | 要求 |
|---|---|---|
| P0 | `riverbank`、`bridge`、`water_gate` | 城池屏幕下方靠河；石岸、桥栏、水门要与城墙/城门咬合；轴对齐体素 |
| P0 | `barracks.glb` | 独立兵营轮廓，能和民居区分；门口有旗/兵器架 |
| P0 | `market_stall.glb` | 市集/摊位/布棚/货箱，能和民居区分 |
| P1 | `logging_camp.glb` | 伐木场：木堆、锯架、棚屋，能和民居区分 |
| P1 | `fishing_dock.glb` | 渔港/码头：木栈桥、渔网、船（可选）；即使农田渔港合并，也要有对应视觉 |
| P1 | `river_straight.glb` / `river_bend.glb` | 可拼接河段/河湾；与护城河/水门连接 |
| P1 | 建筑变体 4–6 种 | 民居/商铺/酒肆/门院/两层等，朝向沿街 |
| P1 | `rubble` 场景版本 | 与三材质破损墙配合的碎石/断木堆 |
| P2 | LOD/远景 | 河流/建筑远景 LOD，关闭阴影 |

**注意：** 河流不是贴图/平面，要用体素河岸/桥/水门结构；河面可以是低面数静态水面，但不能让城池漂浮在草地上。

### 交付验收

- 仍按 §8 检查：面法线只沿 ±X/±Y/±Z、1 材质、1 网格、脚底原点、Godot +Z。
- 破损墙只交 1 档；不要用低模斜面或屏幕像素化后处理。
