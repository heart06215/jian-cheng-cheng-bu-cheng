# TASK-ART-014：苗刀模型重做 + 敌方攻击范围提示 VFX

> 版本：2026-11-27 ｜ 执行：Sol ｜ 接入：主开发（DeepSeek）
> **接入状态（2026-11-27）：已收到 `deliver_ART014_20261127/` 并接入。** 苗刀包围盒 1.70 m，旧的顶点压短补丁已删除；两个攻击范围提示 GLB 已放入 `assets/glb/vfx/` 并由 `BattleRoot.spawn_enemy_telegraph()` 使用。
> **交付 = GLB + Blender 源文件 + manifest + README + 预览图。只交计划或文字说明不算完成。**
> 本任务只做两件事：把苗刀从“骑枪感”改成正确的明代长刀；补一套敌人攻击前摇/攻击范围提示的体素 VFX。**不改代码。**

---

## 0. 当前问题（必须先看）

### 0.1 苗刀

现有 `assets/glb/units/hero_with_miaodao.glb` 的网格包围盒约为：

```text
x: 1.150 m
y: 1.972 m
z: 2.942 m   ← 武器沿 +Z 伸出接近 3 m
```

角色身高只有约 1.9 m，刀却接近 3 m，看起来像骑枪。主开发目前在 `hero_unit.gd` 里临时把 `z > 0.42` 的网格顶点压短到约 1.7 m；这是**临时补丁**，不是正式模型。新模型到货后会删掉这段补丁，按真实模型显示。

### 0.2 敌方攻击范围提示

目前敌人攻击前摇没有专门美术，Boss 冲锋用的是代码画的半透明方块。需要 Sol 交一套**能直接放进 Godot 4.7.2 的体素地面提示 VFX**，由主开发按攻击距离缩放、染色和播放。

---

## 1. 通用硬规则

- Blender 4.5.3 LTS；体素/轴对齐方块风格，和现有 ART-002~013 一致。
- **1 个网格、1 个材质、顶点色**；不得使用贴图、粒子、光晕、镜头后处理。
- 不出现第三方 IP、现成游戏素材、网络图片、日式家纹/文字。
- 坐标统一：**脚底/地面为原点，+Y 向上，+Z 为角色/攻击正前方**；单位为米，导出前应用旋转与缩放。
- 不摆场景、不做最终灯光渲染；只交白底/灰底多角度检查图。
- 文件路径、节点名、动画名必须逐字一致；改路径或动画名视为未交付。

---

## 2. A 包：苗刀主将模型重做

### 2.1 交付文件

```text
assets/glb/units/hero_with_miaodao.glb
assets/glb/units/hero_with_miaodao_lod1.glb
art_source/blend_files/hero_with_miaodao.blend
art_source/blend_files/hero_with_miaodao_lod1.blend
art_source/blender_scripts/gen_hero_variants.py   # 可复用/更新现有脚本
```

> 本批**只交合并模型**（角色 + 苗刀在同一个 GLB），不要另交 `hero_miaodao.glb` 单独武器，避免接入时重复挂刀。

### 2.2 角色与刀的比例

- 角色身高：**1.85–1.95 m**，体型、甲胄、头盔与现有 `hero_with_spear.glb` 保持一致；只改持刀姿势和苗刀外形。
- 苗刀总长（含柄）：**1.35–1.55 m**。
  - 刀柄：**0.32–0.38 m**，可双手握。
  - 刀身：**0.95–1.10 m**，单刃、有轻微弧度，刀尖是斜切/弧尖，不是长枪尖。
  - 刀身宽：**0.10–0.14 m**；厚：**0.025–0.04 m**。
  - 护手：矩形/圆盘小护手，宽度不超过 0.18 m。
- 整体包围盒必须满足：
  - `y <= 2.05 m`
  - `x <= 1.30 m`
  - `z <= 1.70 m`
  - 除刀身外，身体任何方向不得有超过 0.35 m 的突起。
- 刀不应比手臂还细长；从正面/侧面看要能一眼认出是**单刃长刀**，不是骑枪、长矛或日本刀。

### 2.3 骨骼、动作、LOD

- 保留现有骨骼名，尤其 `weapon_r`；刀必须以 `weapon_r` 为握持点。
- 动画名保持不变：`idle`、`walk`、`run`、`attack_1`、`attack_2`、`attack_3`、`dash`、`hit`、`death`；如现有文件还有 `skill_a` / `skill_b` 也保留。
- 不添加根运动；攻击动作的刀锋轨迹和现有 `vfx_miaodao_slash` 方向一致。
- `_lod1.glb` 必须同原点、同包围盒、同动画名；面数可减半。
- 面数预算：主模型 ≤ 2500 三角面，LOD1 ≤ 1200 三角面；1 材质。

### 2.4 验收图

至少交：

- 白底正面、侧面、3/4 视角的 `idle` 检查图；
- `attack_1` / `attack_2` / `attack_3` 各 1 张中段动作图；
- 一张带包围盒尺寸标注的侧视图，证明 `z <= 1.70 m`。

---

## 3. B 包：敌方攻击范围提示 VFX

### 3.1 交付文件

```text
assets/glb/vfx/vfx_enemy_telegraph_melee.glb
assets/glb/vfx/vfx_enemy_telegraph_ranged.glb
art_source/blend_files/vfx_enemy_telegraph_melee.blend
art_source/blend_files/vfx_enemy_telegraph_ranged.blend
art_source/blender_scripts/gen_enemy_telegraph.py
```

> 只做这两个文件。Boss 冲锋的旧提示由主开发另行替换，不在本包强行合并。

### 3.2 共同规格

- 根节点在**地面攻击起点**，+Z 为攻击方向，+Y 向上。
- 全部几何贴近地面：最高点 `y <= 0.03 m`，避免和地面 z-fighting；主开发会整体抬高 0.02 m。
- 1 网格、1 材质、顶点色；材质用无光照/自发光风格，允许代码整体染色。
- 不含贴图、粒子、灯光、相机朝向、骨骼、根运动。
- 动画只保留一个：`play`，不循环。
- 三角面预算：每个 ≤ 600 面。
- 缩放约定：**原始尺寸对应 1 m 攻击距离**，主开发按实际 `attack_range` 缩放 XZ，不修改 Y。

### 3.3 近战扇形提示 `vfx_enemy_telegraph_melee.glb`

- 地面 90° 扇形，外半径 **1.0 m**，从 +Z 向两侧各 45°。
- 由外圈边线 + 内部半透明扇形面组成；不要做成实心大红块。
- 形状要能读出“这一刀会打到这里”，边缘略亮，中心略暗。
- 动画 `play` 约 **0.55 s**：
  - 0.00–0.10 s：从 0.92 倍缩放到 1.0；
  - 0.10–0.38 s：轻微呼吸脉冲；
  - 0.38–0.55 s：缩放到 1.03 并淡出（如材质不便动画，至少做缩放，代码会补淡出）。
- 颜色用白/浅金顶点色，主开发运行时会染成敌方红色。

### 3.4 远程直线提示 `vfx_enemy_telegraph_ranged.glb`

- 从原点沿 +Z 的**长条 + 箭头**，长度 **1.0 m**，宽 **0.35 m**，箭头尖端在 `z = 1.0`。
- 长条离地 0.02 m，箭头略微加宽；不要做成一条细线，1280×720 下也要看得清。
- 动画 `play` 约 **0.70 s**：出现 → 向前流动/脉冲 → 淡出；不要循环。
- 颜色同样用白/浅金顶点色，运行时染成敌方红色。
- 远程敌人开火时，主开发会把 Z 轴拉到 `attack_range`；不要预设 9–15 m 的长度。

### 3.5 接入约定（Sol 不需要改代码）

- 主开发会用 `VoxelModel.apply_vertex_colors()` 应用顶点色，并用 `_spawn_glb_vfx(..., "play", ...)` 播放。
- `vfx_enemy_telegraph_melee`：按 `attack_range` 缩放 XZ，近战扇形固定 90°。
- `vfx_enemy_telegraph_ranged`：按 `attack_range` 缩放 Z，X 保持 1.0。
- 因此模型内部**不要把攻击距离烘死**，也不要给根节点加旋转/位移关键帧。

---

## 4. 交付目录与 manifest

```text
deliver_ART014_<日期>/
  assets/glb/units/hero_with_miaodao.glb
  assets/glb/units/hero_with_miaodao_lod1.glb
  assets/glb/vfx/vfx_enemy_telegraph_melee.glb
  assets/glb/vfx/vfx_enemy_telegraph_ranged.glb
  art_source/...
  renders/...
  README_delivery.md
  art_source/asset_manifest.csv
```

`asset_manifest.csv` 每行至少包含：

```text
asset_id,category,blend,glb,bounds_x,bounds_y,bounds_z,tris,materials,animations,license,status,notes
```

`README_delivery.md` 必须写：

- 每个模型的 Blender 原点、包围盒、面数、材质数、动画列表；
- 苗刀总长/刀身/刀柄/刀宽，以及相对 `hero_with_spear` 改了什么；
- 两个 VFX 的原始半径/长度、动画时长、建议染色方式；
- 在 Godot 4.7.2 隔离项目中的加载结果；
- 已知问题（如有）。

---

## 5. 验收清单

- [ ] `hero_with_miaodao.glb` 在 Godot 4.7.2 可加载，骨骼/动画名完整；
- [ ] 苗刀总长 1.35–1.55 m，包围盒 `z <= 1.70 m`，不再是 2.9 m 长枪；
- [ ] 正面/侧面/3/4 视角能看出单刃、微弧、短护手；
- [ ] `hero_with_miaodao_lod1.glb` 同原点、同动画名、同轮廓；
- [ ] 两个 VFX 根节点在地面，+Z 朝前，最高点 ≤0.03 m；
- [ ] 两个 VFX 都只有 `play` 动画，不循环，面数 ≤600；
- [ ] 1280×720 下近战扇形和远程箭头都清楚可读；
- [ ] manifest、README、预览图齐全；
- [ ] 没有改任何游戏代码、没有新增第三方素材。

---

## 6. 优先级

| 优先级 | 内容 | 建议截止 |
|---|---|---|
| P0 | `hero_with_miaodao` + LOD1 | 2026-11-28 |
| P0 | `vfx_enemy_telegraph_melee` | 2026-11-28 |
| P1 | `vfx_enemy_telegraph_ranged` | 2026-11-29 |

先交苗刀和近战扇形；远程箭头可以晚一天，但必须在本批交付内。

## 7. 后续待修（用户已另行交给 Sol）

- `hero_with_miaodao` 的**持刀姿势**仍然不对：握把、双手位置和刀身朝向需要在 Blender 里重摆，不能靠运行时旋转补丁解决。
- 下一版直接替换 `assets/glb/units/hero_with_miaodao.glb` / `_lod1.glb`，保持同骨架、同动作名与约 1.70 m 包围盒；主开发不再改模型顶点。
