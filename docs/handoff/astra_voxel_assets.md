# 体素美术外包任务书 —— 交给 GPT-6.2 Astra

> **任务编号：** `TASK-ART-001`（总包，内含 A/B/C 三个分包）
> **交付给：** GPT-6.2 Astra（体素建模 + Blender Python 参数化脚本）
> **对接人：** 项目总开发（DeepSeek 侧代码集成）
> **依据文档：** `requests/开发大纲.md` §11.1、§12.4、§13.2、§14 P2
> **当前工程状态：** 灰盒垂直切片已可完整游玩。角色、敌人、Boss、塔、英雄的模型路径已接入（放入 `.glb` 即自动替换）；城墙/门/敌台/道具的路径为交付规范，P2 再接入场景替换。
> **首版目标日期：** B 包 2026-11-30 前；C 包 2026-12-02 前（北京时间）。
> **2026-11-21 更新：** A 包（角色/敌人/Boss/塔/城墙套件/武器）已由主开发用 Blender 5.3 参数化脚本生成并接入，见 `art_source/asset_manifest.csv`。A 包与 B 包场景道具（民居、宗祠、树石、拒马、旗、粮车、水井、农田）也已由主开发生成；Astra 的优先级改为：**A/B 包精修（辨识度、动画质量）→ C 包（额外主将、破损状态、远景 LOD）→ 按本文验收**。

---

## 0. 一页速览

你要做的不是“像素画”，而是**纯 3D 体素（voxel）方块风**模型：角色、城墙、塔、敌人与 Boss，全部用 Blender Python **参数化脚本**生成，交付 `.py` 源脚本 + `.blend` 可编辑源文件 + `.glb` 导出文件，并登记到 `asset_manifest.csv`。

三条不可违反的底线：

1. **风格统一**：全部资产共用一套 16–24 色明代海防色板；同一角色比例一致，方块粒度一致。
2. **性能可控**：体素外观 ≠ 每个方块一个节点。角色与建筑必须合并网格，导出后每个单位最多 1 个材质、1 个网格、1 个骨架。
3. **可脚本复现**：任何模型都能由 `art_source/blender_scripts/*.py` 重新生成；手动微调必须写进脚本参数或 `human_edits` 字段。

你不负责：游戏逻辑、数值平衡、历史文案定稿、UI 布局、音效。历史题材相关的命名与文案只能使用本任务书给出的**虚构标识**，不得自行写成史实。

---

## 1. 游戏与镜头上下文（决定资产尺度）

- 视角 A（英雄模式）：接近角色的斜俯视跟随，镜头距角色约 12–18 m，FOV 48°。
- 视角 B（战略模式）：高空俯视，镜头高约 60 m。
- 同屏目标：**100–300 个真实战斗单位** + 远景更多视觉单位；因此模型必须可实例化、可合并、可降级。
- 世界单位：**1 米 = 1 个 Blender 单位**。角色身高约 1.75–1.9 m；城墙高 6 m；塔高 5–6 m。
- 战场朝向：敌人从 +Z 方向进攻，城墙位于 Z = −20；角色**正面统一朝 Godot 的 −Z**。

---

## 2. 硬性技术规格

| 项目 | 规定 |
|---|---|
| 软件 | Blender 4.2 LTS 或更新（脚本需在该版本可无报错运行） |
| 单位 | 1 Blender Unit = 1 m；导出前 Apply All Transforms（Scale = 1,1,1） |
| 原点 | **脚底中心**（0,0,0）；城墙/塔/建筑为**底面中心** |
| 朝向 | Godot 中正面朝 **+Z**；在 Blender 中请让模型正面朝 **−Y**（glTF 导出 +Y Up 后映射为 Godot +Z） |
| 网格 | 合并为单一 Mesh；禁止每块体素一个 Object；禁止 Ngons；三角面朝外、法线正确 |
| 材质 | 每个资产 **1 个材质**；共用调色板贴图 `voxel_palette_256.png`（256×256，最近邻采样，无 mipmap 模糊） |
| 颜色 | 只用色板内颜色，不引入渐变贴图、PBR 金属度贴图、法线贴图 |
| 光照 | 不导出灯光、相机、世界环境；明暗由引擎实时灯光产生 |
| 动画 | 30 FPS；动画名固定（见 §6）；不烘焙根位移（原地动画） |
| 碰撞 | 不导出碰撞体；由代码按固定胶囊尺寸生成（见 §6.3） |
| 文件大小 | 单角色 ≤ 1.5 MB；单体建筑 ≤ 1 MB；整包 ≤ 80 MB |
| 三角面 | 见 §4 表格；超过预算 10% 即打回 |

---

## 3. 资产清单、优先级与准确路径

> 路径是**代码/契约约定的加载路径**，必须逐字一致（大小写敏感）。
> 角色、敌人、Boss、塔、英雄：文件不存在时自动回退灰盒，不报错；放入即替换。
> 城墙/门/敌台/地面/道具：路径先按此规范交付，场景替换在 P2 集成。

### A 包（P0，11/26 前）—— 没有它比赛画面不成立

| 资产 ID | 中文名 | 路径 | 高度/尺寸 | LOD0 三角面 | 动画 |
|---|---|---|---|---|---|
| `hero` | 主将（玩家英雄） | `assets/glb/units/hero.glb` | 1.9 m | ≤ 1200 | idle/walk/attack/dodge/hit/death |
| `hero_sword` | 腰刀（手持） | `assets/glb/weapons/hero_sword.glb` | 0.9 m 长 | ≤ 80 | — |
| `hero_spear` | 长枪 | `assets/glb/weapons/hero_spear.glb` | 2.6 m 长 | ≤ 100 | — |
| `hero_bow` | 弓箭 | `assets/glb/weapons/hero_bow.glb` | 1.4 m | ≤ 100 | — |
| `hero_firelance` | 火铳 | `assets/glb/weapons/hero_firelance.glb` | 1.2 m | ≤ 120 | — |
| `unit_spear` | 长枪兵 | `assets/glb/units/unit_spear.glb` | 1.8 m | ≤ 700 | idle/walk/attack/hit/death |
| `unit_sword` | 刀盾兵 | `assets/glb/units/unit_sword.glb` | 1.8 m | ≤ 750 | 同上 |
| `unit_archer` | 弓箭手 | `assets/glb/units/unit_archer.glb` | 1.75 m | ≤ 700 | 同上 |
| `unit_gunner` | 火器手 | `assets/glb/units/unit_gunner.glb` | 1.8 m | ≤ 750 | 同上 |
| `enemy_grunt` | 海寇（杂兵） | `assets/glb/enemies/enemy_grunt.glb` | 1.75 m | ≤ 600 | idle/walk/attack/hit/death |
| `enemy_raider` | 精锐倭刀手 | `assets/glb/enemies/enemy_raider.glb` | 1.8 m | ≤ 800 | 同上 |
| `enemy_bowman` | 敌弓手 | `assets/glb/enemies/enemy_bowman.glb` | 1.75 m | ≤ 700 | 同上 |
| `enemy_ram` | 攻城槌 | `assets/glb/enemies/enemy_ram.glb` | 2.4 × 1.6 × 3.2 m | ≤ 900 | idle/walk/attack/hit/death |
| `boss_warlord_feng` | 海寇首领·冯三（虚构） | `assets/glb/bosses/boss_warlord_feng.glb` | 3.2 m | ≤ 2500 | idle/walk/attack/hit/death/skill_a/skill_b |
| `wall_kit` | 城墙组件（墙段/城垛/门洞） | `assets/glb/fort/wall_kit.glb` | 8×6×2.2 m 一段 | ≤ 900/段 | — |
| `gate` | 城门（含门楼） | `assets/glb/fort/gate.glb` | 9×7.5×3 m | ≤ 1500 | — |
| `bastion` | 敌台/塔基 | `assets/glb/fort/bastion.glb` | 4×1×4 m | ≤ 400 | — |
| `ground_tile` | 地面地块（可拼接） | `assets/glb/fort/ground_tile.glb` | 4×4 m | ≤ 40 | — |
| `tower_bow` | 弓弩塔 | `assets/glb/towers/tower_bow.glb` | 6 m | ≤ 1400 | idle/fire |
| `tower_cannon` | 火炮塔 | `assets/glb/towers/tower_cannon.glb` | 5.5 m | ≤ 1600 | idle/fire |
| `tower_firelance` | 火铳塔 | `assets/glb/towers/tower_firelance.glb` | 5.5 m | ≤ 1500 | idle/fire |

### B 包（P1，11/30 前）—— 让画面“像永昌堡”

| 资产 ID | 内容 | 路径 | 说明 |
|---|---|---|---|
| `city_house_a/b/c` | 城内民居 3 种 | `assets/glb/fort/house_a.glb` 等 | 5×3.5×5 m，青瓦白墙色板 |
| `city_hall` | 王氏宗祠/大堂（虚构化） | `assets/glb/fort/city_hall.glb` | 10×6×8 m，视觉焦点 |
| `tree_a/b` | 树 2 种 | `assets/glb/props/tree_a.glb` | 4–5 m，低面数 |
| `rock_a` | 岩石 | `assets/glb/props/rock_a.glb` | 1–2 m |
| `barricade` | 拒马 | `assets/glb/props/barricade.glb` | 2.5 m |
| `banner` | 战旗（可换色） | `assets/glb/props/banner.glb` | 3 m，独立旗面材质槽（可选） |
| `cart` | 粮车 | `assets/glb/props/cart.glb` | 2.5 m |
| `well` | 水井 | `assets/glb/props/well.glb` | 1.5 m |
| `field_patch` | 城内农田块 | `assets/glb/props/field_patch.glb` | 4×4 m，仅装饰 |

### C 包（P2，12/02 前）—— 锦上添花

- 主将池追加 2 名虚构主将（不同体型/武器）：`boss_*`，每人 2–3 个特殊机制动画。
- 精锐兵种变体：同一基础兵种的“人海/精兵”视觉差（仅配色与甲片数量差异，不新增骨架）。
- 被毁城墙段 2 种、破损塔 1 种、胜利/失败结算背景板。
- 远景人海专用极简 LOD（每模型 ≤ 60 三角面，详见 §7）。

---

## 4. 视觉风格与调色板

- 体素粒度：角色体素边长约 **0.10–0.14 m**；建筑 0.25 m；地形 1 m。不同类别允许不同粒度，但同类必须一致。
- 轮廓优先：低模也要能一眼分辨长枪/刀盾/弓箭/火器；武器长度差异要夸张可读。
- 色板（16 色，作为起点；可在首批交付时微调一次并冻结）：

```text
石灰 #B9B3A4   深石 #7A7468   青灰瓦 #4F5A5E   木褐 #6B4B32
深木 #3F2C1E   土黄 #A98A5B   田绿 #5C6B3C   暗绿 #37452A
旗红 #A23A2F   锈铁 #6E6A63   皮甲 #8A6A46   布米 #C9BE9E
水青 #3E5F6B   金 #C9A24A    墨黑 #24211D    肤 #D8B48C
```

- 玩家方（友军/英雄）：偏明、偏暖，带金/米色识别。
- 敌方：偏暗红、铁灰、褐色；Boss 允许加入一处高饱和红作为识别点。
- 禁止：写实贴图、渐变、PBR 金属反射、描边（outline）后处理、卡通着色器贴图。

---

## 5. Blender Python 参数化脚本规范

每个资产（或同类资产组）必须有独立脚本，放在 `art_source/blender_scripts/`：

```text
art_source/
  blender_scripts/
    common_voxel.py          # 共用：色板、体素长方体、合并、导出、manifest 写入
    gen_hero.py              # 生成 hero + 4 把武器
    gen_allies.py            # 4 个友军兵种
    gen_enemies.py           # 4 个敌人 + 攻城槌
    gen_boss_warlord.py      # 首个 Boss
    gen_fort_kit.py          # 城墙/城门/敌台/地面
    gen_towers.py            # 3 种塔
    gen_props.py             # 树/石/拒马/旗/车/井/田
  blend_files/
    hero.blend  allies.blend  enemies.blend  boss_warlord.blend
    fort_kit.blend  towers.blend  props.blend
  asset_manifest.csv
```

脚本要求：

1. **纯参数化**：尺寸、颜色、体素粒度、部件位置全部写成脚本顶部常量或函数参数；禁止“只存在于 .blend 里的手工改动”。
2. **可重复**：同一脚本运行两次得到相同结果（固定随机种子；`random.seed(1559)`）。
3. **可无头运行**：
   ```bash
   blender --background --python art_source/blender_scripts/gen_allies.py
   ```
   运行结束必须自动：清理场景 → 生成 → 应用变换 → 合并 → 导出 GLB → 更新 manifest。
4. **共用函数**（`common_voxel.py`）至少提供：
   - `voxel_box(name, size, location, color)`：创建并合并方块；
   - `merge_objects(objects, name)`：合并为单网格；
   - `setup_palette_material()`：套用统一调色板材质；
   - `add_rig_and_weights(bone_layout)`：生成骨架并按“最近骨骼”刚性绑定；
   - `export_glb(path)`：应用变换、导出、校验文件存在；
   - `append_manifest(row)`：追加 CSV 行（带去重）。
5. **禁止**使用第三方 Python 包（只能 Blender 自带 `bpy`、`mathutils`、标准库）。
6. 每个脚本开头写：
   ```python
   """
   TASK-ART-001 / A 包 / 生成 4 个友军兵种
   输入：无（全部参数在本文件）
   输出：assets/glb/units/unit_*.glb
   约束：1 材质、合并网格、脚底原点、正面 +Y（Blender）/ −Z（Godot）
   """
   ```

---

## 6. 骨骼、动画与接口约定

### 6.1 骨架

- 10–14 根骨骼：`root → hips → spine → head`、`shoulder_l/r → arm_l/r`、`leg_l/r`、`weapon_r`（可选 `cape`、`flag`）。
- 每个体素簇只绑定 1 根骨骼（刚性权重），避免体素被拉伸变形。
- `root` 骨骼始终在原点，动画不带根位移（引擎负责移动）。

### 6.2 动画名（严格一致，大小写敏感）

`idle`、`walk`、`attack`、`hit`、`death`；Boss 额外 `skill_a`（冲锋前摇/冲刺）、`skill_b`（召唤/范围攻击）。塔用 `idle`、`fire`。

- `idle`：1.5–2 s 循环，轻微呼吸/晃动；
- `walk`：0.7–0.9 s 循环，原地踏步；
- `attack`：0.35–0.6 s，命中点在动画 40%–60% 处；
- `hit`：≤ 0.3 s，可叠加在任意状态上；
- `death`：0.8–1.2 s，不循环，结束时贴地；
- `fire`（塔）：0.2–0.4 s。

### 6.3 碰撞体（代码侧固定，不需要导出）

| 类别 | 胶囊半径 | 高度 |
|---|---|---|
| 英雄 / 步兵 | 0.45 m | 1.6 m |
| 攻城槌 | 0.9 m | 1.6 m |
| Boss | 1.1 m | 3.0 m |
| 塔 / 建筑 | 由代码用盒体近似 | — |

### 6.4 挂点

- 武器挂点骨骼名：`weapon_r`；武器模型原点在**握把中心**，刀尖朝 −Y（Blender，即 Godot +Z）。
- 旗面挂点：`flag_tip`（可选）。

---

## 7. 性能与渲染规范（会被审查）

1. 每个角色：**1 个 Mesh + 1 个 Skeleton3D + 1 个 AnimationPlayer + 1 个材质**。
2. 静态建筑：1 个 Mesh，不带动画；同类建筑可被 MultiMesh 实例化（不要给每栋房子单独脚本）。
3. 提供 LOD：
   - 角色 LOD1 ≤ 200 三角面（远景区人海用）；
   - 建筑 LOD1 ≤ 200 三角面；
   - LOD 命名：`unit_spear_lod1.glb`（放在同目录）。
4. 阴影：角色开启投射阴影；远景 LOD1 关闭阴影（文件里不需要设置，注明在 manifest 的 `notes`）。
5. 禁止：透明叠加材质（旗面除外，允许 Alpha Clip）、粒子、布料模拟、每帧修改网格。
6. 目标：4 个塔 + 150 个角色 + 60 个建筑，在中端 Windows 笔记本上稳定 60 FPS。

---

## 8. 导出设置（glTF 2.0）

Blender → 导出 glTF 2.0（`.glb`，单文件）：

- Format: `glTF Binary (.glb)`
- Include: Selected Objects（只导出目标资产）
- Transform: `+Y Up` 开启；`Apply Modifiers` 开启
- Data: 只勾选 Mesh、Armature、Animation；**不勾选** Cameras、Lights、Extras
- Animation: 每个 Action 单独导出，命名与 §6.2 一致；`Sampling Rate = 30`
- 材质：导出 Principled BSDF 的基础色与粗糙度即可；不导出金属度贴图
- 压缩：不启用 Draco（Godot 侧兼容性优先）
- 导出后自检：重新打开 `.glb`（Blender 新场景导入），确认 1 材质、动画名齐全、尺寸正确、无相机/灯光。

---

## 9. 交付物与 `asset_manifest.csv`

每批交付一个文件夹/压缩包，结构固定：

```text
deliver_A_20261126/
  assets/glb/units/...
  assets/glb/enemies/...
  assets/glb/fort/...
  assets/glb/towers/...
  assets/glb/bosses/...
  art_source/blender_scripts/*.py
  art_source/blend_files/*.blend
  art_source/asset_manifest.csv
  README_delivery.md   # 本批包含/不包含、已知问题、复现命令
```

`asset_manifest.csv` 列（顺序固定，UTF-8 无 BOM）：

```csv
asset_id,category,source_script,blend,glb,bounds_x,bounds_y,bounds_z,tris,materials,animations,author_ai,human_edits,license,prompt_ref,status,notes
unit_spear,character,gen_allies.py,allies.blend,assets/glb/units/unit_spear.glb,0.72,1.80,0.62,640,1,"idle|walk|attack|hit|death",GPT-6.2 Astra,"见脚本参数",项目自制,prompt_A01,delivered,LOD1 另附
```

`status` 取值：`wip` / `delivered` / `accepted` / `rejected`。我方验收后会把状态改为 `accepted`，请不要自行修改已验收行。

---

## 10. 验收清单（逐项打勾）

- [ ] 路径与文件名与 §3 完全一致（大小写一致）
- [ ] 1 材质、1 网格（角色另含 1 骨架），无相机/灯光/空物体残留
- [ ] 原点在脚底/底面中心；Scale = 1；正面朝 Godot −Z
- [ ] 尺寸与 §3 表格误差 ≤ 5%
- [ ] 三角面不超预算
- [ ] 动画名齐全且可循环状态正确；`attack` 命中点在 40%–60%
- [ ] 色板内取色；无贴图噪点、无渐变
- [ ] 导入 Godot 4.7 后无报错、无材质丢失、无动画丢失（角色/塔/Boss 会被游戏自动加载）
- [ ] `asset_manifest.csv` 行完整，`glb` 路径可直接打开
- [ ] 同一脚本重新运行能复现同一 GLB（三角面数一致）
- [ ] 在项目根目录运行 `python scripts_tooling/validate_assets.py` 无错误（只允许“A 包未齐”类警告）

验收不过的常见原因：正面朝 +Z（背对镜头）、原点在腰部、每个体素一个 Object、动画名写成 `Walk`、材质 5 个、把像素画 PNG 当模型交。

---

## 11. 禁止事项（会直接拒收）

1. 不得交付 2D 像素图、像素贴图角色、Sprite 替代 3D 模型；本项目是 **3D 体素**。
2. 不得使用任何第三方 IP、影视游戏素材、网络图片、AI 生成但无授权的纹理。
3. 不得把未核实的历史人物/战役写成模型名或动画名；Boss 名称必须带“（虚构）”或在 manifest 标注 `is_fictional=true`。
4. 不得修改游戏代码、`content/*.json` 数值、UI 布局；只交付资产与脚本。
5. 不得为了“更好看”擅自增加骨骼数量、材质数量、透明特效或后期描边。
6. 不得用整体重写的方式覆盖已有 `common_voxel.py`；需要改公共函数先提变更说明。

---

## 12. 时间表与批次

| 批次 | 内容 | 截止 | 我方动作 |
|---|---|---|---|
| A | 英雄 + 4 武器 + 4 友军 + 4 敌人 + 1 Boss + 城墙套件 + 3 塔 | 11/26 | 代码接入、跑通一场完整战斗、截图验收 |
| B | 城内建筑、树石道具、横幅、农田 | 11/30 | 替换灰盒场景、性能压测 |
| C | 追加 Boss、兵种变体、破损状态、远景 LOD | 12/02 | 最终画质与性能定档 |

如果时间不够：**先交 A 包**，B/C 可砍；但 A 包中的英雄、4 友军、4 敌人、城墙、3 塔不可缺。

---

## 13. 沟通与变更

- 每个批次开始前先回一条“接单确认”，列出你将生成的 `asset_id` 清单与预计完成时间。
- 任何尺寸/命名/动画变更必须先改 `docs/contracts/asset_contract.md` 并通知我方，不得直接改文件。
- 交付时附 `README_delivery.md`，写清：
  - 本批实际包含哪些 ID；
  - 哪些没做完、为什么；
  - 复现命令（必须可无头执行）；
  - 已知视觉/性能风险。
- 我方验收后会回写 `status=accepted/rejected` 与具体问题清单，按问题清单返工。

---

## 14. 可直接粘贴给 Astra 的开场指令

```text
你是本项目的体素美术执行方（代号 Astra）。请先完整阅读：
1) docs/handoff/astra_voxel_assets.md
2) docs/contracts/asset_contract.md
3) art_source/asset_manifest.csv 的表头与示例

本次分包：TASK-ART-001-A
范围：hero（含 4 把武器）、unit_spear、unit_sword、unit_archer、unit_gunner、
enemy_grunt、enemy_raider、enemy_bowman、enemy_ram、boss_warlord_feng、
wall_kit、gate、bastion、ground_tile、tower_bow、tower_cannon、tower_firelance。

硬约束：
- 纯 3D 体素，不是像素画；全部由 Blender Python 参数化脚本生成；
- 1 材质（共用 voxel_palette_256.png）、合并网格、脚底原点、Godot 正面 −Z；
- 动画名严格为 idle/walk/attack/hit/death（Boss 加 skill_a/skill_b；塔 idle/fire）；
- 路径严格按任务书 §3，大小写一致；
- 不得修改 content/*.json 与任何 .gd 代码。

交付：
- assets/glb/**（.glb）
- art_source/blender_scripts/*.py（可 blender --background --python 复现）
- art_source/blend_files/*.blend
- art_source/asset_manifest.csv（按任务书列顺序）
- README_delivery.md（包含/未包含、复现命令、已知问题）

验收：按任务书 §10 清单逐项自查后再交付；首批截止 2026-11-26。
```

---

## 15. 附：当前代码如何消费你的资产（供你理解，不需修改）

- 每个单位/敌人/塔在 `content/*.json` 里有 `model_path` 字段，指向 §3 的路径。
- 游戏启动时 `VoxelModel` 会尝试加载该 `.glb`；存在则替换灰盒，不存在则保持方块占位，不报错。
- 加载后会查找模型内的 `AnimationPlayer`，并按状态播放 `idle/walk/attack/hit/death`。
- 模型作为 `Visual` 节点的子节点，位置/朝向由代码控制；你无需在模型里做位移。
- 因此：**只要路径、朝向、原点、动画名正确，模型就会被自动用上。**
