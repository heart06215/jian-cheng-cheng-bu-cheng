# Sol 地面 / 技能图标 / 技能特效任务书

本批拆成 8 个任务组：模块化战场地面、5 枚英雄技能图标、5 套英雄技能体素特效、英雄弓蓄力/拉弓、5 个 Boss 的攻击与技能动作、苗刀握持复核、长枪动作检查与优化、盾刀第二段盾击。所有任务都在范围内，不得用“计划”或“建议”代替交付。本文只写规格与验收，不替代现有资产契约；路径、尺寸、动画名以本文和契约为准。加严与新增要求已并入对应章节，不另设附录。

## 1. 任务总表与优先级

| 编号 | 任务组 | 优先级 | 是否现在做 | 交付物 | 验收硬门槛 |
|---|---|---|---|---|---|
| `SOL-GS-01` | 模块化战场地面 | **P0** | 现在做；12/05 交齐 | 3 类 × 3 变体 = 9 个唯一 tile + 各自 `_lod1`；tile sheet、拼合图、夜景图、碰撞高度图、验证记录 | 8 m 网格；单 tile LOD0 ≤3500、LOD1 ≤1200；整组合计 LOD0 ≤10000、LOD1 ≤4000；接缝 ≤0.02 m；可走凸起 ≤0.3 m；1 材质、顶点色、无贴图 |
| `SOL-GS-02` | 英雄技能图标 5 枚 | **P0** | 现在做；最先出首版 | 5 张 256×256 + 5 张 64×64 PNG + 1280×256 sheet + 48px 检查图 + 提示词/生成记录 | 透明底、无文字；3/4 俯视、主体 80%、左上光、1–2 px 描边；48 px 下能分辨环形/突进/落雨/爆炸/闪电链 |
| `SOL-GS-03` | 英雄技能体素特效 5 套 | **P0 / P1** | 现在做；12/05 交齐 | 每套 LOD0 + `_lod1` 共 10 个 GLB；每套 3 帧；5 技能 contact sheet；manifest | `play`、非循环、无根位移；LOD1 ≤40% LOD0 且保留主轮廓；1280×720 夜景不遮 UI、不糊、不刺眼 |
| `SOL-GS-04` | 英雄弓蓄力/拉弓动画 | **P0** | 现在做；12/04 首版 | `hero_with_bow.glb` + `_lod1.glb`；`draw` / `draw_hold` / `release`；0/50/100% 蓄力 + 释放图 | 动画名固定；`draw` 0.35–0.45 s、`release` 0.18–0.25 s；右手握把、左手拉弦；根节点无位移；LOD1 同动作 |
| `SOL-GS-05` | Boss 攻击与技能动作补全 | **P0 / P1** | 12/04 普通攻击；12/05 机制动作 | 5 个 Boss GLB + `_lod1`；语义化 clip；每 Boss 4–6 帧 contact sheet | 保留 `attack` / `skill_a` / `skill_b`；前摇/命中帧对齐；重械/远程/毒刃不同形；根节点无位移 |
| `SOL-GS-06` | 苗刀握持/刃口方向复核 | **P0** | 现在做；12/04 复核 | 正面/侧面/3/4 待机图 + attack_1/2/3 命中帧；必要时修正版 GLB + LOD1 | 刃口朝外/朝前、刀尖朝 +Z、双手握柄、无穿模；README 写“复核通过”或改动清单 |
| `SOL-GS-07` | 长枪动作检查与优化 | **P0 / P1** | 英雄 12/04；小兵 12/05 | 4 套长枪 GLB + `_lod1`；英雄 `attack_1/2/3` 三段；小兵前刺；contact sheet | 枪尖沿 +Z 刺出，不能像大刀横挥；枪尖/枪杆/握点不反、不穿身体；命中帧写 README；根节点无位移；LOD1 同动作 |
| `SOL-GS-08` | 盾刀第二段改为盾击 | **P0** | 现在做；12/04 首版 | `hero.glb` + `hero_lod1.glb`；`attack_2` 盾击；4 帧 contact sheet 正面/3/4 | 盾面命中帧朝 +Z；手臂不穿盾；保留 `attack_1` / `attack_3` 刀斩与 `attack`；无穿模/反手 |

### 1.1 建议顺序

1. **`SOL-GS-02` 图标**：最快，先让 HUD 不再五把武器共用一张图。
2. **`SOL-GS-04` 弓蓄力**：单角色、动作范围明确，12/04 首版就能交。
3. **`SOL-GS-05` Boss 普通攻击优先、机制动作次之**：先解决“看不出要出招”，再补毒瘴/箭雨/炮轰/召唤。
4. **`SOL-GS-07` 长枪**：先英雄三段（12/04），再小兵前刺（12/05）。
5. **`SOL-GS-08` 盾刀第二段盾击**：单段替换，12/04 首版可交。
6. **`SOL-GS-06` 苗刀复核**：检查成本低，但必须先确认方向，避免主开发反复合并。
7. **`SOL-GS-01` 地面**：工作量大、接缝返修长，放在 12/04–12/05 主投入。
8. **`SOL-GS-03` 技能特效**：依赖技能语义，最后集中收尾。

> 这是建议顺序，最终按主开发验收排期调整。长枪/盾击放在 Boss 动作之后、苗刀复核之前或之后均可，由主开发验收排期决定。所有任务都要交，不能删项。

### 1.2 交付节奏

| 时间 | 必须完成 |
|---|---|
| 12/03 | 回接单确认；图标概念图、地面 tile 布局、弓/Boss/苗刀/长枪/盾击 clip 清单；确认 9 个唯一 tile |
| 12/04 | 第一版：5 图标（256+64）、弓 `draw/draw_hold/release`、Boss 普通攻击 clip、苗刀复核图、盾击 `attack_2`、英雄长枪三段 |
| 12/05 | 交齐：地面 9 tile + LOD1、Boss 机制动作、5 套技能特效、小兵/精锐长枪前刺；全部返修；18:00 冻结 |
| 12/06 | 只做阻塞性返修；不接新需求；主开发完成接入与比赛打包 |

## 2. 通用规范（本批必守）

### 2.1 体素风格锁

- 所有可见几何由**轴对齐方块/长方体**组成，面法线只允许 ±X、±Y、±Z。
- 平直着色；禁止斜面、圆柱、圆锥、球体、平滑倒角、任意角度多边形。
- 每个资产 **1 个材质**；颜色优先顶点色或 256×256 最近邻调色板，优先吸附现有 16 色板。
- 地面与模型：基础色 + 粗糙度 **0.85–1.0**；禁止金属度、法线贴图、写实 PBR。
- **地面与模型禁止透明混合、禁止用贴图伪装细节。** VFX 例外：允许无光照、透明混合或加法发光，但必须 1 材质并登记；图标是 PNG，不受 3D 材质规则限制。
- 禁止文字、Logo、水印、第三方 IP、日式家纹、哥特花纹、现代机械。
- 细节靠方块布局、配色和体素碎件，不靠加面数或曲面。

### 2.2 坐标、原点与导出

| 项 | 规定 |
|---|---|
| 单位 | 1 Blender Unit = 1 m；导出后 1 Godot Unit = 1 m |
| 上方向 | Y+ |
| 正面 | Godot **+Z**；Blender 建模时正面朝 **−Y** |
| 模型原点 | 底面中心；地面 tile 取 tile 底面中心，顶面 y=0.05 |
| VFX 原点 | 效果中心；地面范围类取范围中心的地面投影，方向类以 +Z 为前向 |
| 变换 | 导出前 Apply Scale / Rotation；Scale = 1,1,1 |
| 动画 | 30 FPS；动画不带根位移；位移由代码负责 |
| LOD 命名 | 统一 `_lod1.glb`；地面 tile 与 VFX 都用此后缀，不用 `_lite`、`_low`、`_2` |
| 导出 | 不导出灯光、相机、世界环境、碰撞体、参考图、空物体 |

### 2.3 交付纪律

- **不要改项目 `assets/`、代码、JSON、UI。** 只交模型、贴图、渲染和验证记录；主开发负责接入。
- 不覆盖现有文件；新文件放独立交付目录，路径按第 11 章。Boss/弓/苗刀/长枪/盾刀的“同路径替换”指交付目录内同名文件，不是直接改项目 `assets/`。
- 交付目录固定为 `deliver_SOL_GROUND_SKILLS_20261204/`，根目录必须含**空 `.gdignore`**。
- 概念图只作参考，不入游戏包；最终以 `.glb` / `.png` 和验证记录为准。
- 路径、文件名、尺寸、动画名、LOD 后缀必须逐字一致；改名视为未交付。

## 3. SOL-GS-01 战场地面精细化（P0，重点）

### 3.1 当前问题与目标

英雄俯视视角下，大片地面仍像灰色调试石板，细节少、层次平。现有 `assets/glb/fort/battlefield_ground_v2.glb` 只覆盖中心区域，翼侧靠代码铺草地。用户明确要求“地面场景也需要优化变得更加精细”。

**本任务不是把旧地面整体放大。** 要做一套**模块化可拼接地面**：3 类 tile、每类 3 个变体、统一 8 m 网格，由主开发按格摆放或 MultiMesh 合批。目标是让地面在近景、夜景和拼合边缘都经得起看，而不是一张更大的灰色地板。

### 3.2 覆盖范围与 tile 网格

| 项 | 规定 |
|---|---|
| 覆盖范围 | 世界坐标 x **−44…+44**、z **−20…+60**，约 88×80 m |
| 网格 | **8×8 m** 方格；横向 11 列、纵向 10 行，共 110 个摆放位 |
| tile 原点 | 每块 tile 的**底面中心**；局部 x −4…+4、z −4…+4；顶面 y=0.05 |
| 摆放坐标 | 列中心 x：−40、−32、−24、−16、−8、**0**、8、16、24、32、40；行中心 z：−16、−8、0、8、16、24、32、40、48、56 |
| 功能列 | 官道中心列 x=0；路肩列 x=±8；其余列为草地/田埂 |
| 朝向 | Godot +Z 为敌方来路/远端，−Z 为城门方向；tile 不缩放，只允许 0°/90°/180°/270° 旋转 |
| 边缘 | 每块 tile 四边必须落在 8 m 网格线上；相邻边顶点对齐，接缝 ≤0.02 m |

> 整组 88×80 m 需要 110 个摆放位，但只有 **9 个唯一 tile**。主开发用实例化/MultiMesh 摆放；面数预算按 9 个唯一 tile 之和计，不按 110 次重复摆放累加。

### 3.3 模块化 tile 套件

| 类型 | 文件 | 尺寸 | 变体 | 原点 | LOD1 |
|---|---|---|---:|---|---|
| 官道中心 | `ground_road_a.glb` / `_b` / `_c` | 8×8 m | 3 | 底面中心 | `ground_road_a_lod1.glb` 等 |
| 官道路肩/草泥过渡 | `ground_shoulder_a.glb` / `_b` / `_c` | 8×8 m | 3 | 底面中心 | `ground_shoulder_a_lod1.glb` 等 |
| 草地/田埂 | `ground_grass_a.glb` / `_b` / `_c` | 8×8 m | 3 | 底面中心 | `ground_grass_a_lod1.glb` 等 |

- **官道中心 tile** 整块是 8 m 宽夯土路面；两条车辙、碎石、泥点都在 tile 内解决，边缘 1 m 内不放水洼或大石。
- **路肩 tile** 的官道边固定在 **+X 边**；左侧路肩列用 0°，右侧路肩列用 180° Y 旋转摆放。旋转后边缘顶点仍必须对齐，不得用负缩放镜像。
- **草地 tile** 可 0°/90°/180°/270° 旋转增加变化；田埂、草皮边缘不得跨出 tile 边界。
- 每类 3 个变体只改内部细节，**四边轮廓和边缘颜色必须一致**；同一变体不得上下左右相邻重复，按 a→b→c 轮换。
- 如果主开发坚持整块地面，必须交边缘拼合证明：与现有海滩、城墙、翼墙的接缝 ≤0.02 m、无高度跳变，并在 README 说明为什么不用 tile。默认不推荐整块方案。

### 3.4 边缘拼接规则

1. 四边顶点必须落在 1 m 网格上；边缘高度统一 y=0.05，不允许倒角、圆边、抬高路缘。
2. 相邻 tile 不得重叠、不得留缝；接缝位置误差 **≤0.02 m**，高度差 **≤0.02 m**。
3. 接缝两侧顶点色必须连续，色差不超过 1 个色板阶；不允许一边土黄、一边突然变田绿。
4. 车辙、水洼、草皮边缘不得压在 tile 边界上；边界 1 m 内保持大色块过渡。
5. 交付 `renders/ground/ground_seam_closeup.png`：4 块 tile 十字拼接的近景，能看到接缝但不明显。
6. 官道中心 tile 与路肩 tile 的 +X/−X 边颜色必须能直接对接；路肩外侧与草地 tile 同理。

### 3.5 内容分层与细节层级

从城门 z −20 向敌方 z +60 推进：

| 区域 | 内容 | 颜色与细节 |
|---|---|---|
| 城门前 z −20…−14 | **踩实泥地**，近战最密集 | 深一档土黄/木褐；只放贴地泥点和小碎石，**不放任何凸起物** |
| 官道 x −4…+4 | **8 m 夯土官道** | 土黄/木褐；至少两条车辙，各宽 0.25 m、下凹 0.05 m；路面零星碎石 |
| 官道两侧 | **踩秃草地 / 田绿草皮** | 田绿、暗绿交错，不规则边缘；越靠城门越秃、越多泥 |
| 水洼 | **3–5 个雨后水洼** | 水青；下凹 0.05 m，阶梯边缘；只放路边，**不放在官道中间** |
| 全场地表 | **碎石、草簇、泥点** | 0.25 m 点缀块；草簇高度 ≤0.25 m；官道中心只放贴地碎石/泥点 |
| 远端 z +50…+60 | **沙土过渡** | 布米偏土黄，逐步接入现有海滩；不要明显直线分界 |

细节层级必须按距离递减：

- **近景 z −20…+10：** 0.25 m 级碎石/草簇 + 1 m 级色块；草皮边缘用 0.25 m 小块咬进泥地。
- **中景 z +10…+40：** 以 1 m 级色块为主，0.25 m 点缀减少；仍要能看出车辙和水洼。
- **远景 z +40…+60 / LOD1：** 允许 2 m/4 m 色块；删除 0.25 m 点缀，但保留官道、水洼、泥地大形。
- **禁止用贴图伪装细节。** 所有碎石、草簇、水洼、车辙都必须是几何/顶点色；不能贴一张噪声图或法线图充数。

水洼与车辙的硬要求：

- 水洼数量 **3–5 个**，最长边 ≤6 m，边缘每级 0.25 m，下凹 **0.05 m**；只放路边，不放在官道中间。
- 车辙至少 **两条**，各宽 **0.25 m**、凹 **0.05 m**；中心线约在 x=−1.8 m 与 x=+1.8 m，**不能穿过城门正中心 x=0**；城门门槛处断开或绕开中心。
- 车辙与水洼边缘不得有尖角挡路；水洼不得形成坑洞。

### 3.6 可读性要求

- **城门正面 8 m 宽冲锋通道**（x −4…+4、z −20…−8）不得出现水洼、石头、草丛、断木等挡视线/误导走位的凸起；只允许贴地泥点、颜色变化和车辙下凹。
- 官道与草地颜色对比要能让玩家一眼看出可走主路：土黄/木褐 vs 田绿/暗绿，明度差建议 ≥15%，但饱和度不要拉满，避免高饱和“玩具感”。
- 同一区域控制在 3–4 个邻近色；不要彩虹渐变、不要大面积纯白。
- 夜景下不能变成一片黑：官道、城门泥地、水洼边缘至少保留可读的明度层次。
- 交付 `renders/ground/ground_night_three_quarter.png` 与 `ground_dusk_three_quarter.png` 各一张，使用游戏现有夜间/黄昏光照或中性月光，不要用纯黑背景遮丑。

### 3.7 可走性与碰撞验收

- 可走区域**任何凸起 ≤0.3 m**；单位不做爬坡。
- 塔位/建筑落点周围 **3 m 平整**，起伏 ≤0.05 m；具体落点由主开发在接入前提供，Sol 在 README 登记已预留的位置。
- 高于 0.3 m 的装饰物只允许放在 |x| > 15 的路边，并在 README 逐个列出坐标、尺寸、原因。
- 水洼只下凹 0.05 m，不形成坑洞；边缘不得有尖角挡路。
- 地面不得有穿透视线的洞；tile 边缘收边要能遮住底面。
- 交付 `renders/ground/ground_collision_height.png`：俯视高度示意图，标出 >0.3 m 装饰物；或在 README 用表格列全部 >0.3 m 装饰物位置。两者至少一项，推荐图 + 表。
- 主开发会用现有碰撞/地形逻辑接入，Sol 不写碰撞代码、不加碰撞体。

### 3.8 性能、LOD 与文件

| 项 | 要求 |
|---|---|
| 单 tile LOD0 | ≤3500 三角面 |
| 单 tile LOD1 | ≤1200 三角面 |
| 整组唯一 tile LOD0 | 9 个 tile 合计 ≤10000 三角面 |
| 整组唯一 tile LOD1 | 9 个 tile 合计 ≤4000 三角面 |
| 材质 | 每个 tile 1 个材质；整组共用 1 套顶点色/材质参数 |
| 透明/贴图 | 禁止透明混合；禁止贴图；只用顶点色 |
| 文件大小 | 单个 tile ≤2 MB；LOD1 ≤1 MB |
| 必须登记 | 每个 tile 的 AABB、三角面、材质数、LOD 面数 |

- LOD1 命名统一 `_lod1.glb`；LOD1 合并 2 m/4 m 块、删除 0.25 m 点缀，但保留官道、水洼、泥地大形，原点/覆盖范围不得偏移。
- 整组面数按 9 个唯一 tile 之和计算；110 个摆放位由主开发实例化，不重复计入资产预算。
- 如果整组超预算，先减远景 tile 细节，不得减少“3 类 × 3 变体”。

### 3.9 验收图

| 文件 | 内容 |
|---|---|
| `renders/ground/ground_tile_sheet.png` | 9 个 tile 的白底俯视并排图，标类型/变体 |
| `renders/ground/ground_top_ortho.png` | 整组 88×80 m 正交俯视，白底 |
| `renders/ground/ground_three_quarter.png` | 整组 3/4 视角，能看出官道、车辙、水洼、草皮层次 |
| `renders/ground/ground_composite_top.png` | 与现有城墙/城门/海滩拼合的正交俯视 |
| `renders/ground/ground_composite_three_quarter.png` | 同上，3/4 视角 |
| `renders/ground/ground_seam_closeup.png` | 4 块 tile 十字接缝近景，证明 ≤0.02 m |
| `renders/ground/ground_night_three_quarter.png` | 夜景 3/4，检查不发黑 |
| `renders/ground/ground_dusk_three_quarter.png` | 黄昏 3/4，检查色温与可读性 |
| `renders/ground/ground_collision_height.png` | 俯视高度示意，标 >0.3 m 装饰物 |

- 拼合图只用于检查尺寸和接缝，不要求最终场景灯光。
- 尺寸标注写在图外或图注里，**不要把文字烘进模型/贴图**。
- 图中标出覆盖范围、官道宽度、水洼位置、tile 接缝和冲锋通道。

### 3.10 主开发接入说明

主开发会删除代码铺的灰色石板/草地，改为按 8 m 网格摆放 tile 或 MultiMesh 合批，并按距离切换 `_lod1`。Sol 不要改 `fort_builder.gd`、场景或任何代码；只交 tile、源文件、渲染和验证记录。

## 4. SOL-GS-02 英雄技能图标 5 枚（P0）

### 4.1 当前问题

HUD 目前只有通用 `assets/ui/icons/skills/skill.png`，五把武器共用一张图，玩家看不出当前技能是什么。用户要求“英雄技能都没有做对应图标”。本任务按 `content/weapons.json` 的五个技能各做 256×256 与 64×64 两档图标。

### 4.2 图标清单

| 武器 id | 技能 | 256×256 文件 | 64×64 文件 | 形状 |
|---|---|---|---|---|
| `sword` | 回旋斩 | `assets/ui/icons/skills/skill_sword.png` | `assets/ui/icons/skills/skill_sword_64.png` | 环形刀光/旋身斩 |
| `spear` | 破阵突刺 | `assets/ui/icons/skills/skill_spear.png` | `assets/ui/icons/skills/skill_spear_64.png` | 向前突进的枪尖与速度线 |
| `bow` | 箭雨 | `assets/ui/icons/skills/skill_bow.png` | `assets/ui/icons/skills/skill_bow_64.png` | 多支箭从上方落下 |
| `firelance` | 震天雷 | `assets/ui/icons/skills/skill_firelance.png` | `assets/ui/icons/skills/skill_firelance_64.png` | 火药爆心/火浪 |
| `miaodao` | 五雷正法 | `assets/ui/icons/skills/skill_miaodao.png` | `assets/ui/icons/skills/skill_miaodao_64.png` | 多道分叉闪电链 |

> 10 个文件名必须逐字一致。不要用 `skill_1.png`、`sword_skill.png`、中文名或大写后缀；主开发按这些路径做 HUD 映射。

### 4.3 统一构图与颜色

- 尺寸 **256×256** 与 **64×64**，PNG，**透明底**，保留 alpha 通道。
- **3/4 俯视**，体素小物件；不要正面平视、不要纯平面图标。
- 左上光，右下暗部；光源方向与现有 HUD 图标一致。
- **1–2 px 深色描边**，保证在浅色/深色 HUD 上都可读。
- 主体占画面约 **80%**，四周留安全边距；无背景、无文字、无数字、无 Logo、无水印。
- 无发光溢出：外轮廓外不得有半透明光晕、彩色雾边、投影大块。
- 颜色遵循现有图标体系：**金、朱砂、青灰、火橙**；不要蓝紫霓虹、不要彩虹渐变、不要大面积纯白。
- 每张最多 3 个主色 + 1 个点缀色；同一套 5 张的描边宽度、光源方向、饱和度和明度要一致。
- 64×64 版本必须**单独重绘/优化**，不能用 256 直接双线性缩小糊成一团；缩到 48 px 仍要能认出形状。

### 4.4 形状区分

五张图必须能区分五种形状，不能五张都像一团刀光：

| 技能 | 必须读出的形状 | 禁止 |
|---|---|---|
| 回旋斩 | **环形**月牙刀光，内圈留空或接近留空 | 实心圆盘、单道斜刀光 |
| 破阵突刺 | **突进**枪尖 + 速度线，方向明确 | 扇形刀光、环形 |
| 箭雨 | **落雨**式多箭，至少 3 支箭可读 | 单支箭、爆炸球 |
| 震天雷 | **爆炸**中心 + 外圈火浪/碎屑 | 通用火球、圆形刀光 |
| 五雷正法 | **闪电链**折线分叉，链接点清楚 | 单条直线、环形光 |

交付前做一次**单色剪影测试**：把 5 张图标各转成 1 色黑剪影，缩到 48×48；5 个轮廓必须仍能一一对应。把测试图交为 `renders/icons/skill_icons_48px_check.png`。

### 4.5 交付物

| 文件 | 内容 |
|---|---|
| 5 张 `skill_*.png` | 256×256 透明底原图 |
| 5 张 `skill_*_64.png` | 64×64 透明底优化图 |
| `renders/icons/skill_icons_sheet.png` | 5 图标并排 **1280×256** 检查图 |
| `renders/icons/skill_icons_48px_check.png` | 48px 单色剪影/可读性检查图 |
| `art_source/prompts/skill_icons_prompts.md` | 每张图的提示词、负面词、生成轮次、筛选理由 |
| `art_source/concepts/skill_icons/` | 每轮候选图，标注最终采用哪张 |

- 每张至少出 2–4 个候选，最多 6 轮；不要只交一张未筛选的图。
- 后期只允许裁切、去底、整体亮度/对比微调；不允许重绘成非体素风格。
- README 必须写清每张图对应的 `weapon_id` 与技能中文名，方便主开发映射。

### 4.6 验收标准

- [ ] 10 个文件名、路径、尺寸逐字正确。
- [ ] 透明底干净，无白边、灰边、半透明脏边、发光溢出。
- [ ] 3/4 俯视、体素小物件、左上光、1–2 px 深色描边。
- [ ] 主体约占 80%，256/64 两档都清晰；48 px 下能分辨 5 个技能。
- [ ] 五张形状分别读出环形/突进/落雨/爆炸/闪电链，不能同质化。
- [ ] 无文字、无水印、无第三方 IP、无日式家纹、无蓝紫霓虹。
- [ ] 与现有 `skill.png` / `sprint.png` / `secondary.png` 并排不突兀。

### 4.7 接入说明

主开发会在 HUD 里按 `weapon_id` 或 `skill.type` 映射到上述 256/64 文件名，替换通用 `skill.png`。Sol 不要改 UI 场景、主题、代码或 `weapons.json`；只交 PNG、sheet、检查图、提示词和生成记录。

## 5. SOL-GS-03 英雄技能体素特效 5 套（P0/P1）

### 5.1 当前问题

`HeroUnit.try_skill()` 里多数技能只调用通用 `spawn_aoe_effect`，没有专属特效，五个技能的视觉表现分不开。用户要求“英雄技能也没有对应的特效”。本任务做 5 套体素 VFX，每套交 LOD0 + LOD1，由主开发按 `skill.type` / `weapon_id` 播放。

### 5.2 特效清单

| 技能 | LOD0 文件 | LOD1 文件 | 基准尺寸 | 时长 | LOD0 面数 | LOD1 面数 | 优先级 |
|---|---|---|---|---:|---:|---:|---|
| 回旋斩 | `vfx_skill_whirlwind.glb` | `vfx_skill_whirlwind_lod1.glb` | 半径约 5.5 m 的 360° 月牙刀风环 | 0.4–0.5 s | 600–1000 | 240–400 | **P0** |
| 破阵突刺 | `vfx_skill_spear_dash.glb` | `vfx_skill_spear_dash_lod1.glb` | 沿 +Z 长 9 m、宽 2.6 m 的枪风/冲刺残影 | 0.3–0.4 s | 400–800 | 160–320 | **P0** |
| 震天雷 | `vfx_skill_thunder_crash.glb` | `vfx_skill_thunder_crash_lod1.glb` | 4.5 m 爆心 + 火浪/碎屑 | 0.5–0.7 s | 700–1200 | 280–480 | **P0** |
| 箭雨 | `vfx_skill_arrow_rain.glb` | `vfx_skill_arrow_rain_lod1.glb` | 6 m 圆形落区，多支箭从上方落下/插地 | 0.7–0.9 s | 800–1200 | 320–480 | **P1** |
| 五雷正法 | `vfx_skill_five_thunder.glb` | `vfx_skill_five_thunder_lod1.glb` | 3 道闪电链从主将射向目标 | 0.4–0.6 s | 800–1400 | 320–560 | **P1** |

> P1 不是可选。两套 P1 必须在 12/05 中午前补齐；如果 12/04 有空，提前交。不得用“复用旧特效”代替新文件。

### 5.3 统一规格

- 每套必须交 **LOD0 + LOD1** 两档；LOD1 用 `_lod1.glb` 后缀，用于手机低画质或远距离。
- LOD1 面数 **≤40% LOD0**，保留主要轮廓、主色和命中帧；不能只剩一团小方块。
- 动画名统一 **`play`**，30 FPS，播放一次，不循环。
- 原点在**效果中心**；+Z 为前向；地面范围类取范围中心的地面投影，方向类取效果包围盒中心。
- 动画**不带根位移**；位移、缩放、震屏、命中判定由代码负责。
- 每个文件 **1 个材质**，≤1 MB；LOD0/LOD1 分别检查。
- 顶点色、无光照（unlit）；允许透明混合或加法发光，但必须登记。
- 禁止粒子贴图、屏幕后处理、镜头光晕、光晕贴图、烟雾面片。
- 发光只用于核心/电弧/枪尖，不能整团过曝；夜景里要能看清形状，不是一片白光。
- 轴对齐方块/长方体；闪电、火浪、刀风都用阶梯方块拼，不用平滑曲线。

### 5.4 时间轴要求

每套必须写清**起手/预警帧、命中帧、收尾帧**；命中帧要与游戏伤害结算时间对齐。默认时间轴如下，主开发如使用不同命中时间，可在 README 登记并调播放速度，不得改动画名。

| 技能 | 总时长 | 起手/预警 | 命中帧 | 收尾 |
|---|---:|---|---:|---|
| 回旋斩 | 0.45 s | 0.00–0.06 s 刀风淡入 | **0.10 s** | 0.30–0.45 s 月牙消散 |
| 破阵突刺 | 0.35 s | 0.00–0.05 s 枪尖亮起 | **0.08 s** | 0.20–0.35 s 残影收束 |
| 箭雨 | 0.80 s | 0.00–0.15 s 落区提示 | **0.30–0.55 s** 分批落箭 | 0.55–0.80 s 尘土收尾 |
| 震天雷 | 0.60 s | 0.00–0.05 s 引信亮核 | **0.08 s** 爆心 | 0.20–0.60 s 火浪/碎屑 |
| 五雷正法 | 0.50 s | 0.00–0.05 s 起手电弧 | **0.10–0.20 s** 三道链命中 | 0.30–0.50 s 电弧消散 |

- 命中帧必须能单独截出来，作为 `*_hit.png`；不能命中帧还在起手或已经完全收尾。
- 动画帧率 30 FPS；不要用 60 FPS 烘焙再降速，避免命中帧漂移。

### 5.5 逐套要求

#### 5.5.1 `vfx_skill_whirlwind.glb`（回旋斩，P0）

- **360° 月牙环**，内圈留空，不能是实心圆盘；外半径约 **5.5 m**，主体高度 0.4–1.8 m。
- 用 3–5 段错位月牙组成环，段间留缺口，能看出旋转方向。
- `play` 0.4–0.5 s：环整体绕 Y 轴转 180–270°，各段错峰出现；不要根位移。
- 原点在环中心地面 (0,0,0)；几何向上展开。
- 颜色用布米/金/锈铁，少量火色；不要纯白大光环。
- LOD1 保留完整环形轮廓和 3 段以上月牙，不能退化成圆点。
- 接入点：主开发在盾刀 `sword` 分支，把特效放在主将脚下，按技能范围缩放半径。

#### 5.5.2 `vfx_skill_spear_dash.glb`（破阵突刺，P0）

- 沿 **+Z** 的枪风/冲刺残影，长 **9 m**、宽 **2.6 m**，主体高度 0.5–2.2 m。
- 前段收束成枪尖，后段 2–3 层错位方块做速度残影；**不能做成扇形刀光**。
- `play` 0.3–0.4 s：从起点向 +Z 快速展开，尾段先消失；不要根位移。
- 原点在效果包围盒中心，局部 z −4.5…+4.5；主开发按半长偏移到施法点前方。
- 颜色用布米/石灰/锈铁，枪尖少量金；不要蓝紫能量波。
- LOD1 保留“细长枪风 + 枪尖”轮廓，不能变成一团方块。
- 接入点：主开发在长枪 `spear` 分支，按主将朝向旋转 +Z，播放一次。

#### 5.5.3 `vfx_skill_arrow_rain.glb`（箭雨，P1）

- **6 m 圆形落区**；至少 **8 支箭**从上方不同高度落下，部分插地、部分在空中。
- 箭杆/箭头用细长方块，落点集中在圆内；地面可有一个**淡色落区提示**，但不得遮挡角色脚底。
- `play` 0.7–0.9 s：前 0.15 s 显示落区提示，随后箭支分批落下；不要根位移。
- 原点在落区中心地面 (0,0,0)；箭支最高约 7 m。
- 颜色用木褐/深木/锈铁，落点少量土黄尘块；不要透明轨迹线。
- LOD1 保留至少 5 支箭和圆形落区轮廓。
- 接入点：主开发在弓箭 `bow` 分支，把落区中心放在目标点，按技能半径缩放。

#### 5.5.4 `vfx_skill_thunder_crash.glb`（震天雷，P0）

- **4.5 m 爆心** + 火浪/碎屑；中心亮核、外围 2–3 层阶梯火浪、少量飞散碎块。
- **不能只是通用爆炸球**：必须能读出“中心亮核 + 外圈火浪 + 碎屑”三层。
- `play` 0.5–0.7 s：中心先亮，火浪向外推，碎屑最后消失；不要根位移。
- 原点在爆心地面 (0,0,0)；主体高度 0.2–3.0 m。
- 颜色用金/旗红/深木/墨黑；亮核面积要小，不要纯白大闪。
- LOD1 保留中心亮核 + 一圈火浪，碎屑可减半。
- 接入点：主开发在火铳 `firelance` 分支，把爆心放在目标点，播放一次；震屏由代码做。

#### 5.5.5 `vfx_skill_five_thunder.glb`（五雷正法，P1）

- **3 道分叉闪电链**从主将方向射向 +Z，整体长 **9 m**；三条链在 X/Y 上错位，分叉不超过 0.8 m。
- 闪电用 0.15–0.3 m 的阶梯方块折线拼；**链接点要明确**，能看出三条链的分叉/汇合。
- 颜色用**青白/金**，少量墨黑勾边；不要蓝紫霓虹。
- `play` 0.4–0.6 s：三道链错峰亮起，末端先命中；不要根位移。
- 原点在效果包围盒中心，局部 z −4.5…+4.5；主开发按目标距离沿 Z 缩放，或复用旧链式逻辑分段播放。
- 可参考/升级现有 `assets/glb/vfx/vfx_five_thunder.glb`，但**不要覆盖旧文件**；README 必须写清是“重做”还是“基于旧文件改”，以及改了哪些段。
- LOD1 保留 3 条链的主分叉，不能合并成一条直线。
- 接入点：主开发在苗刀 `miaodao` 分支，按主将到目标的方向旋转 +Z，播放一次；命中判定仍由代码负责。

### 5.6 颜色、材质与夜景

- 顶点色、无光照；允许透明混合或加法发光，但只限 VFX，且 1 材质并登记。
- 禁止贴图粒子、屏幕后处理、光晕贴图、镜头光晕；所有形状必须是几何。
- 发光只用于核心/电弧/枪尖；不能整团过曝，不能在 1280×720 夜景里糊成一片。
- 夜景检查图：`renders/vfx/vfx_skill_night_check.png`，1280×720，叠在游戏夜景/中性暗背景上。
- 检查标准：不遮 HUD、不遮角色头脚、命中帧能读、LOD1 仍能认出技能。

### 5.7 交付物

| 文件 | 内容 |
|---|---|
| 5 个 LOD0 `vfx_skill_*.glb` | 桌面/高画质 |
| 5 个 `vfx_skill_*_lod1.glb` | 手机低画质/远距离，≤40% LOD0 面数 |
| 每套 3 帧 | `*_start.png` 起手、`*_hit.png` 命中、`*_end.png` 收尾 |
| `renders/vfx/vfx_skill_contact_sheet.png` | 5 技能 contact sheet，至少含命中帧 |
| `renders/vfx/vfx_skill_night_check.png` | 1280×720 夜景可读性检查 |
| `art_source/` | Blender、生成脚本、概念图、时间轴说明 |

- 每个特效的 3 帧预览必须来自同一视角、同一缩放，方便对比。
- contact sheet 每格标技能名/文件名；文字只放图注，不烘进模型。

### 5.8 验收标准

- [ ] 10 个 GLB 文件名、路径、动画名 `play`、时长、面数全部达标。
- [ ] LOD1 ≤40% LOD0 面数，保留主轮廓；LOD0/LOD1 原点、朝向一致。
- [ ] 每个 GLB 只有 1 个材质；顶点色可读；无粒子贴图、无屏幕后处理。
- [ ] 5 套特效能一眼区分：环、直线枪风、落箭、爆心、闪电链。
- [ ] 起手/命中/收尾三帧齐全；命中帧与伤害结算时间对齐。
- [ ] 1280×720 夜景下不遮 UI、不糊成一片、不刺眼；命中帧可读。
- [ ] 每套有白底/灰底预览图和游戏视角叠加图。

### 5.9 接入说明

主开发会在 `HeroUnit.try_skill()` 中按 `skill.type` / `weapon_id` 选择对应 GLB，设置位置、朝向、缩放和播放时机；低画质档切 `_lod1`。Sol 只交 GLB、Blender、预览、manifest 和 README；不要改 `hero_unit.gd`、战斗代码、场景或 UI。

## 6. SOL-GS-04 英雄弓蓄力/拉弓动画（P0）

### 6.1 现状与目标

`hero_with_bow.glb` 目前只有 `idle/walk/run/attack/dash/hit/death`，没有 `draw/charge` 动画；游戏只能靠放慢 `attack` 模拟蓄力，手感和弓弦表现不对。本任务给英雄弓补一套可被代码直接调用的蓄力/拉弓动作。

### 6.2 文件与替换

| 文件 | 说明 |
|---|---|
| `assets/glb/units/hero_with_bow.glb` | 更新主模型；放在交付目录内，不直接改项目 `assets/` |
| `assets/glb/units/hero_with_bow_lod1.glb` | 同动作的 LOD1；面数按现有预算 |

- 保留现有 `idle/walk/run/attack/dash/hit/death`。
- 新增动画名固定：`draw`、`draw_hold`、`release`。
- `attack` 继续保留，作为无蓄力/自动战斗兼容；`release` 可以接回 `idle` 或 `attack`。

### 6.3 动画规格

| 动画 | 时长 | 循环 | 要求 |
|---|---:|---|---|
| `draw` | 0.35–0.45 s | 否 | 从待机到满弓；右手稳定握把，左臂拉弦，弓身逐渐张开 |
| `draw_hold` | 可循环，或 0.5 s 静帧 | 是/静帧 | 满弓保持；左手指向弓弦/箭，右臂稳定，不抖成“抽搐” |
| `release` | 0.18–0.25 s | 否 | 松弦放箭，弓弦回弹，接回 `idle` 或 `attack` |
| `attack` | 保留现有 | 否 | 无蓄力/自动战斗兼容；可继续作为释放动作 |

- **根节点无位移**；只做上半身/手臂/手指（若有）和弓弦/箭的骨骼或形变。
- 弓的握持：**右手握把，左手拉弦**；弓身竖直、弓背朝前（+Z）、弓弦朝后（−Z），不能横拿/反拿；箭杆沿 +Z。
- 拉弓过程中弓弦要有可见形变或分段位移；没有弓弦骨骼时，用网格/顶点形变实现，不要只转手臂。
- 持弓手臂不得穿过头盔、胸甲、盾牌；箭杆不得从身体中间穿出。
- LOD1 必须包含同一套 `draw/draw_hold/release`，动作时长和命中/释放时机与 LOD0 一致；面数按现有 LOD1 预算。

### 6.4 验收图

| 文件 | 内容 |
|---|---|
| `renders/animations/bow_draw_00.png` | 0% 蓄力，3/4 近景 |
| `renders/animations/bow_draw_50.png` | 50% 蓄力，3/4 近景 |
| `renders/animations/bow_draw_100.png` | 100% 满弓，3/4 近景 |
| `renders/animations/bow_release.png` | 释放帧，能看出弓弦回弹/箭离弦 |

- README 写每段时长、循环、骨骼/网格变化、弓弦/箭的处理方式。
- 如果弓弦没有独立骨骼，写清用哪个顶点组/形变键实现，方便主开发排查。

### 6.5 代码接入说明

主开发会在 `_start_bow_charge()` 播 `draw`，蓄力中播 `draw_hold`，`_release_bow_charge()` 播 `release` / `attack`。Sol 不改代码、不改状态机；只交 GLB、LOD1、渲染和 README。

## 7. SOL-GS-05 Boss 攻击与技能动作补全（P0/P1）

### 7.1 现状与目标

5 个 Boss 的普通攻击和技能动作大多是通用 clip，和实际机制（冲锋/震地/毒瘴/箭雨/炮轰/召唤）不完全对应，玩家看不清 Boss 要出什么招。本任务为每个 Boss 补齐**对应机制**的动作：保留现有 `attack` / `skill_a` / `skill_b` 兼容名，同时新增语义化 clip。

- **P0：** 每个 Boss 的普通攻击 + 冲锋/震地等核心前摇，先让玩家看出“要出招”。
- **P1：** 毒瘴、箭雨、炮轰、召唤等完整机制动作，12/05 交齐。

### 7.2 每个 Boss 的 clip 清单

| Boss | 文件 | 保留兼容 | 新增/重做语义化 clip |
|---|---|---|---|
| 柳龙光 | `assets/glb/bosses/boss_warlord_feng.glb` | `attack` / `skill_a` / `skill_b` | `attack`（毒刃挥斩）、`charge_windup`、`charge_run`、`poison_cast`、`summon` |
| 柳七 | `assets/glb/bosses/boss_strategist_liu.glb` | `attack` / `skill_a` / `skill_b` | `attack`（弓射）、`volley_windup`、`volley_release`、`summon` |
| 铁牛 | `assets/glb/bosses/boss_brute_tieniu.glb` | `attack` / `skill_a` / `skill_b` | `attack`（重械横扫）、`charge_windup`、`charge_run`、`slam_windup`、`slam_impact` |
| 刘香 | `assets/glb/bosses/boss_liu_xiang.glb` | `attack` / `skill_a` / `skill_b` | `attack`（长刀/火铳）、`charge_windup`、`charge_run`、`cannon_windup`、`cannon_fire`、`summon` |
| 何兆龙 | `assets/glb/bosses/boss_he_zhaolong.glb` | `attack` / `skill_a` / `skill_b` | `attack`（长柄重械）、`charge_windup`、`charge_run`、`slam_windup`、`slam_impact` |

> 每个 Boss 都交 LOD0 + `_lod1`；新增 clip 不得删除或改名现有 `attack` / `skill_a` / `skill_b`。`attack` 可以重做内容，但名字必须保留。

### 7.3 前摇与命中帧

动作时长必须与现有前摇对齐；命中帧写进 README，主开发按前摇播放。

| 机制 | 目标前摇 | 语义 clip | 默认命中帧 | 说明 |
|---|---:|---|---:|---|
| 毒瘴 | 0.80 s | `poison_cast` | 0.48 s | 起手蓄毒、命中时毒雾/毒刃到峰值 |
| 炮击 | 0.85 s | `cannon_fire` | 0.55 s | 抬铳/点火、命中时炮口火光最大 |
| 震地 | 0.65 s | `slam_impact` | 0.32 s | 重械抬起、命中时砸地 |
| 箭雨 | 0.85 s | `volley_release` | 0.55 s | 拉弓/仰射、命中时箭群离弦 |
| 冲锋 | 0.85 s | `charge_windup` | 0.85 s 结束 | `charge_run` 接在后面；位移/碰撞由代码负责 |
| 召唤 | 按现有召唤前摇 | `summon` | README 登记 | 起手/命中帧必须可读 |

- `charge_windup` 只做身体前倾、腿部蓄力、武器后收；**根节点无位移**。`charge_run` 只做跑步循环/身体前倾，位移由代码推。
- 远程类必须有明确的拉弓/抬铳动作；重械类要有重量感：慢起手、重心下沉、命中后有短暂停顿。
- 普通攻击要有清楚的**起手 / 命中 / 收招**三段，不能一帧挥完。
- 不要所有 Boss 共用同一套挥砍；柳龙光的毒刃、柳七的弓射、铁牛/何兆龙的重械、刘香的长刀/火铳要能一眼区分。

### 7.4 LOD 与兼容

- 每个 Boss 交 LOD0 + LOD1，动作名、时长、命中帧一致；LOD1 面数按现有 Boss 预算。
- 保留 `attack` / `skill_a` / `skill_b`；新增 clip 不得破坏现有状态机。
- 如果某个机制动作与现有 clip 冲突，优先保留旧名，新增语义化 clip 做别名内容，不要删旧 clip。
- 不导出灯光、相机、碰撞体；根节点无位移。

### 7.5 验收

| 文件 | 内容 |
|---|---|
| `renders/animations/boss_warlord_feng_contact_sheet.png` | 柳龙光 4–6 帧：attack + 毒瘴/冲锋/召唤 |
| `renders/animations/boss_strategist_liu_contact_sheet.png` | 柳七 4–6 帧：attack + 箭雨/召唤 |
| `renders/animations/boss_brute_tieniu_contact_sheet.png` | 铁牛 4–6 帧：attack + 冲锋/震地 |
| `renders/animations/boss_liu_xiang_contact_sheet.png` | 刘香 4–6 帧：attack + 冲锋/炮击/召唤 |
| `renders/animations/boss_he_zhaolong_contact_sheet.png` | 何兆龙 4–6 帧：attack + 冲锋/震地 |

- 每张 contact sheet 标注动作名、命中帧、时长；命中帧必须能单独读出。
- README 用表格列：Boss、动画名、时长、循环、命中帧、根位移=0、LOD 面数。
- 检查每个 Boss 的普通攻击不和别的 Boss 完全同形；重械/远程/毒刃的轮廓要不同。

### 7.6 代码接入说明

主开发会在 `BossUnit` 按 `mechanics` 播放语义化 clip；冲锋位移、命中判定、技能结算仍由代码负责。Sol 不改代码、不改 Boss 数值；只交 GLB、LOD1、contact sheet 和 README。

## 8. SOL-GS-06 苗刀握持/刃口方向复核（P0）

### 8.1 现状与目标

用户反馈“苗刀又拿反了”。ART-014 已有一版苗刀，但需要 Sol 复核并修正。本任务不是重做整套角色，而是检查握持、刃口方向、刀尖朝向、双手握点和穿插，必要时交修正版。

### 8.2 检查范围

| 文件 | 检查动作 |
|---|---|
| `assets/glb/units/hero_with_miaodao.glb` | `idle`、`walk`、`run`、`attack_1`、`attack_2`、`attack_3` |
| `assets/glb/units/hero_with_miaodao_lod1.glb` | 同动作，LOD1 不得出现反手/穿模 |

逐项检查：

- **刃口方向：** 单刃苗刀的刃口朝外/朝前，刀背朝身体；不能刃口朝内贴着手臂。
- **刀尖朝向：** 待机与攻击时刀尖朝 +Z 前方或斜前，不得朝后、朝下拖地。
- **双手握点：** 双手都握在刀柄上，不握刀刃/护手；前后手间距合理，能看出双手发力。
- **穿插：** 刀身不得穿过身体、头盔、下肢、披风；攻击 1/2/3 的挥砍路径不得从身体中间穿出。
- **参考：** 以 ART-014 的握刀参考为准；不要改成日本刀、骑枪或双手大剑。

### 8.3 交付物

| 文件 | 内容 |
|---|---|
| `renders/animations/miaodao_idle_front.png` | 待机正面 |
| `renders/animations/miaodao_idle_side.png` | 待机侧面，能看清刃口/刀背 |
| `renders/animations/miaodao_idle_three_quarter.png` | 待机 3/4 |
| `renders/animations/miaodao_attack_1_hit.png` | attack_1 命中帧 |
| `renders/animations/miaodao_attack_2_hit.png` | attack_2 命中帧 |
| `renders/animations/miaodao_attack_3_hit.png` | attack_3 命中帧 |

- 如果当前版本方向正确：在 README 明确写“**复核通过**”，并附上以上 6 张图；不要求重交 GLB。
- 如果错误：交修正后的 `hero_with_miaodao.glb` 与 `hero_with_miaodao_lod1.glb`（交付目录内同路径），并在 README 写清改了哪些顶点组/骨骼/动画、改了哪些帧。
- 不要求重做整套角色；只修握持、刃口、刀尖、穿插相关问题。

### 8.4 验收标准

- [ ] 正面/侧面/3/4 待机图中，刃口朝外/朝前、刀背朝身体，刀尖朝 +Z。
- [ ] 双手都握在刀柄，不握刀刃/护手。
- [ ] attack_1/2/3 命中帧无刀身穿身体、头盔、下肢。
- [ ] LOD1 与 LOD0 握持方向一致，无新增穿模。
- [ ] README 明确写“复核通过”或“已修正 + 改动清单”。
- [ ] 不覆盖项目 `assets/` 原文件；只放交付目录，由主开发合并。

### 8.5 代码接入说明

主开发负责把修正版合并进项目 `assets/`；Sol 不改代码、不改动画状态机。若复核通过，主开发只需确认现有资源；若修正，主开发替换同路径 GLB + LOD1 并跑现有动作测试。

## 9. SOL-GS-07 长枪动作检查与优化（P0/P1）

### 9.1 现状与目标

英雄长枪/长枪兵的攻击动作仍有一部分借用苗刀/盾刀 clip，枪尖没有稳定向前扎出的重量。用户要求 Sol 检查并优化。**英雄长枪 P0，长枪兵/精锐 P1**；先保证英雄三段可读，再补小兵前刺。

### 9.2 检查文件与动作

| 文件 | 必须检查的动作 |
|---|---|
| `assets/glb/units/hero_with_spear.glb` / `_lod1` | `idle`、`walk`、`run`、`attack`、`attack_1`、`attack_2`、`attack_3`、`hit`、`dash` |
| `assets/glb/units/militia_spear.glb` / `_lod1` | 同上 |
| `assets/glb/units/soldier_spear.glb` / `_lod1` | 同上 |
| `assets/glb/units/unit_spear.glb` / `_lod1` | 同上 |

- 逐段检查是否直接复用苗刀/盾刀 clip；如果是，必须替换成长枪动作或在 README 说明复用原因。
- 检查枪尖、枪杆、握点方向；枪尖必须朝前，枪杆不得反装，握点不得在枪头。
- 检查枪杆/枪尖是否穿过身体、头盔、手臂；LOD1 不得出现相反方向或穿模。

### 9.3 英雄长枪三段

英雄长枪至少要有清晰的三段：

| 段 | 动作 | 要求 |
|---|---|---|
| `attack_1` | **突刺** | 枪尖沿 +Z 刺出，身体前送，后手收枪；不能像大刀横挥 |
| `attack_2` | **横扫/拨挡** | 枪杆横向拨开/扫击，幅度小于刀斩，枪尖仍可读 |
| `attack_3` | **回身突刺** | 转身蓄力后向 +Z 刺出，作为连击收尾，动作幅度大于 attack_1 |

- 如果现有 `attack_1/2/3` 不足，重做这三段；**保留 `attack` 兼容**，不要删除旧名。
- 根节点无位移；突刺的命中帧写进 README，主开发按命中帧结算。
- 枪尖在命中帧必须指向 +Z 或斜前，不能朝后、朝下拖地。
- 三段之间要有节奏差：突刺快、拨挡中速、回身突刺有蓄力；不能三段同一套动作换皮。

### 9.4 长枪兵/精锐长枪兵

- 至少要有稳定的**前刺 `attack`**：枪尖沿 +Z 刺出，枪杆不弯、不横挥。
- 枪尖、枪杆、握点不能反，不能穿过身体；盾牌/手臂不得挡住枪杆。
- LOD1 必须同动作、同方向；面数按现有预算。
- 小兵不需要英雄三段连击，但 `attack` 必须能看出“刺”而不是“砍”。

### 9.5 验收

| 文件 | 内容 |
|---|---|
| `renders/animations/hero_spear_combo_contact_sheet.png` | 英雄长枪 3 段 contact sheet：突刺/拨挡/回身突刺，标命中帧 |
| `renders/animations/militia_spear_attack.png` | 长枪兵攻击帧 |
| `renders/animations/soldier_spear_attack.png` | 精锐长枪兵攻击帧 |

- README 写：动画名、时长、命中帧、是否复用旧 clip、改了哪些段。
- 英雄三段必须能一眼区分“刺/拨/回身刺”，不能都像横挥。
- 检查 LOD1 同动作、同枪尖方向。

### 9.6 代码接入说明

主开发会把英雄 `attack_1/2/3` 映射到三段连击；小兵继续用 `attack`。Sol 不改代码、不改连击逻辑；只交 GLB、LOD1、contact sheet 和 README。

## 10. SOL-GS-08 盾刀第二段改为盾击（P0）

### 10.1 现状与目标

盾刀三段连击目前都是刀斩，用户要求其中一段替换为盾击，突出“左手藤牌”的辨识度。本任务把 **`attack_2`** 改为盾牌前顶/盾击，保留 `attack_1` / `attack_3` 刀斩与 `attack` 兼容。

### 10.2 文件与动作

| 文件 | 说明 |
|---|---|
| `assets/glb/units/hero.glb` | 更新盾刀主模型；放交付目录内，不直接改项目 `assets/` |
| `assets/glb/units/hero_lod1.glb` | 同动作 LOD1；面数按现有预算 |

- `attack_1`：保留刀斩。
- `attack_2`：改为**盾牌前顶/盾击**。
- `attack_3`：保留刀斩收尾。
- `attack`：兼容无变化，不影响自动战斗/旧调用。

### 10.3 盾击动作要求

- 起手收刀、左肩前送、藤牌正面向前撞出；命中帧盾面朝 **+Z**。
- 手臂不要穿过盾牌；盾牌不得反手、反装、穿身体。
- 命中后有明显停顿/回弹，再接 `attack_3` 刀斩收尾。
- 根节点无位移；位移/击退由代码负责。
- 盾击的命中帧、时长、是否有击退/硬直建议写进 README；主开发会在连击第二段接盾击判定。
- 盾击要有“顶出去”的重量，不是把刀斩换成盾牌贴图；左肩、躯干、盾面要同时前送。

### 10.4 验收

| 文件 | 内容 |
|---|---|
| `renders/animations/hero_shield_bash_attack_2_front.png` | 正面 4 帧：起手/盾面接触/回弹/收势 |
| `renders/animations/hero_shield_bash_attack_2_three_quarter.png` | 3/4 4 帧：同上 |

- 4 帧必须能读出：起手收刀 → 盾面接触 → 回弹 → 收势。
- 正面与 3/4 都要检查：盾面朝 +Z、手臂不穿盾、没有反手/反装。
- README 写：`attack_2` 时长、命中帧、击退/硬直建议、是否保留旧 `attack_2` 的兼容处理。

### 10.5 代码接入说明

主开发会把连击第二段命中改为盾击效果；`attack_1/3` 仍是刀斩。Sol 不改代码、不改连击判定；只交 `hero.glb`、`hero_lod1.glb`、4 帧 contact sheet 和 README。

## 11. 交付结构与文件清单

交付目录固定为：

```text
deliver_SOL_GROUND_SKILLS_20261204/
├─ .gdignore                                  ← 必须是空文件
├─ README_delivery.md
├─ assets/
│  ├─ glb/fort/ground/
│  │  ├─ ground_road_a.glb / _b / _c
│  │  ├─ ground_road_a_lod1.glb / _b / _c
│  │  ├─ ground_shoulder_a.glb / _b / _c
│  │  ├─ ground_shoulder_a_lod1.glb / _b / _c
│  │  ├─ ground_grass_a.glb / _b / _c
│  │  └─ ground_grass_a_lod1.glb / _b / _c
│  ├─ glb/units/
│  │  ├─ hero.glb / hero_lod1.glb                         ← 盾刀，attack_2 盾击
│  │  ├─ hero_with_bow.glb / hero_with_bow_lod1.glb
│  │  ├─ hero_with_spear.glb / hero_with_spear_lod1.glb
│  │  ├─ militia_spear.glb / militia_spear_lod1.glb
│  │  ├─ soldier_spear.glb / soldier_spear_lod1.glb
│  │  ├─ unit_spear.glb / unit_spear_lod1.glb
│  │  └─ hero_with_miaodao.glb / hero_with_miaodao_lod1.glb   ← 仅复核修正时交
│  ├─ glb/bosses/
│  │  ├─ boss_warlord_feng.glb / _lod1.glb
│  │  ├─ boss_strategist_liu.glb / _lod1.glb
│  │  ├─ boss_brute_tieniu.glb / _lod1.glb
│  │  ├─ boss_liu_xiang.glb / _lod1.glb
│  │  └─ boss_he_zhaolong.glb / _lod1.glb
│  ├─ glb/vfx/
│  │  ├─ vfx_skill_whirlwind.glb / _lod1.glb
│  │  ├─ vfx_skill_spear_dash.glb / _lod1.glb
│  │  ├─ vfx_skill_arrow_rain.glb / _lod1.glb
│  │  ├─ vfx_skill_thunder_crash.glb / _lod1.glb
│  │  └─ vfx_skill_five_thunder.glb / _lod1.glb
│  └─ ui/icons/skills/
│     ├─ skill_sword.png / skill_sword_64.png
│     ├─ skill_spear.png / skill_spear_64.png
│     ├─ skill_bow.png / skill_bow_64.png
│     ├─ skill_firelance.png / skill_firelance_64.png
│     └─ skill_miaodao.png / skill_miaodao_64.png
├─ art_source/
│  ├─ blend_files/                             ← 地面 tile、5 套 VFX、弓/Boss/苗刀/长枪/盾刀
│  ├─ blender_scripts/                         ← 生成/检查脚本
│  ├─ concepts/                                ← tile 布局、图标候选、VFX 形态图
│  └─ prompts/
│     └─ skill_icons_prompts.md
├─ renders/
│  ├─ ground/
│  │  ├─ ground_tile_sheet.png
│  │  ├─ ground_top_ortho.png
│  │  ├─ ground_three_quarter.png
│  │  ├─ ground_composite_top.png
│  │  ├─ ground_composite_three_quarter.png
│  │  ├─ ground_seam_closeup.png
│  │  ├─ ground_night_three_quarter.png
│  │  ├─ ground_dusk_three_quarter.png
│  │  └─ ground_collision_height.png
│  ├─ icons/
│  │  ├─ skill_icons_sheet.png
│  │  └─ skill_icons_48px_check.png
│  ├─ vfx/
│  │  ├─ vfx_skill_whirlwind_start.png / _hit.png / _end.png
│  │  ├─ vfx_skill_spear_dash_start.png / _hit.png / _end.png
│  │  ├─ vfx_skill_arrow_rain_start.png / _hit.png / _end.png
│  │  ├─ vfx_skill_thunder_crash_start.png / _hit.png / _end.png
│  │  ├─ vfx_skill_five_thunder_start.png / _hit.png / _end.png
│  │  ├─ vfx_skill_contact_sheet.png
│  │  └─ vfx_skill_night_check.png
│  └─ animations/
│     ├─ bow_draw_00.png / bow_draw_50.png / bow_draw_100.png / bow_release.png
│     ├─ boss_warlord_feng_contact_sheet.png
│     ├─ boss_strategist_liu_contact_sheet.png
│     ├─ boss_brute_tieniu_contact_sheet.png
│     ├─ boss_liu_xiang_contact_sheet.png
│     ├─ boss_he_zhaolong_contact_sheet.png
│     ├─ miaodao_idle_front.png / _side.png / _three_quarter.png
│     ├─ miaodao_attack_1_hit.png / _2_hit.png / _3_hit.png
│     ├─ hero_spear_combo_contact_sheet.png
│     ├─ militia_spear_attack.png
│     ├─ soldier_spear_attack.png
│     ├─ hero_shield_bash_attack_2_front.png
│     └─ hero_shield_bash_attack_2_three_quarter.png
├─ asset_manifest.csv
└─ validation.txt
```

### 9.1 目录说明

| 路径 | 内容 | 注意 |
|---|---|---|
| `.gdignore` | 空文件 | 必须存在；防止 Godot 扫描交付副本产生重复 UID |
| `README_delivery.md` | 交付说明 | 已做/未做、已知偏差、返修建议、复现命令、验收图路径 |
| `assets/glb/fort/ground/` | 9 个唯一 tile + 9 个 LOD1 | 8×8 m；命名见 3.3 |
| `assets/glb/units/` | 盾刀、弓、长枪英雄/小兵、苗刀复核/修正版 | 同路径替换只限交付目录 |
| `assets/glb/bosses/` | 5 个 Boss LOD0 + LOD1 | 保留旧动作名，新增语义化 clip |
| `assets/glb/vfx/` | 5 套 VFX 的 LOD0 + LOD1 | 动画名统一 `play` |
| `assets/ui/icons/skills/` | 5 张 256 + 5 张 64 | 透明底、文件名逐字一致 |
| `art_source/` | Blender、脚本、概念图、提示词 | 源文件必须能复现交付 |
| `renders/ground/` | 地面 tile、拼合、夜景、接缝、碰撞图 | 见 3.9 |
| `renders/icons/` | 图标 sheet、48px 检查 | 见 4.5 |
| `renders/vfx/` | 每套 3 帧、contact sheet、夜景检查 | 见 5.7 |
| `renders/animations/` | 弓、Boss、苗刀、长枪三段/小兵前刺、盾击 4 帧 | 见 6.4 / 7.5 / 8.3 / 9.5 / 10.4 |
| `asset_manifest.csv` | 资产清单 | 列顺序见 11.3 |
| `validation.txt` | 验证记录 | Godot 4.7.2 隔离工程结果 |

### 9.2 `README_delivery.md` 必写

1. 任务号：`SOL-GS-01`～`SOL-GS-08`，以及本批实际交付日期。
2. **已做 / 未做**：逐项列出 9 个 tile、5 图标、5 特效、弓 3 段动作、5 个 Boss clip、长枪动作、盾击、苗刀复核状态；未做项写原因和计划。
3. 文件清单：逐个列出 GLB/PNG，标明新建或替换；本批不得直接覆盖项目现有文件。
4. 每个资产的包围盒（x/y/z）、三角面、材质数、动画名、动画时长、LOD 档位。
5. 地面每个 tile 的 AABB、三角面、材质数、LOD0/LOD1 面数、接缝检查结果。
6. 图标 256/64 尺寸、透明底、生成轮次、最终采用哪张候选、48px 检查结果。
7. VFX 原点、+Z 朝向、包围盒、时间轴（起手/命中/收尾）、发光登记、LOD1 面数占比。
8. **弓：** `draw` / `draw_hold` / `release` 的时长、循环、骨骼/形变方式、弓弦/箭处理。
9. **Boss：** 每个 Boss 的动画名、时长、循环、命中帧、根位移=0、LOD 面数；旧 `attack` / `skill_a` / `skill_b` 是否保留。
10. **长枪：** `attack_1/2/3` 三段名称、时长、命中帧、是否复用旧 clip；小兵 `attack` 的前刺方向与改动。
11. **盾击：** `attack_2` 时长、命中帧、击退/硬直建议；`attack_1/3` 与 `attack` 是否保留。
12. **苗刀：** “复核通过”或“已修正 + 改动清单”（顶点组/骨骼/动画/帧）。
13. **已知偏差 / 返修建议**：与概念图、旧 v2 地面、现有 `vfx_five_thunder.glb`、ART-014 苗刀的差异。
14. **复现命令**：`blender --background --python art_source/blender_scripts/...`。
15. **每项验收图路径**：逐条列出 `renders/...` 文件。
16. Godot 4.7.2 隔离工程加载结果，以及 `validation.txt` 路径。

### 9.3 `asset_manifest.csv`

列顺序固定：

```csv
task_id,game_path,source_file,tris,materials,animations,durations,loop,hit_frames,root_motion,bounds_x,bounds_y,bounds_z,lod,notes
```

- `task_id` 填 `SOL-GS-01`～`SOL-GS-08`。
- `game_path` 写目标游戏路径，如 `assets/glb/units/hero_with_spear.glb`。
- `source_file` 写 Blender/脚本/生成记录路径。
- `tris` 填三角面；`materials` 填材质数；`animations` 填动画名（地面填 `—`）。
- `durations` 填每段动画时长；`loop` 填“是/否”；`hit_frames` 填命中帧；`root_motion` 必须填 `0`。
- 同一 GLB 多段动画（如 `attack_1;attack_2;attack_3`）用 `;` 分隔，`durations/loop/hit_frames` 按同顺序一一对应。
- `bounds_x/y/z` 填尺寸；`lod` 填 `LOD0` 或 `LOD1`；`notes` 写接缝、发光、复核结果、改动说明等。
- 每一行都必须能对应到一个实际文件；不得只写汇总行。

### 9.4 `validation.txt`

必须包含：

- Godot 4.7.2 隔离工程路径、加载命令、**场景数、失败数**。
- 每个 GLB 的 AABB、三角面、材质数、动画名、LOD 档位。
- 地面：9 个 tile 的接缝检查（≤0.02 m）、可走区 >0.3 m 凸起检查、LOD1 偏移检查。
- 图标：10 张尺寸、alpha、白边、48px 剪影检查。
- VFX：10 个 GLB 的 LOD1 面数占比、`play` 动画、原点/朝向、夜景 1280×720 检查。
- 弓：`draw/draw_hold/release` 能否播放、时长、根位移=0、LOD1 是否同动作。
- Boss：5 个 Boss 的旧动作是否保留、新 clip 是否播放、命中帧与根位移检查。
- 长枪：4 套单位动作是否齐全；英雄 `attack_1/2/3` 是否三段可读；小兵 `attack` 是否前刺；枪尖方向、穿模、根位移=0、LOD1 同动作。
- 盾击：`hero.glb` 的 `attack_2` 是否盾击、盾面是否朝 +Z、手臂是否穿盾；`attack_1/3` 与 `attack` 是否保留。
- 苗刀：复核通过或修正版替换后，6 张复核图与动作测试结果。
- 失败项必须写“未通过 + 原因 + 计划修复时间”，不得只写“通过”。

## 12. 验收、禁止与时间

### 10.1 Godot 4.7.2 隔离验证

Sol 必须新建一个**隔离验证工程**，不要在主工程里改场景或代码：

1. 复制交付的 GLB/PNG 到隔离项目，保留原文件名。
2. 用 Godot 4.7.2 导入，确认所有 GLB 能加载、无材质丢失、无动画丢失。
3. 记录**场景数、失败数**；每个 GLB 逐个检查单材质、顶点色、动画名、AABB、原点、三角面。
4. 地面按 8 m 网格摆一组 4×4 tile，检查接缝 ≤0.02 m、无 >0.3 m 可走凸起、LOD1 无偏移。
5. 图标放入 TextureRect，检查 256/64 透明底、无白边、48px 可读。
6. VFX 放入 1280×720 夜景视角，检查不遮 HUD、不遮角色头脚、不刺眼、命中帧可读。
7. 弓：依次播放 `draw` → `draw_hold` → `release`，检查弓弦/箭、握持方向、根位移=0。
8. Boss：逐个播放旧 `attack` / `skill_a` / `skill_b` 与新增 clip，检查命中帧、根位移=0、LOD1 同动作。
9. 长枪：播放 4 套单位的 `idle/walk/run/attack/attack_1/attack_2/attack_3/hit/dash`，检查英雄三段、小兵前刺、枪尖方向、穿模、根位移=0、LOD1 同动作。
10. 盾击：播放 `hero.glb` 的 `attack_1/2/3`，检查 `attack_2` 盾面朝 +Z、手臂不穿盾、`attack_1/3` 与 `attack` 保留。
11. 苗刀：播放 `idle/walk/run/attack_1/2/3`，检查刃口、刀尖、双手握点、穿模。
12. 把命令、截图路径、通过/失败项写入 `validation.txt`。

### 10.2 验收硬门槛

- **地面：** 拼接无 >0.02 m 缝隙、无 >0.3 m 可走凸起；9 个 tile LOD0/LOD1 面数达标；夜景/黄昏图不发黑；冲锋通道无挡视线装饰。
- **图标：** 256/64 两档齐全；48px 下能分辨 5 个技能；透明底、无文字、无发光溢出。
- **特效：** LOD0/LOD1 齐全；LOD1 ≤40% LOD0；1280×720 夜景下不遮 UI、不糊成一片、命中帧可读。
- **弓：** `draw` 0.35–0.45 s、`release` 0.18–0.25 s；`draw_hold` 可循环/静帧；右手握把、左手拉弦；根位移=0；LOD1 同动作。
- **Boss：** 5 个 Boss 的 `attack` / `skill_a` / `skill_b` 保留；新增语义化 clip 可播放；前摇/命中帧对齐；根位移=0；每个 Boss 的普通攻击不同形。
- **长枪：** 4 套单位动作齐全；英雄 `attack_1/2/3` 分别为突刺/拨挡/回身突刺；小兵 `attack` 为前刺；枪尖沿 +Z、枪杆/握点不反、不穿身体；命中帧写 README；根位移=0；LOD1 同动作。
- **盾击：** `attack_2` 盾面命中帧朝 +Z、手臂不穿盾、无穿模/反手；`attack_1/3` 刀斩与 `attack` 保留；时长/命中帧/击退建议写 README。
- **苗刀：** 刃口朝外/朝前、刀尖朝 +Z、双手握柄、无穿模；README 写“复核通过”或改动清单。
- **文件：** 所有文件能被 Godot 4.7.2 直接加载，材质/顶点色正确；`README_delivery.md`、`asset_manifest.csv`、`validation.txt` 齐全。
- **交付：** 目录固定 `deliver_SOL_GROUND_SKILLS_20261204/`，含空 `.gdignore`；不直接覆盖项目现有文件。

### 10.3 禁止项

- **禁止改项目 `assets/`、`scripts/`、`content/`、`scenes/`、UI、JSON、`project.godot` 或构建产物。**
- 禁止用计划、文字说明、概念图代替 GLB/PNG 交付。
- 禁止把旧地面整体放大充数；禁止用贴图伪装地面细节。
- 禁止地面透明混合、贴图、法线贴图；地面只用顶点色。
- 禁止长枪继续直接复用苗刀/盾刀 clip 充数；必须改枪尖、枪杆、握点和突刺方向。
- 禁止盾击只做“刀斩 + 盾牌贴图”；必须有左肩前送、盾面朝 +Z、命中回弹。
- 禁止第三方 IP、网络图片、商业游戏素材、无授权纹理、文字、Logo、水印。
- 禁止日式家纹、哥特花纹、写实 PBR、照片贴图、粒子贴图、屏幕后处理。
- 禁止斜面、圆柱、圆锥、平滑倒角、任意角度多边形、锥形肢体。
- 禁止纯白大色块、彩虹渐变、蓝紫霓虹、过度发光。
- 禁止覆盖现有 `battlefield_ground_v2.glb`、`vfx_five_thunder.glb` 或其他项目文件。
- 禁止把“同路径替换”理解成直接改项目 `assets/`；只在交付目录内放同名文件。

### 10.4 时间与冻结

| 时间 | 要求 |
|---|---|
| 12/04 中午前 | 第一版：5 图标（256+64）、弓 `draw/draw_hold/release`、Boss 普通攻击 clip、苗刀复核图、盾击 `attack_2`、英雄长枪三段 |
| 12/05 | 交齐：地面 9 tile + LOD1、Boss 机制动作、5 套技能特效、小兵/精锐长枪前刺；全部返修；18:00 冻结 |
| 12/05–12/06 | 主开发接入、Godot 4.7.2 验收、比赛打包 |
| 12/06 | 只接受阻塞性修复，不再接新需求 |

> 如果时间不足，按第 1.1 节顺序取舍先后：图标 → 弓 → Boss 普通攻击 → Boss 机制动作 → 长枪英雄/盾击 → 苗刀复核 → 地面 → 技能特效；小兵长枪可在 12/05 交。所有任务仍在范围内，只能调整顺序，不能删项。

## 13. 直接粘贴给 Sol 的开场指令

```text
你是 Sol（GPT-6.2）。先完整读 docs/handoff/sol_ground_skills_vfx.md，再读 docs/contracts/asset_contract.md、docs/handoff/astra_voxel_assets.md 第 1 章与 3E.1、docs/handoff/sol_playtest_v1_3_art_tasks.md 第 2.3 节。
本轮做 SOL-GS-01～SOL-GS-08，不改代码、JSON、UI；只交模型、贴图、渲染和验证记录。
先回接单确认：图标、地面 tile、弓 3 段、5 个 Boss clip、长枪、盾击、苗刀复核清单；再出概念图。
12/04 中午前交第一版：5 图标 256+64、弓 draw/draw_hold/release、Boss 普通攻击、苗刀复核、盾击 attack_2、英雄长枪三段。
12/05 交齐地面 9 tile+LOD1、Boss 机制动作、5 套技能特效、小兵/精锐长枪前刺；18:00 冻结；12/06 只做阻塞性修复。
地面 8m tile 接缝≤0.02m；图标 48px 可辨；VFX LOD1≤40%；长枪枪尖 +Z、盾面 +Z。
所有文件名、动画名、时长、命中帧、原点、LOD 后缀按文档逐字执行；交付目录含空 .gdignore。
完成后按第 11 章交 README_delivery.md、asset_manifest.csv、validation.txt；不得用计划代替资产。
```

## 附录 A：用户原始发言（2026-12-03 / 12-04）

1. **原话：** 还有，让城墙升级兑现耐久收益，升级后加血量。把五款 Boss 预警特效资产接进战斗，并核对命中边缘，确保命中范围和特效范围一致。
   **处理：** 城墙耐久收益/五款 Boss 预警已接入；命中边缘已统一并测试。

2. **原话：** 弓箭的纯蓄力干了吗
   **处理：** 弓纯蓄力已实现；蓄力动画仍是临时慢放 attack，正式 draw/hold/release 已列为 `SOL-GS-04`。

3. **原话：** 随着蓄力时长增加伤害，2秒到顶。
   **处理：** 2 秒封顶已实现；伤害随蓄力时长增加。

4. **原话：** 给我打包出来安卓/dora/windows三个可游玩包吧
   **处理：** 三平台包已生成。

5. **原话：** Android调用我的mumu尝试
   **处理：** MuMu 实测过。

6. **原话：** 另外我强调游戏名称叫建城成不成
   **处理：** 游戏名已改为「建城成不成」。

7. **原话：** 安卓端相当卡顿，做一下优化
   **处理：** 安卓性能优化已做；仍需要真实设备复测。

8. **原话：** 添加自动检测配置改画质的功能，画质简单分为低中高
   **处理：** 低中高自动检测已做；仍需要真实设备复测。

9. **原话：** 继续优化，还是很卡
   **处理：** 继续优化已做；仍需要真实设备复测。

10. **原话：** 看一下要求列表，这玩意什么时候交来着？
    **处理：** 截止 2026-12-06 23:59（北京时间），已写入文档。

11. **原话：** 三章节选择的第一关的选项位置错误。兵营每次点击后不要重置窗口位置。建造防御塔后没有模型显示。所有字体扩大两号。英雄弓箭拿反了。弓箭没有蓄力动画。友军背对敌人攻击。敌人的血条变成竖条了，应该是横条。地面场景也需要优化变得更加精细。永昌武库里军事和英雄两个界面内部的文字显示不全且有遮挡。升级塔后点击产能建筑不返回俯视角。敌人的城门仇恨太高了，遇到离得很近的敌人应该优先打敌人，比如友军的小兵。敌人的血条和顶栏重叠了，弹出的各类窗口则和血条重叠了。所有等级城墙血量减为原来的三分之一。城墙被攻击的屏幕抖动削减。苗刀又拿反了。英雄技能都没有做对应图标。英雄技能也没有对应的特效。右键要和shift一样都可以用来闪避。boss的攻击动作和范围复用英雄的。防御塔的建材升级也能加城墙血量，这点要在升级说明里加上。地面场景、技能图标和特效先给我写个文档放在给sol的文档里再干其他的。
    **处理：** 绝大多数已修复；地面精细化为 `SOL-GS-01`；技能图标为 `SOL-GS-02`；技能特效为 `SOL-GS-03`；技能图标/特效资产未到位前代码有回退；苗刀已更新 ART-014，仍需 Sol 复核（`SOL-GS-06`）；长枪/盾击已列为 `SOL-GS-07/08`。

12. **原话：** 干完给sol的文档告诉我再干剩下的，给sol的文档里多要求点
    **处理：** 文档已扩到地面/图标/特效/弓/Boss/长枪/盾击/苗刀任务。

13. **原话：** 我是说给sol多布置点任务，比如弓箭蓄力动作，boss的对应攻击动作
    **处理：** 已新增弓蓄力动作与 Boss 对应攻击动作任务（`SOL-GS-04` / `SOL-GS-05`）。

14. **原话：** sol文档里添加工作：长枪动作检查并优化，盾刀其中的一段动作替换为盾击
    **处理：** 已新增长枪动作优化（`SOL-GS-07`）与盾刀第二段盾击（`SOL-GS-08`）。

15. **原话：** 你确定都完成了？注意敌人也有背对着攻击的问题
    **处理：** 敌人背对根因是角色 LOD1 朝向与 LOD0 相反；已在 `VoxelModel` 翻转并加测试。

16. **原话：** 再检查一遍都修好了吗？记得把我的发言都塞进文档，另外武器朝向错误修好了吗？
    **处理：** 武器朝向前后已用渲染检查；弓已改为竖直握持，苗刀使用 ART-014；仍需 Sol 最终复核。

17. **原话：** 继续完成新sol文档内容
    **处理：** SOL-GS-01～08 的资产、源文件、验收图与接入说明汇总在 [Sol 交付包](../../deliver_SOL_GROUND_SKILLS_20261204/README_delivery.md)。

18. **原话：** 确定苗刀和弓箭的朝向正确
    **处理：** 交付版近远景朝向实测一致。苗刀刀尖和刃口朝斜前方，弓弦在握把后，箭向 Godot +Z 飞出。接入时需核对主工程旧的 LOD1 旋转补偿。

19. **原话：** 地面场景细化做了吗
    **处理：** 首版 9 个 8 m 地块、9 个 LOD1 和 110 格摆位表已交付，隔离项目的拼接检查已通过。主工程的地面替换由主开发接入。

20. **原话：** 细化地面，现在的有点粗糙，记得把我的这几句发言也记入对应的发言记录文档
    **处理：** SOL-GS-01 已替换交付包中的 18 个地块文件，细化车辙、湿土、路肩和水缘，打散草地重复花纹。Godot 隔离工程的混合远近景拼接复测已通过。更新规格、面数和预览见 [交付说明](../../deliver_SOL_GROUND_SKILLS_20261204/README_delivery.md)。

21. **原话：** 检查所有五种武器动作并优化
    **处理：** 盾刀、苗刀、长枪、弓箭和火铳分别复查了待机、移动、闪避、普攻和各自的技能动作。交付十个近远景 GLB，含火铳托铳、开火与轻后坐。动作时间轴、穿模抽检和主工程接入方式见 [交付说明](../../deliver_SOL_GROUND_SKILLS_20261204/README_delivery.md#五种武器动作复核)。

22. **原话：** 行，现在接入sol做完的那部分资产
    **处理：** 已接入 Sol 首批交付：110 格模块化地面、5 枚技能图标、5 套技能特效、弓 `draw/draw_hold/release`、Boss 机制动作、长枪三段与苗刀复核。提交 `0eedb72`。

23. **原话：** sol又完成了一些资产，一并接入
    **处理：** 已重新同步交付目录并覆盖主工程资产：10 个英雄近远景 GLB、5 个 Boss GLB、三档长枪兵、地面 18 个文件。新版模型已内嵌武器，接入时移除外接武器节点避免双武器；英雄/Boss 的 LOD1 不再套用旧的 180° 翻转。提交 `0eedb72` / `ae966b6`。

24. **原话：** 最近几次我的发言计入文档了吗
    **处理：** 已补录第 22～24 条；本附录 1～24 条均已收录。
