# 体素美术任务书 —— 交给 GPT-6.2 Astra

> **适用任务：** `TASK-ART-003` 城池重做（本轮重点） + `TASK-ART-002` 角色与防御（继续执行）
> **版本：** 2026-11-23 重写版。**本文件取代此前所有版本**；旧版里的低模事故说明、民居要求、瀑布、P1 旧建筑表、§16/§17/§18 已全部合并或删除，以本文为准。
> **配套文件：** `docs/contracts/asset_contract.md`（路径、坐标、预算的冻结契约）、`art_source/asset_manifest.csv`
> **对接人：** 项目主开发。Astra 只交付资产与生成脚本，不改代码。
> **最重要的一句话：** 本任务的"完成"= **交付文件**（概念图、.glb、.blend、脚本、渲染图、README）。只交方案、计划、文字描述、"建议这样做"，一律视为**未完成**。

---

## 目录

0. 先读这一页
1. 硬规则（所有资产通用，违反即退回）
2. 工作流程：先出概念图，再照图建模（必须执行）
3. 城池重做 `TASK-ART-003`（本轮重点）
4. 角色、敌人与防御 `TASK-ART-002`（继续执行）
5. 交付结构、manifest 与 README
6. 总验收清单
7. 时间表
8. 不要做的事
9. 可直接粘贴给 Astra 的开场指令
附录 A. 现有资产状态与弃用清单

---

## 0. 先读这一页

### 0.1 你要做什么

1. **城池重做（本轮重点）**：玩家进入 3D 城池备战时，要一眼看出"这是一座明代浙南海防城堡"，并且**不看文字就能认出每座建筑是干什么的**。城内**不再有民居**，只有有功能的建筑和少量地标建筑。
2. **角色线继续**：英雄、四种友军（各三档甲胄）、敌人、Boss、塔、城墙/城门的精修与动画，要求见第 4 章。

### 0.2 本轮的四条决定（用户已确认，不要再讨论）

1. **城内取消民居。** 不做 `house_*`，已有的 `house_a/b/c.glb` 停止维护。原因：民居没有玩法功能，只会稀释识别度、增加开发量。城里每一座建筑都要"点了有用"或者"是地标"。
2. **城池下方（镜头近侧）必须靠河**：河岸、石桥、农渔大院的栈桥要做成正式模型，城不能漂在草地上。

> **用户原话（2026-11-23）：** “城池的下面要靠河。”  
> 以玩家进入 3D 城池时的镜头为准，屏幕下方/南侧、靠镜头的一边必须是河；不能是草地或空地。河岸、石桥、农渔大院栈桥要做成正式模型，城不能漂在草地上。
3. **先用你自带的图片生成能力出概念图，再照着概念图建模。** 不允许跳过概念图，也不允许出完概念图后自由发挥偏离它。
4. **农田与渔港合并成一个大院**（`farm_fishery.glb`），一个产业一个模型，不再分开做。

### 0.3 读法

- 第 1 章是硬规则，每条都会被脚本或人工检查。
- 第 2 章是工作流程，每一步都有"产物"和"完成标准"，按顺序做。
- 第 3 章是城池的全部规格：布局坐标、逐个建筑的尺寸/部件/配色/提示词。**不要只看表格标题，每个建筑小节都要读完。**
- 遇到本文没写清楚的地方：**自己做一个合理决定，写进 `README_delivery.md` 的"自行决定事项"，然后继续做。** 不要停下来等回复，也不要因此只交一半。

---

## 1. 硬规则（所有资产通用）

### 1.1 体素硬定义

本项目的"体素 / 像素风 3D"不是"低多边形风格"，而是：

1. 所有可见几何由**轴对齐长方体/方块**组成；每个面的法线只能是 ±X、±Y、±Z。
2. 允许不同尺寸的方块拼接；**不允许**任意角度三角面、斜屋面、斜面、倒角、圆柱、圆锥、球体、平滑曲面。
3. 屋顶、拱桥、屋脊起翘、旗面褶皱、圆形粮囤，一律用**阶梯方块**近似。
4. 人物手臂、腿、武器、盾牌也必须是方块/长方体；禁止锥形肢体、圆角肩甲。
5. 平直着色（flat shading），颜色来自色板/顶点色；禁止平滑着色、渐变贴图、PBR 金属反射、法线贴图。
6. 正常 3D 渲染；禁止用降分辨率、马赛克、像素化后处理冒充体素。
7. 精致度来自**方块布局、配色、体素细节**，不是来自加面数或曲面。

**自动判废：** 生成脚本里出现 `bevel`、`subdivision`、`primitive_cylinder_add`、`primitive_uv_sphere_add`、`primitive_cone_add`、任意角度旋转面、`tessellate_polygon` 等，直接判不合格。

### 1.2 体素粒度（同类必须一致）

| 类别 | 方块边长 |
|---|---|
| 角色、武器 | 0.10–0.14 m（同一角色内统一） |
| 建筑、城墙、塔、桥、河岸 | **0.25 m** |
| 地形块 | 1 m |

### 1.3 冻结色板（16 色，不得增减）

```text
石灰 #B9B3A4   深石 #7A7468   青灰瓦 #4F5A5E   木褐 #6B4B32
深木 #3F2C1E   土黄 #A98A5B   田绿 #5C6B3C     暗绿 #37452A
旗红 #A23A2F   锈铁 #6E6A63   皮甲 #8A6A46     布米 #C9BE9E
水青 #3E5F6B   金   #C9A24A   墨黑 #24211D     肤   #D8B48C
```

- 只能用这 16 色。概念图可以略有偏色，**建模时一律吸附到最近的色板色**。
- 灯笼、窗光、炉火可以用"金 #C9A24A + 自发光"，必须在 README 的"自发光登记"里列出（见 §5.3）。

### 1.4 技术规格

| 项目 | 规定 |
|---|---|
| 软件 | Blender 4.2 LTS 或更新；脚本可 `blender --background --python` 无头复现 |
| 单位 | 1 Blender Unit = 1 m；导出前 Apply All Transforms（Scale = 1,1,1） |
| 原点 | 角色：脚底中心 (0,0,0)；建筑/塔/桥/河岸：**底面中心**；武器：握把中心 |
| 朝向 | **Godot 正面 +Z；Blender 建模时正面朝 −Y**。所有建筑都按"门/正立面朝 +Z"建模，摆放朝向由主开发在代码里旋转 |
| 网格 | 合并为单一 Mesh；禁止每体素一个 Object；禁止 Ngons；三角面外法线；贪婪合并（greedy meshing）去掉内部面 |
| 材质 | 每个资产 1 个材质；顶点色或 256×256 调色板贴图（最近邻、无 mipmap） |
| 材质参数 | 仅基础色 + 粗糙度 0.85–1.0；禁止金属度、法线贴图；禁止透明混合（旗面可 Alpha Clip 0.5） |
| 导出内容 | 不导出灯光、相机、世界环境、碰撞体、参考图对象、空物体 |
| 动画 | 30 FPS；名称严格见 §4.4；不烘焙根位移；**静态资产（建筑、河岸、桥）不得含动画和脚本** |
| 命名 | `^[a-z0-9_]+\.glb$`；LOD 后缀 `_lod1`；禁止空格、中文、大写、版本号后缀 |

### 1.5 预算

| 类别 | LOD0 三角面 | LOD1 三角面 | 文件大小 |
|---|---|---|---|
| 英雄 | ≤ 1200 | ≤ 250 | ≤ 1.5 MB |
| 普通单位（精英档） | ≤ 800 | ≤ 200 | ≤ 1 MB |
| 普通单位（士兵档） | ≤ 600 | ≤ 160 | ≤ 1 MB |
| 普通单位（民兵档） | ≤ 450 | ≤ 120 | ≤ 1 MB |
| Boss | ≤ 2500 | ≤ 400 | ≤ 2 MB |
| 塔 | ≤ 1600 | ≤ 300 | ≤ 1 MB |
| 城墙段 | ≤ 900 | ≤ 200 | ≤ 1 MB |
| **功能建筑**（兵营、铁匠铺、市集、粮仓、伐木场、望楼） | **≤ 1400** | ≤ 300 | ≤ 1 MB |
| **农渔大院**（农田 + 渔港合并） | **≤ 1800** | ≤ 350 | ≤ 1.2 MB |
| **宗祠、城门楼** | **≤ 2000** | ≤ 400 | ≤ 1.5 MB |
| **河岸段** | **≤ 600** | — | ≤ 0.5 MB |
| **石桥** | **≤ 1200** | ≤ 250 | ≤ 1 MB |
| 道具 | ≤ 500 | ≤ 100 | ≤ 0.5 MB |

整包 ≤ 80 MB。

### 1.6 风格锁（概念图与模型都必须遵守）

**一句话风格：** 明代浙南海防城堡的体素沙盘——青瓦、粉墙或木板墙、木构梁柱、石砌城墙，全部由轴对齐方块拼成，像一套精致的积木微缩模型，黄昏暖光。

| 维度 | 必须 | 禁止 |
|---|---|---|
| 地域与年代 | 明代、浙江温州沿海：青灰瓦、白粉墙/木板墙、木柱、悬山或硬山顶、石砌城墙、木构门楼 | **任何日式元素**（天守阁、鸟居、唐破风、日式城郭——敌方是倭寇，我方的城绝不能像日本城）、清式黄琉璃瓦、韩式、西式、泛奇幻城堡 |
| 体素风 | 自有风格，0.25 m 方块分级，细节来自方块布局 | **模仿 Minecraft**（草方块、方块表面像素纹理、MC 物件）、2D 像素画、等距插画 |
| 比例 | 写实比例：层高约 3 m，门高 2–2.4 m | Q 版夸张比例、超高塔楼 |
| 文字 | 匾额、招牌、幌子、营旗**全部留空**（纯色块）；文字由引擎 Label3D 叠加 | 模型或概念图上出现任何汉字、字母、Logo |
| 人物 | 概念图不画人；需要比例参照时只放一根 1.8 m 高的灰色方块柱 | 写实人物、可识别人物 |
| 光照（概念图） | 黄昏：暖色主光从右上方约 40° 俯角打下，冷蓝补光 | 正午平光、全黑夜景、电影级体积光 |

---

## 2. 工作流程：先出概念图，再照图建模

> 适用于：**第 3 章所有城池资产（必须）**；第 4 章里"重做"的资产（甲胄三档、Boss，必须）；"精修"资产可只做 C2。

### 2.1 六个步骤

```text
C0 风格板 → C1 全城鸟瞰 → C2 单体设定图 → C3 体素白模 → C4 上色与细节 → C5 对照验收
```

每一步都有**产物**和**完成标准**。前一步没达到完成标准，不进入下一步。

#### C0 · 风格板（全项目 1 张，最先做）

1. **调用你的图片生成工具**出图。提示词 = §2.3 固定风格前缀 + C0 主体描述 + §2.3 固定负面约束。
2. 画面内容：深灰纯色背景上并排放 1 座宗祠、1 段石城墙（带垛口）、1 座两层城门楼、1 棵树、1 根 1.8 m 灰色比例柱。
3. 按 §2.4 自检表逐条检查；不通过就修改提示词重出，**最多 5 轮**。
4. 产物：`art_source/concepts/00_style_board.png`；每一轮的提示词和未通过原因写进 `art_source/concepts/prompts.md`。
5. **完成标准**：§2.4 全部通过。5 轮仍不通过：选最接近的一张，在 `prompts.md` 写清剩余问题，**继续往下做**，建模时按本文规则纠正。
6. 之后所有概念图都以这张风格板为参照：如果工具支持参考图输入，就把它作为参考图；不支持就在提示词主体里描述它的特征（瓦色、墙色、阶梯级数）。**中途不得换风格。**

#### C1 · 全城鸟瞰（1–2 张）

1. 视角**与游戏默认备战镜头一致**：镜头位于城池的 +X、−Z 一角上空（游戏坐标约 (34, 34, −75)），看向城中心 (0, 2, −36)，FOV 约 42°。
   - 在这个视角里：**河在画面近处（下方偏右）**，城门和城墙在**画面远处（上方偏左）**，+X 一侧的建筑（市集、伐木场、铁匠铺）离镜头更近、出现在画面左下。
2. 按 §3.2 的布局图画出全部建筑、街道、广场、河、桥、农渔大院。
3. 用途：检查①每座功能建筑在这个视角下有**独特剪影**；②近镜头一角的建筑没有挡住后面的建筑；③整城疏密合理、没有大片空地。
4. 产物：`art_source/concepts/01_city_overview.png`。
5. **完成标准**：§2.4 通过 + 能在图上指出 §3.2 列出的每一座建筑。如果你发现 §3.2 的布局有问题（遮挡、太挤），**可以微调 ±2 m 或改朝向**，写进 README 的"自行决定事项"。

#### C2 · 单体设定图（每个资产 1 张）

1. 一张图包含：**3/4 视角主图（占一半画面）+ 正视 + 侧视 + 顶视**，深灰纯色背景，旁边放 1.8 m 灰色比例柱。
2. 主体描述直接用第 3 章每个建筑小节里给出的"概念图主体描述"，不要自己改写成更短的版本。
3. 设定图要能直接数出：开间数、层数、屋顶阶梯级数、门窗位置、地标部件位置。
4. 产物：`art_source/concepts/<asset_id>.png`。
5. **完成标准**：§2.4 通过 + 该建筑小节里的"地标部件"在图上清楚可见。

#### C3 · 体素白模

1. 在 Blender 里把 C2 设定图作为 Reference Image 分别放到正视、侧视、顶视三个视图。
2. 打开 0.25 m 网格吸附，按设定图摆方块；**这一步只用 3 个灰度**（浅、中、深），先确认剪影与比例。
3. 渲染一张"60 m 灰度剪影测试图"（正交或长焦，俯角 45°，只有灰度）：只看剪影，要能认出这是哪座建筑。
4. 产物：`renders/gray/<asset_id>.png`。
5. **完成标准**：剪影能认出；尺寸与该建筑小节的规格误差 ≤ 5%；参考图对象已从导出集合中排除。

#### C4 · 上色与细节

1. 只从 §1.3 色板取色；按该建筑小节的"配色分配"上色。**识别色只用在指定的点题部位，面积 ≤ 10%。**
2. 细节全部用方块做：窗棂（凹进 1 格）、门钉/门簪（凸出 1 格）、瓦垄（隔行凸起 1 格）、屋脊两端阶梯起翘（2–3 级）、灯笼（0.5 m 方块）、匾额/招牌（留空色块）。
3. 合并网格、贪婪合并，满足 §1.5 预算；运行 `validate_voxel_style.py`（§5.4）。
4. **完成标准**：预算达标、体素校验通过、没有任何文字。

#### C5 · 对照验收

1. 每个资产交一张"概念图 | 渲染图"左右并排的对照图：`renders/compare/<asset_id>.png`。渲染图用与概念图相同的视角。
2. 形体、比例、主次配色应一致。为满足体素规则做的简化（例如把斜屋面改成 4 级阶梯）要在 README 里逐条写明。
3. 全部建筑完成后，按 C1 的相机参数渲染一张整城图：`renders/city_hero_camera.png`，和一张 60 m 灰度整城图：`renders/city_strategy_60m_gray.png`。

### 2.2 概念图的地位

- 概念图是**造型方向参考**，不是贴图来源：**不进游戏包，不得投影或贴到模型上**。
- 概念图里不可避免会有斜面、曲线：建模时一律按 §1.1 转成阶梯方块。概念图与本文规则冲突时，**以本文规则为准**。
- 如果你当前环境**没有图片生成能力**：不要跳过、不要用文字描述代替。在 README 首行写"图片生成不可用"，并停在 C0 等待主开发处理。

### 2.3 提示词模板（每张图都必须带上前缀和负面约束）

图片生成用英文提示词。**每张图 = 固定风格前缀 + 主体描述 + 固定负面约束**，只替换中间的主体描述。

**固定风格前缀：**

```text
Voxel diorama built entirely from axis-aligned cubes and rectangular blocks.
Stepped-block roofs, stepped-block arches and stepped roof-ridge ends; no slopes, no curves, no bevels.
Flat shading with large solid color areas. Strictly limited palette:
stone grey #B9B3A4, dark stone #7A7468, blue-grey roof tile #4F5A5E, wood brown #6B4B32,
dark wood #3F2C1E, earth yellow #A98A5B, field green #5C6B3C, dark green #37452A,
banner red #A23A2F, rust iron #6E6A63, leather #8A6A46, cloth beige #C9BE9E,
water teal #3E5F6B, gold #C9A24A, ink black #24211D, skin #D8B48C.
Ming dynasty coastal Zhejiang (Wenzhou) fortress town architecture:
blue-grey tile roofs, white plaster or wooden plank walls, timber columns, stone city walls.
Realistic proportions. Warm dusk key light from the upper right, soft cool blue fill light.
Clean miniature tabletop model look.
```

**固定负面约束：**

```text
Avoid: smooth slopes, curved roofs, upturned curved eaves, low-poly faceted surfaces, bevels,
cylinders, spheres, gradients, noisy or photographic textures, metallic reflections,
Japanese castle, torii gate, Japanese architecture, Qing dynasty yellow glazed tiles,
Korean architecture, European castle, fantasy castle, Minecraft style, grass block texture,
pixel textures on cube faces, 2D pixel art, isometric illustration,
any text, letters, Chinese characters, logos, watermarks, people, characters, animals.
```

**C0 主体描述：**

```text
Subject: a style sheet on a plain dark grey background. Side by side, evenly spaced:
one ancestral hall with double stepped eaves, one 8 m section of stone city wall with crenellations,
one two-storey timber gatehouse on a stone base, one tree with a blocky canopy,
and a plain 1.8 m tall grey block for scale.
```

**C1 主体描述：**

```text
Subject: elevated three-quarter view looking from the south-east corner toward the north-west,
35 degree downward angle, of a small walled fortress town with no ordinary houses.
In the foreground a river runs across the image with stone stepped embankments,
a stone stepped-arch bridge on the central axis, on the far side a walled farm-and-fishery compound
with square rice paddies, straw stacks, a net rack and a wooden jetty reaching into the river,
and a lumber yard with crossed log stacks on the near side by the water.
A central main street runs from the bridge, around a double-eaved ancestral hall,
through a small square with a well, to a two-storey gatehouse in the stone wall in the distance.
A cross street passes through the square: on one side a market with striped awnings and a tall blank banner,
on the other side a granary with a round stepped grain bin.
Near the city wall: a long barracks with a training yard and a very tall flag pole on one side,
a blacksmith with a thick chimney and a glowing forge on the other side,
and a tall wooden watchtower next to the gate. Four defensive towers stand along the wall.
```

各建筑的 C2 主体描述见第 3 章每个小节。

### 2.4 概念图自检表（每张图都要逐条过）

- [ ] 屋顶、拱、屋脊能看出是**阶梯方块**，没有光滑斜面、曲线、起翘弧线
- [ ] 大面积纯色块，没有渐变、噪点、写实材质、金属反光
- [ ] 一眼是**明代中国江南/浙南**，没有日式、清式、韩式、西式、奇幻元素
- [ ] 不像 Minecraft：没有草方块，方块表面没有像素纹理
- [ ] 画面里**没有任何文字**，匾额/招牌/旗面是空白色块
- [ ] 没有人物和动物（最多一根灰色比例柱）
- [ ] 地标部件清楚可见；把图缩到 64 px 宽也能认出是什么建筑
- [ ] 主色调接近 §1.3 色板
- [ ] 视角符合该步骤要求（C0 并排 / C1 鸟瞰 / C2 四视图）

---

## 3. 城池重做 `TASK-ART-003`

### 3.1 设计原则

1. **城里每座建筑都必须"点了有用"或"是地标"。** 不做民居、不做填充用的普通房子。空地用街道、广场、树、道具填。
2. **每座功能建筑有一个"地标部件"**：在 60 m 战略镜头的灰度图里也能认出的独特高点或轮廓（见各小节）。
3. **按功能分区，让布局本身讲道理**：军事靠城门（兵营、铁匠铺、望楼）；商贸在十字街口（市集、粮仓）；生产靠河（伐木场、农渔大院）；礼制在中轴（宗祠）。
4. **靠近镜头的一角要矮**：默认镜头在 +X、−Z 一角，所以那一侧的建筑（伐木场、市集）高度 ≤ 4 m，高建筑（望楼、营旗、宗祠）放在中轴和远处。
5. **识别色与 UI 一致**：每类建筑在游戏里有对应颜色的匾额色条和建筑灯，模型的点题部位使用同色系（见各小节"配色分配"）。

### 3.2 城池布局（游戏世界坐标，单位 m）

坐标系：+Z 指向城墙与城门（敌军方向），−Z 指向河与镜头；城墙在 z ≈ −20，两侧城墙在 x = ±32。下图为**俯视**，上方 = +Z，左方 = −X。

```text
              塔位1(-25,-16.2)  塔位2(-10,-16.2)  城门楼(0,-20)  塔位3(10,-16.2)  塔位4(25,-16.2)
  z=-20  ║══════════════════════════════ 北城墙 ══════════════════════════════════║
         ║                                ┃                                        ║
  z=-23  ║  ┌──────┐   ┌─ 校场 ─┐        ┃ 主  [望楼]                 ┌──────┐  ║
         ║  │ 兵营 │   │ 旗杆   │        ┃ 街  (6,-23.5)             │铁匠铺│  ║
  z=-27  ║  │(-20, │   │(-11,   │        ┃     4×4                   │(17,  │  ║
         ║  │-26.5)│   │-26.5)  │        ┃                           │-26.5)│  ║
  z=-31  ║  └──────┘   └────────┘        ┃                           └──────┘  ║
         ║━━━━━━━━━━━━━━━━━━━━━━━ 横街 z=-33 ━━ [广场 (0,-33) 井] ━━━━━━━━━━━━━━║
  z=-35  ║        ┌─ 粮仓 ─┐         ┃           ┃          ┌──── 市集 ────┐     ║
         ║        │(-16,   │         ┃ ┌───────┐ ┃          │ (15.5,-38.5) │     ║
  z=-39  ║        │-38.5)  │         ┃ │ 宗 祠 │ ┃          │   10×6       │     ║
         ║        └────────┘         ┃ │(0,-42)│ ┃          └──────────────┘     ║
  z=-43  ║┌── 农渔大院 ──┐           ┃ │ 12×9  │ ┃                ┌─ 伐木场 ─┐  ║
         ║│(-22,-45.5)  │           ┃ └───────┘ ┃                │(24.5,-45)│  ║
  z=-48  ║━━━━━━━━━━━━━━━━━━━━━━━━━━ 河街 z=-48 ━━━━━━━━━━━━━━━━━━━└──────────┘━━║
  z=-49.5  ▓▓▓▓▓▓▓▓▓ 北岸驳岸 ▓▓▓▓▓▓▓▓▓▓▓▓▓▓ ┃桥┃ ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
  z=-51    ~~~~~~~ ┃栈桥┃ ~~~~~~~~~~~~~~~~~~ ┃  ┃ ~~~~~~~~~~~~~~~~~~ 河 ~~~~~~~~~~~
  z=-53    ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~ 石桥(0,-53) ~~~~~~~~~~~~~~~~~~~~~~~~~~~
  z=-56.5  ▓▓▓▓▓▓▓▓▓ 南岸驳岸 ▓▓▓▓▓▓▓▓▓▓▓▓▓▓ ┃  ┃ ▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓▓
            −X ←                                                         → +X
                                                     （默认镜头在右下角外 (34,34,−75)）
```

#### 3.2.1 建筑落位总表（代码已按此表实现）

> **主开发已按本表改完代码（2026-11-23）：** `scripts/world/fort_builder.gd` 已删除民居与城内水渠，按本表落位；缺失的模型（兵营、市集、伐木场、农渔大院、驳岸、石桥）目前用带地标部件的方块占位，**你交付同路径 `.glb` 后会自动替换占位**。已有的宗祠、铁匠铺、粮仓、望楼模型已挪到新位置。点击点（`scripts/prep/city_prep.gd`）也已改为本表坐标。

| # | 建筑 | asset_id | 中心坐标 (x, z) | 模型尺寸 宽×高×深 | 世界中正面朝向 | 占地范围（约） | 可点击 |
|---|---|---|---|---|---|---|---|
| 1 | 城门楼 | `gate` | (0, −20) | 按现契约 | +Z（朝城外） | — | 是（城门/城墙） |
| 2 | 望楼 | `watchtower` | (6, −23.5) | 4 × 10 × 4 | −X（朝主街） | x 4…8，z −25.5…−21.5 | 否（地标） |
| 3 | 兵营 | `barracks` | (−20, −26.5) | 9 × 4.5 × 6 | +X（朝校场） | x −23…−17，z −31…−22 | 是 |
| 4 | 校场 + 营旗 | 含在 `barracks` 内或 `training_yard` | (−11, −26.5) | 7 × 7（旗杆 7 m） | — | x −14.5…−7.5 | 随兵营 |
| 5 | 铁匠铺 | `smithy` | (17, −26.5) | 7 × 5 × 6 | −X（朝主街） | x 14…20，z −30…−23 | 是 |
| 6 | 广场 + 井 | 现有 `well` 道具 | (0, −33) | 广场 10 × 6（地面由代码铺） | — | z −36…−30 | 否 |
| 7 | 粮仓 | `granary` | (−16, −38.5) | 7 × 5 × 6 | +Z（朝横街） | x −19.5…−12.5，z −41.5…−35.5 | 否（地标） |
| 8 | 市集 | `market_stall` | (15.5, −38.5) | 10 × 4 × 6 | +Z（朝横街） | x 10.5…20.5，z −41.5…−35.5 | 是 |
| 9 | 宗祠 | `city_hall` | (0, −42) | 12 × 7 × 9 | −Z（朝石桥） | x −6…6，z −46.5…−37.5 | 否（地标） |
| 10 | 伐木场 | `logging_camp` | (24.5, −45) | 8 × 3.5 × 6 | −Z（朝河） | x 20.5…28.5，z −48…−42 | 是 |
| 11 | 农渔大院（农田 + 渔港） | `farm_fishery` | (−22, −45.5)（陆上院落中心） | 12 × 3.5 × 7，栈桥再伸出 4 m | −Z（院门与栈桥朝河） | x −28…−16，z −49…−42；栈桥到 z −53 | 是（农田/渔港） |
| 12 | 北岸驳岸 | `riverbank` | 每段 8 m，中心 x = ±6.25、±14.25、±22.25、±30.25，z = −49.5 | 8 × 0.5 × 1 | −Z（朝水面） | 桥位 x −2.25…2.25 留空 | 否 |
| 13 | 南岸驳岸 | `riverbank`（同一模型） | 同上，z = −56.5 | 同上 | +Z（朝水面） | 同上 | 否 |
| 14 | 石桥 | `bridge` | (0, −53) | 4.5 × 1.6 × 8 | 长边沿 Z | z −57…−49 | 否 |
| 15 | 塔位 1–4 | `tower_*`（第 4 章） | (−25 / −10 / 10 / 25, −16.2) | 按现契约 | +Z | — | 是 |

说明：
- **街道、广场、河面由代码铺地面**，Astra 不做路面模型。主街：x = 0，宽 5 m，从城门到广场；广场南侧分成两条 3 m 宽的侧巷（x = ±8.5），绕过宗祠通到河街。横街：z = −33，宽 4 m。河街：z = −48，宽 3 m，从 x = −15.5 到 30（西段让给农渔大院）。
- 河面：z −56.5…−49.5，水面高度 y = 0.05（代码平面，色板水青）。驳岸顶面高度 y = 0.5。
- 可点击建筑的点击判定盒约 4.6 × 5 × 4.6 m，以中心坐标为准；模型可以比判定盒大，但**中心坐标处必须是建筑主体**（不能是空地或旗杆）。
- 允许你在 C1 阶段按实际观感微调 ±2 m 或改朝向，但必须写进 README 的"建议落位表"（格式同上表），主开发照表改代码。

#### 3.2.2 高度分级（防止遮挡、制造天际线）

| 档位 | 高度 | 建筑 | 位置 |
|---|---|---|---|
| 最高点 | 10 m | 望楼 | 城门旁，远离镜头 |
| 次高点 | 7 m | 宗祠屋脊、兵营营旗旗杆顶 | 中轴 / 远侧 |
| 中 | 5–6 m | 城墙、城门楼、铁匠铺烟囱顶、粮仓 | 远侧 / 中部 |
| 低 | ≤ 4 m | 市集、伐木场、农渔大院、驳岸、石桥 | **靠镜头一侧**，不得超过 4 m |

#### 3.2.3 60 m 剪影区分表（C3 灰度测试照此检查）

| 建筑 | 灰度剪影里靠什么认出来 |
|---|---|
| 望楼 | 全城最细最高的竖条，顶上一个方盒 |
| 宗祠 | 全城最宽的两层阶梯屋顶 |
| 兵营 | 长条矮屋 + 旁边一根很高的细旗杆 |
| 铁匠铺 | 方屋 + 一根粗短烟囱 |
| 市集 | 没有墙、只有多块并排的平顶布棚 + 一根竖幌杆 |
| 粮仓 | 方屋旁一个阶梯圆柱状粮囤 |
| 伐木场 | 井字交叉的原木堆 |
| 农渔大院 | 分格稻田 + 稻草垛 + 伸进水面的栈桥 + 竖网格晾网架 |
| 石桥 | 跨河的阶梯拱 |

两座建筑剪影相似 = 不合格，必须改地标部件。

### 3.3 逐个建筑规格

> 每个小节都包含：玩法用途、尺寸与原点、结构分解（部件清单）、地标部件、配色分配、自发光、预算、C2 概念图主体描述、单项验收。**建模时逐项对照，不要只看标题。**
> 部件尺寸以"宽 × 高 × 深"给出，单位 m，0.25 m 网格；局部坐标以模型底面中心为原点，正面朝 +Z。

---

#### 3.3.1 兵营 `assets/glb/fort/barracks.glb`（新建，P0）

- **玩法：** 点击后招募、扩编、精训士兵。开战后不能补兵——所以兵营要显得"兵源集中、纪律严明"。
- **尺寸：** 营房主体 9（宽）× 4.5（高）× 6（深）；含校场与旗杆的总占地 9（宽）× 7（高，旗杆顶）× 13（深），校场在营房正面（+Z）前方。如果合在一个模型里不便，可把校场与旗杆拆成 `training_yard.glb`（原点在校场中心），在 README 说明。
- **结构分解：**
  1. 台基：9.5 × 0.5 × 6.5，深石。
  2. 营房墙体：9 × 2.75 × 5.5，木板墙（木褐）+ 3 根外露立柱（深木，0.5 × 2.75 × 0.5）把正面分成 4 开间。
  3. 正门：居中开间，2 × 2.25，深木门板，门上空白匾额 2 × 0.5（布米底、深木边框）。
  4. 窗：其余 3 开间各 1 扇，1.25 × 0.75，凹进 1 格，墨黑。
  5. 屋顶：悬山顶，**4 级阶梯**，每级退 0.5 m、升 0.25 m；青灰瓦，瓦垄隔行凸起 1 格；屋檐两端各出挑 0.5 m。
  6. 校场（正面前方）：7 × 0.25 × 7 夯土地面（土黄），四角各一根 0.25 × 1 × 0.25 木桩。
  7. 营旗旗杆（**地标部件**）：0.25 × 7 × 0.25，深木；顶部 0.5 × 0.5 × 0.5 金色杆头；旗面 2.5 × 1.75（厚 0.25），**旗红**，空白无字，旗面用 3 级阶梯表现飘动。
  8. 兵器架 ×1：2 × 1.75 × 0.5，深木框，插 4 根长枪（0.25 × 1.75 × 0.25，枪头 1 格锈铁）。
  9. 战鼓 ×1：1 × 1 × 1 方块鼓身（旗红）+ 鼓架（深木）。
- **地标部件：** 7 m 营旗。旗杆顶必须高于营房屋脊至少 2.5 m。
- **配色分配：** 主色 木褐 / 深木；屋顶 青灰瓦；台基 深石；**识别色 旗红**（只用于营旗、鼓身、兵器架绑带）。
- **自发光：** 门两侧各 1 盏灯笼（0.5 m 方块，金），登记局部坐标。
- **预算：** ≤ 1400 三角面（含校场与旗杆）。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a Ming dynasty military barracks.
A long single-storey timber hall 9 m wide on a low stone base, four bays divided by dark timber
columns, a central door with a blank plaque above it, small recessed windows,
a four-step stepped blue-grey tile roof.
In front of it a square packed-earth training yard with corner posts, a weapon rack holding four spears,
a square war drum on a stand, and a very tall 7 m flag pole with a blank red banner.
Two small square lanterns beside the door. A plain 1.8 m grey block for scale.
```

- **单项验收：** 旗杆顶 ≥ 屋脊 + 2.5 m；旗面无字；灰度剪影能和铁匠铺、粮仓区分。

---

#### 3.3.2 铁匠铺 `assets/glb/fort/smithy.glb`（重做，P0）

- **玩法：** 点击后选择英雄主武器（腰刀、长枪、弓箭、火铳），本局锁定。
- **尺寸：** 7 × 5（含烟囱）× 6。
- **结构分解：**
  1. 台基：7 × 0.25 × 6，深石。
  2. 后半部分作坊：7 × 2.75 × 3，石砌墙（深石），有一扇小门。
  3. 前半部分工棚：7 × 2.75 × 3，**正面敞开**，4 根立柱（深木）撑屋顶。
  4. 屋顶：硬山顶，3 级阶梯；颜色比其他建筑更深（墨黑 + 青灰瓦隔行），表现烟熏。
  5. 炉膛：1.5 × 1.25 × 1.25，深石，正面开口 0.75 × 0.5（**自发光**）。
  6. 烟囱（**地标部件**）：1 × 2.5 × 1，从炉膛正上方穿出屋顶，顶端高 5 m；顶端两层收窄 1 格。
  7. 铁砧：0.75 × 0.75 × 0.5，锈铁，放在工棚中央的木墩上。
  8. 风箱：1 × 0.5 × 0.75，皮甲色，挨着炉膛。
  9. 炭堆：1 × 0.5 × 1，墨黑。
  10. 兵器陈列架：正面一侧，挂 1 把刀、1 杆枪、1 张弓、1 支火铳的简化方块剪影（对应四种主武器）。
- **地标部件：** 粗烟囱 + 炉口火光。
- **配色分配：** 主色 深石 / 墨黑；木构 深木；**识别色 金（炉火自发光）**，只用于炉口和烟囱顶内侧 1 格。
- **自发光：** 炉口（必须）、烟囱顶内侧（可选），登记局部坐标；主开发会在炉口放一盏橙色 OmniLight。
- **预算：** ≤ 1400。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a Ming dynasty blacksmith workshop.
The rear half is a small stone-walled room, the front half is an open-fronted timber shed
on four dark columns, under a dark smoke-stained three-step stepped tile roof.
Inside the shed: a square stone forge with a glowing orange opening, a thick square stone chimney
rising well above the roof, an iron anvil on a wooden block, a leather bellows, a pile of charcoal,
and a rack showing one sword, one spear, one bow and one matchlock gun as simple block silhouettes.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 烟囱是全建筑最高点；工棚正面敞开、能看到炉火；四种武器剪影都在。

---

#### 3.3.3 市集 `assets/glb/fort/market_stall.glb`（新建，P0）

- **玩法：** 产出黄金（用于战中改造与快速复活）。可升级、可设为主攻方案。
- **尺寸：** 10 × 4（含幌杆）× 6。**高度不得超过 4 m**（靠近镜头）。
- **结构分解：**
  1. 地面：10 × 0.25 × 6 石板（石灰），留 1 格缝分出 3 个摊位。
  2. 摊位 ×3：每个 3 × 2.5 × 3；4 根细立柱（0.25，深木）+ 平顶布棚（3.25 × 0.25 × 3.25）。**没有墙。**
  3. 布棚颜色：**布米与金交替条纹**（每条 0.5 m），三个摊位条纹方向一致。
  4. 柜台：每个摊位前一张 2.5 × 1 × 0.75 木台（木褐）。
  5. 货物：每个摊位放不同货——①坛子（0.5 方块，深石/土黄）×4；②布匹卷（0.5 × 0.5 × 1，旗红/布米/水青）×3；③箩筐（0.75 方块，土黄）×3 装货。
  6. 竖幌杆（**地标部件**）：0.25 × 4 × 0.25，深木，立在最外侧摊位旁；幌子 0.75 × 2 × 0.25 竖条，**金底空白**，下端 2 级阶梯表现垂坠。
  7. 货箱堆：摊位后侧 2 × 1 × 1，深木。
- **地标部件：** 条纹布棚 + 竖幌子。
- **配色分配：** 主色 布米 / 木褐；**识别色 金**（布棚条纹、幌子），条纹面积允许到 15%（本建筑例外）。
- **自发光：** 中间摊位棚下 1 盏灯笼，登记。
- **预算：** ≤ 1400。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a Ming dynasty open-air market, no walls.
Three market stalls side by side on stone paving, each with four thin timber posts and a flat cloth awning
in beige and gold stripes. Wooden counters in front. Different goods on each stall:
clay jars, rolls of red, beige and teal cloth, woven baskets. A stack of wooden crates behind.
A tall thin pole beside the stalls with a long vertical blank gold shop banner. Maximum height 4 m.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 无墙；高度 ≤ 4 m；三个摊位货物不同；幌子无字。

---

#### 3.3.4 粮仓 `assets/glb/fort/granary.glb`（精修，P1）

- **玩法：** 不可点击，是"储量有限"这一核心规则的视觉象征，放在横街西侧与市集对称。
- **尺寸：** 7 × 5 × 6。
- **结构分解：**
  1. 架空地板：7 × 0.75 × 6，下方 6 根 0.5 方块短柱，表现防潮。
  2. 仓房：4 × 2.5 × 5，木板墙（木褐），一扇小门 + 木梯（深木，5 级）。
  3. 仓房屋顶：悬山顶 3 级阶梯，青灰瓦。
  4. **圆形粮囤（地标部件）**：直径约 2.5 m、高 3 m，用**阶梯方块近似圆柱**（每层 8 边阶梯轮廓），土黄；顶部 3 级阶梯收成尖顶，稻草色（土黄 + 布米交替）。
  5. 粮袋堆：4 个 0.75 × 0.5 × 0.5，布米。
- **地标部件：** 阶梯圆粮囤。
- **配色分配：** 主色 木褐 / 土黄；**识别色 田绿**（只用于粮囤顶 1 圈草绳）。
- **自发光：** 无。
- **预算：** ≤ 1400。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a Ming dynasty granary.
A small timber storehouse raised on short square posts, a wooden ladder to its door,
a three-step stepped tile roof. Next to it a large round grain bin approximated with stepped blocks,
earth yellow walls and a stepped straw-colored conical top. A few grain sacks.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 粮囤轮廓由阶梯方块构成，不是圆柱体；架空地板可见。

---

#### 3.3.5 宗祠 `assets/glb/fort/city_hall.glb`（重做，P0）

- **玩法：** 不可点击，是全城礼制中心与中轴对景："过石桥 → 见宗祠"。
- **尺寸：** 12 × 7 × 9。
- **结构分解：**
  1. 台基：12.5 × 0.75 × 9.5，石灰；正面中间 3 级踏步（宽 4 m）。
  2. 前廊：正面 5 开间，6 根立柱（深木，0.5 × 3 × 0.5），廊深 1.5 m。
  3. 墙体：白粉墙（布米），下部 0.5 m 深石墙裙。
  4. 正门：中间开间 2.5 × 2.5，深木门板，**门钉 3 × 4 排**（凸出 1 格，金）。
  5. 匾额：门上方 3 × 0.75，墨黑底、金边框，**空白**（主开发叠加文字）。
  6. **重檐屋顶（地标部件）**：下檐 4 级阶梯、上檐 4 级阶梯，两檐之间 0.75 m 墙身；正脊两端各 3 级阶梯起翘；青灰瓦，瓦垄隔行凸起。屋脊顶点高 7 m。
  7. 一对石狮：门前两侧各 1，1 × 1.25 × 1.5，石灰，方块造型（底座 + 身体 + 头 3 段）。
  8. 灯笼 ×2：前廊两侧，挂在檐下。
- **地标部件：** 重檐阶梯屋顶，全城最宽、最庄重的屋顶。
- **配色分配：** 主色 布米 / 青灰瓦；柱与门 深木；**识别色 金**（门钉、匾额边框）。
- **自发光：** 2 盏灯笼，登记局部坐标。
- **预算：** ≤ 2000。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a Ming dynasty ancestral hall, 12 m wide.
A stone platform with three central steps, a front veranda of six dark timber columns,
white plaster walls with a dark stone base, a central dark wooden double door with rows of gold studs,
a blank black plaque with a gold frame above the door, two square lanterns under the eaves,
a pair of blocky stone lions in front. Double stepped eaves: lower and upper roofs each made of
four stepped levels of blue-grey tiles, with stepped raised ends on the main ridge.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 两层檐都清楚；匾额空白；石狮是方块造型；正面朝 +Z 建模。

---

#### 3.3.6 伐木场 `assets/glb/fort/logging_camp.glb`（新建，P1）

- **玩法：** 产出建材（用于修城、换塔）。可升级、可设为主攻方案。
- **尺寸：** 8 × 3.5 × 6。**高度不得超过 3.5 m**（最靠近镜头）。
- **结构分解：**
  1. 地面：8 × 0.25 × 6，土黄，散布 0.25 方块木屑（布米）。
  2. 单坡顶工棚：4 × 3 × 3，3 根立柱（深木）+ 后墙（木褐），屋顶**单坡 3 级阶梯**（高侧 3 m、低侧 2.25 m），木板顶（深木）。
  3. **井字原木堆（地标部件）**：3 × 3 × 3，原木为 0.5 × 0.5 × 3 长方体，每层转 90° 交叉，共 6 层；原木端面用"木褐外圈 + 土黄内芯"表现年轮（端面中心 1 格土黄）。
  4. 锯架：2 × 1 × 0.75，深木 X 形（用阶梯方块近似），上面架一根原木和一把方块大锯（锈铁）。
  5. 树桩 ×3：0.75 × 0.5 × 0.75，木褐，顶面中心 1 格土黄。
  6. 斧头：插在一个树桩上，锈铁斧头 + 深木柄。
  7. 河边原木排（可选）：模型 −Z 一侧 2 根原木平放在地面边缘，暗示从河里运木。
- **地标部件：** 井字交叉原木堆。
- **配色分配：** 主色 木褐 / 深木 / 土黄；**识别色 木褐**（原木端面）。
- **自发光：** 无。
- **预算：** ≤ 1400。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a Ming dynasty lumber yard, maximum height 3.5 m.
A small open timber shed with a single-pitch stepped plank roof, a large square log stack
with logs crossing at right angles layer by layer showing round log ends as square rings,
a sawhorse with a log and a big saw, three tree stumps, an axe stuck in a stump,
wood chips on packed earth. Two logs lying at the river edge.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 高度 ≤ 3.5 m；原木堆交叉层数 ≥ 5；与市集、农渔大院剪影不同。

---

#### 3.3.7 农渔大院（农田 + 渔港合并）`assets/glb/fort/farm_fishery.glb`（新建，P1）

- **玩法：** 游戏里"农田/渔港"是**一个**产业（产出食物，募兵与维持的根本），所以模型也做成**一个大院**：稻田、打谷场、农具棚、晾网架、栈桥、渔船都在同一个模型里，点一次就是这个产业。不要再拆成农田块 + 渔港两个资产，也不要再用 `field_patch.glb` 拼。
- **尺寸与原点（特别注意）：**
  - 陆上院落 12（宽，X）× 7（深，Z），最高点 ≤ 3.5 m。
  - 栈桥从院落朝河一侧再伸出 4 m，所以**模型总深 11 m**。
  - **原点 = 陆上院落的底面中心**，不是整个模型的包围盒中心。局部坐标：院落 z −3.5…3.5，栈桥 z 3.5…7.5。
  - 正面（院门 + 栈桥）朝 +Z 建模；代码在世界里旋转 180°，让栈桥朝河（世界 −Z）。
  - 世界落位：原点在 (−22, −45.5)；院落占 x −28…−16、z −49…−42；栈桥跨过北岸驳岸（驳岸顶 y = 0.5，局部 z 3.5…4.5），伸到河面上方到世界 z −53。
- **结构分解（局部坐标，0.25 m 网格）：**
  1. 院落地面：12 × 0.25 × 7，土黄。
  2. 院墙：0.75 m 高的夯土矮墙围一圈（土黄，墙顶隔 1 格深一层表现夯层）；**朝河一侧中间留 3 m 宽院门**，门两侧各一根 0.5 × 1.5 × 0.5 门柱（深木）。
  3. 稻田（左半院，x −6…0）：2 × 2 共 4 块水田，每块 2.25 × 2.25，田埂 0.25 宽、高出 1 格；田面水青，秧苗用每隔 0.75 m 一行的田绿条（凸 1 格）。
  4. 打谷场（右半院靠里，x 0.5…5.5，z −3.25…−0.25）：平整地面（土黄偏浅，用布米与土黄交替格）。
  5. **稻草垛 ×2（地标部件之一）**：每个 3 级阶梯堆（1.5 → 1.0 → 0.5 m 见方），土黄与布米交替，顶层 1 格土黄。
  6. 农具棚（右半院中部）：开敞单坡棚 4.25 × 2.5 × 1.5，3 根立柱（深木），木板顶 2 级阶梯；棚下放箩筐 ×3、竹篓 ×2（0.5 方块，土黄）、1 把锄头、1 架方块犁。
  7. **晾网架（地标部件之二）**：立在院门右侧，2 根 0.25 × 3 m 立柱 + 顶梁，挂网用 0.25 网格镂空（布米），网下端 2 级阶梯垂坠；顶梁两端挂 2 束水草（田绿）。
  8. 栈桥：3 × 0.25 × 4 木板（木褐，隔行留缝），面高 y = 0.75（略高于驳岸顶 0.5）；4 根桩（0.25 方块，深木）向下伸到 y = −0.5；末端 2 根系船桩。
  9. 渔船：1.25 × 0.5 × 3，停在栈桥右侧水面（局部 x ≈ 2.6、z ≈ 6），船身两端各收 1 格表现船形；船内 1 根桨、1 个鱼篓。
  10. 不得出现：任何带门窗的房屋、住宅、屋顶完整的小屋。棚子只能是**开敞的遮雨棚**。
- **地标部件：** 晾网架 + 伸进河面的栈桥 + 两个阶梯稻草垛。60 m 灰度图里要能看出"一块分格的田 + 一根伸进水里的栈桥"。
- **配色分配：** 主色 土黄 / 木褐；田面 水青；网 布米；**识别色 田绿**（秧苗行、网上水草），面积 ≤ 10%。
- **自发光：** 栈桥末端 1 盏灯笼（可选），登记局部坐标。
- **预算：** ≤ 1800 三角面（本资产比其他功能建筑大，单独放宽）；LOD1 ≤ 350；文件 ≤ 1.2 MB。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of one Ming dynasty farm-and-fishery compound on a river bank, 12 m wide.
A low rammed-earth boundary wall encloses the yard, with a 3 m wide opening on the river side
flanked by two wooden gate posts. Inside on the left: four square flooded rice paddies with raised
earth ridges and rows of green seedlings. Inside on the right: a threshing floor with two stepped
straw stacks, and an open single-pitch tool shed on wooden posts holding baskets, a hoe and a plough.
Beside the gate: a tall wooden rack with fishing nets hanging in a square grid pattern.
From the gate a wooden plank jetty on square piles extends 4 m out over flat teal water,
with a small blocky fishing boat moored beside it. No houses, no closed buildings. Maximum height 3.5 m.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 只有一个模型文件；原点在陆上院落底面中心；栈桥伸出 4 m 并跨过驳岸；院内没有房屋；最高 ≤ 3.5 m；稻田分格、稻草垛、晾网架、渔船都在。

---

#### 3.3.8 望楼 `assets/glb/fort/watchtower.glb`（精修，P1）

- **玩法：** 不可点击，全城最高点，传达"在警戒"。
- **尺寸：** 4 × 10 × 4。
- **结构分解：**
  1. 石基：4 × 1 × 4，深石。
  2. 木构框架：4 根角柱（0.5 × 7 × 0.5，深木）+ 每 2.5 m 一圈横梁 + 对角斜撑**用阶梯方块近似**。
  3. 梯子：一侧，0.75 宽，深木。
  4. 瞭望台：4.5 × 0.25 × 4.5 平台，四面栏杆（0.25 × 1 方块栏）。
  5. 顶棚：4 级阶梯四坡顶，青灰瓦，顶点高 10 m。
  6. 灯笼 ×1：挂在顶棚下（**自发光**）。
  7. 小三角旗（可选）：旗红，空白。
- **地标部件：** 全城最高的细竖条 + 顶部灯。
- **配色分配：** 主色 深木 / 深石；屋顶 青灰瓦；**识别色 无**（靠高度识别）。
- **自发光：** 顶部灯笼，登记。
- **预算：** ≤ 1400。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a tall Ming dynasty wooden watchtower, 10 m high.
A square stone base, four dark timber corner posts with horizontal beams every 2.5 m,
stepped-block diagonal braces, a ladder on one side, a lookout platform with block railings,
a four-sided stepped tile roof on top and one square lantern hanging under it.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 总高 10 m，比宗祠屋脊高 ≥ 2.5 m；斜撑是阶梯方块。

---

#### 3.3.9 城门楼 `assets/glb/fort/gate.glb`（精修，P1）

- **玩法：** 点击后选择城墙材质（一级土墙 / 二级木墙 / 三级石墙）。门扇可由代码独立隐藏（开门）。
- **保持不变：** 现契约的尺寸、原点、门扇独立对象/可隐藏的结构、与 `wall_*` 的咬合。
- **精修内容：**
  1. 门楼改为**两层**：下层 3 开间，上层 1 开间；两层都用 3–4 级阶梯屋顶，青灰瓦。
  2. 门洞上方空白门匾 3 × 0.75（墨黑底金边），**在 README 写明门匾中心的局部坐标**，主开发会在那里放 Label3D。
  3. 门扇门钉（凸 1 格，金），门洞内侧 1 盏灯（**自发光**）。
  4. 门楼两侧各 1 面小旗（旗红，空白）。
- **地标部件：** 两层门楼。
- **预算：** ≤ 2000。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a large three-quarter view
plus front, side and top views of a Ming dynasty city gatehouse on a thick stone wall base
with a square-topped gate opening. A two-storey timber gate tower: three bays below, one bay above,
each storey with a stepped blue-grey tile roof. A blank black plaque with gold frame above the gate,
heavy wooden gate doors with rows of gold studs, a warm light inside the gate passage,
two small blank red flags. A plain 1.8 m grey block for scale.
```

- **单项验收：** 门扇仍可独立隐藏；门匾坐标已登记；与三种城墙材质都能咬合无缝。

---

#### 3.3.10 驳岸 `assets/glb/fort/riverbank.glb`（新建，P0）

- **用途：** 让"城池下方靠河"成立。同一个模型用于北岸（朝 −Z）和南岸（转 180°）。
- **尺寸：** 8 × 0.5（地面以上）× 1；底部向下延伸到 y = −0.75（埋入水面以下，避免穿帮）。
- **结构分解：**
  1. 石砌墙面：条石错缝（每块 1 × 0.25，深石与石灰交错），面向水面一侧。
  2. 顶面压条：8 × 0.25 × 1，石灰。
  3. 下水台阶：每段在偏左位置做 1 处 3 级台阶（宽 1.5 m），台阶伸到水面。**同一模型重复使用时台阶会重复，可接受；或者另交一个无台阶版本 `riverbank_plain.glb`。**
  4. 水草：墙脚 2–3 簇 0.25 方块（暗绿），不得超过墙顶。
- **拼接：** 左右两端必须能无缝对接；把两段并排渲染一张图证明无缝。
- **预算：** ≤ 600。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a three-quarter view
plus front, side and top views of an 8 m long Ming dynasty stone river embankment segment,
staggered rectangular stone blocks in two greys, a flat capstone top, a short three-step stair
going down into flat teal water, a few small blocky water weeds at the foot.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 两段并排无缝；台阶伸到水面；墙顶 y = 0.5。

---

#### 3.3.11 石桥 `assets/glb/fort/bridge.glb`（新建，P0）

- **用途：** 中轴入口与视线焦点，连接南岸与城内主街。
- **尺寸：** 桥面宽 4.5 m（X），全长 8 m（Z），拱顶桥面高 1.6 m，两端桥面高 0.5 m（与驳岸顶齐平）。
- **结构分解：**
  1. 桥身：单孔拱，**拱洞用阶梯方块近似半圆**（至少 6 级），拱洞底到水面 y = −0.5。
  2. 桥面：两端 0.5 m 升到中间 1.6 m，用**阶梯台阶**（每级 0.25 m 高、0.5 m 深），石灰。
  3. 桥栏：两侧各一道，0.25 × 0.75 栏板，每 1.5 m 一根望柱（0.5 × 1 × 0.5，顶部收 1 格）。
  4. 桥头：两端各 1 对抱鼓石（0.5 × 0.75 × 1，阶梯近似）。
  5. 两端桥台与驳岸咬合：桥台宽 4.5 m，正好填住驳岸在 x −2.25…2.25 的留空。
- **地标部件：** 阶梯拱。
- **配色分配：** 石灰 / 深石；**识别色 无**。
- **自发光：** 桥头两端可各放 1 盏灯（可选），登记。
- **预算：** ≤ 1200。
- **C2 主体描述：**

```text
Subject: orthographic model sheet on a plain dark grey background: a three-quarter view
plus front, side and top views of a Ming dynasty single-arch stone bridge, 8 m long and 4.5 m wide.
The arch opening is a semicircle approximated with at least six stepped blocks,
the deck rises in small stone steps from both ends to the middle, block balustrades with square posts,
a pair of blocky drum stones at each end. Flat teal water underneath.
A plain 1.8 m grey block for scale.
```

- **单项验收：** 拱洞是阶梯方块；桥台与驳岸留空正好咬合；桥面最高 1.6 m。

---

### 3.4 道具（可选，P2）

城内空地靠道具填，**不靠房子填**。现有道具继续用：`well`、`cart`、`barricade`、`banner`、`tree_a/b`、`rock_a`（`field_patch` 不再用于城内，农田已并入农渔大院）。可新增：

| asset_id | 尺寸 | 说明 |
|---|---|---|
| `lantern_post` | 0.5 × 2.5 × 0.5 | 灯柱，顶部灯笼自发光；替换代码里的临时火把，沿主街每 5 m 一根 |
| `crate_stack` | 1.5 × 1.25 × 1 | 货箱堆，放市集、城门内侧 |
| `reed_patch` | 2 × 0.75 × 1 | 南岸芦苇，暗绿 / 田绿 |

### 3.5 城池单项交付清单与优先级

| 优先级 | 资产 | 新建/重做/精修 |
|---|---|---|
| C0 | 风格板 + 全城鸟瞰 | 概念 |
| P0 | `barracks`、`smithy`、`market_stall`、`city_hall`、`riverbank`、`bridge` | 新建 / 重做 |
| P1 | `logging_camp`、`farm_fishery`、`granary`、`watchtower`、`gate` | 新建 / 精修 |
| P2 | `lantern_post`、`crate_stack`、`reed_patch`、全部城池资产的 `_lod1` | 新建 |

时间不够时：**P0 六件必须做完**；P1 里优先 `logging_camp` 和 `farm_fishery`（它们是可点击的功能建筑，现在没有模型）。

---

## 4. 角色、敌人与防御 `TASK-ART-002`

### 4.1 视觉目标

- 风格：明代海防 + 体素；块面清楚、轮廓优先、少渐变。
- 镜头 A（英雄）：距角色 12–18 m，FOV 48°，斜俯视；能看清头盔、肩甲、武器。
- 镜头 B（战略）：高约 60 m；靠轮廓和阵营色块区分兵种。
- 同屏 100–300 个真实单位：模型必须可实例化、可合并、可降级。
- 尺度：角色 1.75–1.9 m；城墙 6 m；塔 5–6 m；Boss 3.2 m。
- 阵营色：
  - 我方：暖金、米白、青灰，少量朱砂（旗红）。
  - 敌方：暗红、铁灰、褐黑；Boss 允许一处高饱和红作为识别点。

### 4.2 资产表（路径必须逐字一致，大小写敏感；文件存在即自动替换，不存在则回退基线）

| ID | 资产 | 路径 | 必须达到 |
|---|---|---|---|
| `hero` | 主将 | `assets/glb/units/hero.glb` | 头部有脸/盔/巾，肩甲/胸甲/腰带清楚；4 把武器握持不穿手；idle/walk/attack/hit/death/dodge |
| `hero_sword` | 腰刀 | `assets/glb/weapons/hero_sword.glb` | 握把中心为原点，刀尖朝 Godot +Z；刀身不穿腿 |
| `hero_spear` | 长枪 | `assets/glb/weapons/hero_spear.glb` | 2.6 m；枪头/红缨可读；突刺时枪杆不穿胸 |
| `hero_bow` | 弓 | `assets/glb/weapons/hero_bow.glb` | 弓臂/弦清楚；拉弓不穿脸 |
| `hero_firelance` | 火铳 | `assets/glb/weapons/hero_firelance.glb` | 铳管/木托/火绳可读；开火后坐 |
| `militia_*` | 民兵档 ×4 | `assets/glb/units/militia_{spear,sword,archer,gunner}.glb` | 见 §4.3 |
| `soldier_*` | 士兵档 ×4 | `assets/glb/units/soldier_{spear,sword,archer,gunner}.glb` | 见 §4.3 |
| `unit_*` | 精英档 ×4 | `assets/glb/units/unit_{spear,sword,archer,gunner}.glb` | 见 §4.3 |
| `enemy_grunt` | 海寇 | `assets/glb/enemies/enemy_grunt.glb` | 破布/斗笠/短刀；暗红阵营色 |
| `enemy_raider` | 精锐倭刀手 | `assets/glb/enemies/enemy_raider.glb` | 长刀/轻甲；比杂兵更高更瘦 |
| `enemy_bowman` | 敌弓手 | `assets/glb/enemies/enemy_bowman.glb` | 弓/箭袋；与友军弓手靠阵营色区分 |
| `enemy_ram` | 攻城槌 | `assets/glb/enemies/enemy_ram.glb` | 木架/铁头/推轮；撞击动作有重量 |
| `boss_warlord_feng` | 海寇首领·冯三（虚构） | `assets/glb/bosses/boss_warlord_feng.glb` | 3.2 m；重甲/披风/大武器；skill_a 冲锋、skill_b 范围攻击 |
| `boss_brute_tieniu`、`boss_strategist_liu` | 另两名虚构主将 | `assets/glb/bosses/` 同名 | 已有基线；不同体型/武器，各 2 个技能动作 |
| `tower_*` | 弓弩塔/火炮塔/火铳塔 × 土/木/石 | `assets/glb/towers/tower_{bow,cannon,firelance}_{earth,wood,stone}.glb` | 三种塔剪影一眼可分：弩臂绞盘 / 炮管炮架 / 三眼铳木架；idle/fire 后坐 |
| `wall_*` | 城墙段 × 3 材质 | `assets/glb/fort/wall_{earth,wood,stone}.glb` | 8 × 6 × 2.2 m；垛口/女墙/砖缝；可拼接无缝隙 |
| `wall_*_damaged` | 破损墙 × 3 材质 | `assets/glb/fort/wall_{earth,wood,stone}_damaged.glb` | **每种材质只做 1 档**：阶梯塌口、断木/碎石、墙脚堆积；不做轻损/重损多档 |
| `gate_damaged` | 破损城门（1 档） | `assets/glb/fort/gate_damaged.glb` | 门扇破裂/门楼缺角 |
| `bastion` | 敌台/塔基 | `assets/glb/fort/bastion.glb` | 4 × 1 × 4 m；与墙段咬合 |

### 4.3 甲胄三档（用户要求，当前单位美术第一优先级）

> 用户原话："它做的乡勇级等两个单位过于精致且没有做出外观区分，和精英单位也没有做出显著区分，我们要知道古代背景甲胄是稀罕物。"

| 档位 | 文件前缀 | 外观要求 | 禁止 |
|---|---|---|---|
| 民兵 | `militia_` | 布衣/短褐、草鞋或布鞋、布巾或斗笠；武器简陋（木杆枪、旧刀、猎弓、旧火铳）；体型略小；**一眼看出"没有甲"** | 任何金属甲片、金边、肩甲、头盔 |
| 士兵 | `soldier_` | 少量皮甲或札甲（只护胸）、简单铁盔、护腕；装备整齐；可持盾 | 满身金边、披风、精雕头盔 |
| 精英 | `unit_` | 完整甲胄、护肩、头盔、披风或金边、精致武器；允许明显高饱和识别色 | — |

- 三档必须靠**轮廓、甲片数量、头盔、武器复杂度、配色**区分；**禁止只换颜色或只缩比例**。
- 低档模型必须**减少细节**，不是把精英模型调暗；三角面预算依次降低（§1.5）。
- 重做前先出一张概念图：同一兵种三档并排正视（按 §2 流程，C2 格式），存 `art_source/concepts/tiers_<兵种>.png`。
- 交付时附三档并排正交渲染 `renders/tiers_<兵种>.png`，四个兵种各一张。

### 4.4 骨骼、挂点与动画

- 10–14 根骨骼：`root → hips → spine → head`、`shoulder_l/r → arm_l/r`、`leg_l/r`、`weapon_r`（可选 `cape`、`flag_tip`）。
- 每个体素簇刚性绑定到 1 根骨骼，避免拉伸；`root` 始终在原点，动画不带根位移。
- 武器挂点 `weapon_r`；武器原点在握把中心，刀尖/枪尖朝 Godot +Z。盾 `shield_l`；旗 `flag_tip`。
- 动画名（严格一致，大小写敏感）：

| 名称 | 适用 | 循环 | 时长 | 要求 |
|---|---|---|---|---|
| `idle` | 全部单位、塔 | 是 | 1.5–2.0 s | 呼吸/轻微晃动 |
| `walk` | 单位 | 是 | 0.7–0.9 s | 原地踏步，脚不滑 |
| `attack` | 单位 | 否 | 0.35–0.6 s | **命中帧在 40%–60%**，与代码 0.12 s 前摇、刀光/弹道起点一致 |
| `hit` | 单位 | 否 | ≤ 0.3 s | 可叠加；武器不脱手 |
| `death` | 单位 | 否 | 0.8–1.2 s | 结束贴地；武器不悬空 |
| `dodge` | 仅英雄 | 否 | 0.2–0.3 s | — |
| `fire` | 仅塔 | 否 | 0.2–0.4 s | 后坐 |
| `skill_a` / `skill_b` | 仅 Boss | 否 | 0.6–1.5 s | 前摇/爆发清楚 |

### 4.5 穿模与姿态验收（必须做）

1. 每个角色渲染 4 张检查图：idle、walk 最大步幅、attack 命中帧、death 结束帧；存 `clipping_checks/<asset_id>_<动作>.png`。
2. 武器/盾/披风/下摆与身体不得有明显穿插；允许 ≤ 1 个体素边长的接触。
3. 盾在左臂、刀在右手；换武器后握把位置一致。
4. 攻击命中帧的武器尖端/弹道起点与 `weapon_r` 挂点一致，不出现"刀还在背后就掉血"。

### 4.6 城墙材质等级（用户确认）

| 等级 | 材质 | 文件 |
|---|---|---|
| 一级 | 土墙 | `wall_earth.glb` |
| 二级 | 木墙 | `wall_wood.glb` |
| 三级 | 石墙 | `wall_stone.glb` |

- 当前木墙偏精致，所以归为二级。土墙是最低一级，外观要最朴素（夯土层 + 木桩）；石墙最高级（条石错缝、完整垛口）。
- 三种各只做 1 个破损档。

---

## 5. 交付结构、manifest 与 README

### 5.1 目录结构

```text
deliver_ART003_<YYYYMMDD>/
  art_source/concepts/00_style_board.png
  art_source/concepts/01_city_overview.png
  art_source/concepts/<asset_id>.png            # 每个资产一张 C2 设定图
  art_source/concepts/tiers_<兵种>.png           # 甲胄三档概念（如本批包含）
  art_source/concepts/prompts.md                # 每张图的完整提示词、轮次、未通过原因
  assets/glb/fort/*.glb
  assets/glb/units/ ... （本批包含的其他资产）
  art_source/blender_scripts/*.py               # 可无头复现
  art_source/blender_scripts/validate_voxel_style.py
  art_source/blend_files/*.blend
  art_source/asset_manifest.csv
  renders/gray/<asset_id>.png                   # C3 灰度剪影
  renders/compare/<asset_id>.png                # C5 概念 | 渲染 并排
  renders/city_hero_camera.png                  # 整城，默认备战镜头
  renders/city_strategy_60m_gray.png            # 整城，60 m 灰度
  renders/riverbank_tiling.png                  # 两段驳岸并排无缝证明
  clipping_checks/*.png                         # 角色穿模检查（如本批包含）
  README_delivery.md
```

### 5.2 `asset_manifest.csv`

列顺序固定：

```csv
asset_id,category,source_script,blend,glb,bounds_x,bounds_y,bounds_z,tris,materials,animations,author_ai,human_edits,license,prompt_ref,status,notes
```

- `animations` 用 `|` 分隔；静态资产留空。
- `author_ai` 填 `GPT-6.2 Astra`。
- `license` 填 `项目自制`。
- `prompt_ref` 填 `art_source/concepts/prompts.md#<asset_id>`。
- `notes` 必须包含"AI 概念图仅作参考，未入包"。
- `status`：`wip` / `delivered` / `accepted` / `rejected`；不要修改已验收行。

### 5.3 `README_delivery.md` 必须包含的章节（按顺序，缺一章即退回）

1. **本批包含 / 未包含的 asset_id**，每个标注新建 / 重做 / 精修。
2. **建议落位表**：格式同 §3.2.1（中心坐标、尺寸、世界朝向、占地），与 §3.2.1 不同的行要标出并说明原因。
3. **自发光登记**：`asset_id | 部位 | 局部坐标 (x,y,z) | 建议光色 | 建议范围 m`。
4. **挂点登记**：城门楼门匾中心、宗祠匾额中心、兵营匾额中心的局部坐标（主开发放 Label3D）。
5. **概念图到模型的偏差说明**：逐个资产写明为满足体素规则做了哪些简化。
6. **自行决定事项**：本文没写清、你自己做了决定的地方。
7. **复现命令**：`blender --background --python ...`。
8. **校验结果**：`validate_voxel_style.py` 输出、三角面/材质/动画清单。
9. **已知风险**。

### 5.4 体素校验脚本 `validate_voxel_style.py`（必须交付并运行）

对每个导出前 Mesh：

1. 三角化后逐面读取法线；
2. 断言每个面法线绝对值最大分量 ≥ 0.999（只沿 ±X/±Y/±Z）；
3. 断言没有非轴对齐斜面、倒角、任意三角形；
4. 断言材质为平直着色、无平滑组；
5. 断言三角面数 ≤ §1.5 对应类别预算；
6. 断言导出集合里没有 Camera、Light、Empty、参考图对象；
7. 任何一项失败：以非 0 退出，并把失败资产与失败面数量写进 README 第 8 章。

---

## 6. 总验收清单（逐项打勾）

**通用**
- [ ] 路径/文件名与本文一致，大小写一致
- [ ] 1 材质、1 网格（角色另含 1 骨架），无相机/灯光/空物体/参考图对象
- [ ] 原点正确；Scale = 1；正面朝 Godot +Z
- [ ] 尺寸误差 ≤ 5%；三角面不超 §1.5 预算
- [ ] 只用 §1.3 色板；无贴图噪点/渐变
- [ ] `validate_voxel_style.py` 通过
- [ ] 正交三视图能看出屋顶/拱/肢体是阶梯方块
- [ ] Godot 4.7 导入无报错、无材质/动画丢失
- [ ] 模型与概念图上都没有任何文字

**城池**
- [ ] C0 风格板、C1 全城鸟瞰已交付并通过 §2.4
- [ ] 每个城池资产都有 C2 设定图、C3 灰度图、C5 对照图
- [ ] 60 m 灰度整城图里，能按 §3.2.3 指出每一座建筑
- [ ] 城内没有民居或无功能的普通房子
- [ ] 靠镜头一侧的建筑高度 ≤ 4 m（伐木场 ≤ 3.5 m）
- [ ] 城池下方是河：驳岸、石桥、农渔大院栈桥可见；驳岸并排无缝；桥台与驳岸留空咬合
- [ ] 没有日式建筑元素、Minecraft 式贴图
- [ ] 识别色只出现在点题部位，面积 ≤ 10%（市集 ≤ 15%）
- [ ] README 九章齐全，含建议落位表、自发光登记、挂点登记

**角色**
- [ ] 动画名齐全；`attack` 命中帧 40%–60%；`death` 贴地
- [ ] 甲胄三档一眼可分，附四张三档并排渲染
- [ ] 武器/盾/披风在关键帧不穿模；附 4 张检查图
- [ ] 300 真实单位场景无显著掉帧（与主开发基准对比）

**常见退回原因：** Blender 里朝 +Y 导致导出后背对镜头、原点在腰或建筑中心悬空、每体素一个 Object、动画名写成 `Walk`、材质 5 个、斜屋面、圆柱粮囤、匾额上写了字、城里又出现民居、只交了方案没交文件。

---

## 7. 时间表

| 批次 | 内容 | 截止 | 主开发动作 |
|---|---|---|---|
| 城池 C0 | 风格板 + 全城鸟瞰 | 2026-11-24 | 确认风格与落位 |
| 角色 P0 | 英雄 + 4 武器、甲胄三档 ×4 兵种、4 敌人、冯三 | 2026-11-25 | 接入、跑一场、截图验收 |
| 城池 P0 | 兵营、铁匠铺、市集、宗祠、驳岸、石桥 | 2026-11-26 | 按落位表改摆放与点击点 |
| 城池 P1 + 防御 | 伐木场、农渔大院、粮仓、望楼、城门楼精修；三材质破损墙 + 破损城门；塔精修 | 2026-11-28 | 场景替换、性能压测 |
| P2 | 全部 LOD、城池道具、另两名主将精修 | 2026-12-02 | 最终画质/性能定档 |
| 冻结 | 只修阻断性 bug | 2026-12-04 | 打包、视频、提交 |

- 每批开始前回一条"接单确认"：列出 asset_id、新建/重做/精修、预计时间。
- 尺寸/命名/路径/动画变更：先在 README 提出，主开发改 `docs/contracts/asset_contract.md` 后才算数，不得直接改代码。

---

## 8. 不要做的事

- 不改 `scripts/**`、`content/**`、`scenes/**`、UI、数值、AI 行为。
- **不做民居**，不做任何"填充用的普通房子"；不再维护 `house_a/b/c.glb`。
- 不做瀑布（`waterfall.glb` 保持现状，不再精修）。
- 不做路面、河面平面（代码铺）。
- 不做音效、音乐、配音。
- 不使用第三方 IP、网络图片、商业游戏素材、无授权纹理；概念图不入包。
- 不把历史人物/战役写成史实；Boss 名带"（虚构）"。
- 不做历史事件/关卡设计、视频、封面、报名、互评。
- 不只交计划或文字方案。

---

## 9. 可直接粘贴给 Astra 的开场指令

```text
你是本项目的体素美术执行方（代号 Astra）。本轮任务：TASK-ART-003 城池重做（重点）+ TASK-ART-002 角色线继续。

请先完整阅读 docs/handoff/astra_voxel_assets.md（2026-11-23 重写版，取代所有旧版本）和 docs/contracts/asset_contract.md。
第 1 章硬规则、第 2 章工作流程、第 3 章城池规格都要逐节读完，不要只看表格标题。

本轮的三条决定（不要再讨论）：
1. 城内取消民居，只保留有功能或是地标的建筑：兵营、铁匠铺、市集、粮仓、宗祠、伐木场、农渔大院（农田与渔港合并为一个模型）、望楼、城门楼。
2. 城池下方（镜头近侧）必须靠河：驳岸、石桥、农渔大院的栈桥做正式模型。
3. 先用你自带的图片生成能力出概念图，再照着概念图建模。

工作方式（必须按顺序，每步留下产物）：
C0 风格板 → C1 全城鸟瞰 → C2 每个资产的四视图设定图 → C3 灰度体素白模 → C4 上色与细节 → C5 概念/渲染对照。
- 每张概念图 = 文档 §2.3 的固定风格前缀 + 主体描述 + 固定负面约束。主体描述直接用第 3 章各小节给出的英文原文。
- 每张图按 §2.4 自检，不通过就改提示词重出，最多 5 轮；所有提示词与轮次记在 art_source/concepts/prompts.md。
- C0 定稿后，后续所有概念图都以它为风格参照，不得中途换风格。
- 建模忠实于定稿概念图；概念图与体素规则冲突时以体素规则为准，偏差写进 README。
- 如果你没有图片生成能力：不要跳过，在 README 首行写明并停在 C0。

风格锁：
- 只用轴对齐方块；屋顶、拱桥、屋脊起翘、圆形粮囤都用阶梯方块；禁止斜面、倒角、圆柱、曲面、低多边形。
- 平直着色，只用 16 色冻结色板。
- 明代浙南：青瓦、粉墙/木板墙、木构、石城墙；禁止任何日式元素、清式黄琉璃、西式、奇幻、Minecraft 风。
- 匾额、招牌、幌子、营旗全部留空，不出现任何文字；概念图不画人。
- 每座功能建筑必须有第 3 章规定的“地标部件”，60 m 灰度图里也能认出来。
- 靠镜头一侧（+X、−Z）的建筑高度 ≤ 4 m。

城池落位按 §3.2.1 的坐标表；你可以在 C1 阶段微调 ±2 m 或改朝向，但必须写进 README 的建议落位表。
硬约束：1 网格、1 材质、底面中心原点、Godot 正面 +Z / Blender 正面 −Y、所有建筑按正立面朝 +Z 建模；不改 .gd / content/*.json / UI / 数值。

本批优先：C0（11-24）→ 城池 P0：barracks、smithy、market_stall、city_hall、riverbank、bridge（11-26）。
角色线：甲胄三档（民兵/士兵/精英）是单位美术第一优先级，见 §4.3。

交付结构见 §5，验收见 §6。完成 = 交付文件；只交方案或文字说明视为未完成。
遇到文档没写清的地方：自己做合理决定，写进 README 的“自行决定事项”，然后继续做，不要停下来等。
```

---

## 附录 A. 现有资产状态与弃用清单

| 资产 | 路径 | 状态 | 本轮处理 |
|---|---|---|---|
| 民居 A/B/C | `assets/glb/fort/house_{a,b,c}.glb` | **弃用** | 停止维护；主开发会从场景移除 |
| 瀑布 | `assets/glb/fort/waterfall.glb` | 冻结 | 不再精修 |
| 宗祠 | `assets/glb/fort/city_hall.glb` | 已有 | **重做**（§3.3.5） |
| 铁匠铺 | `assets/glb/fort/smithy.glb` | 已有 | **重做**（§3.3.2） |
| 粮仓 | `assets/glb/fort/granary.glb` | 已有 | 精修（§3.3.4） |
| 望楼 | `assets/glb/fort/watchtower.glb` | 已有 | 精修（§3.3.8） |
| 城门 | `assets/glb/fort/gate.glb` | 已有 | 精修（§3.3.9） |
| 兵营 / 市集 / 伐木场 / 农渔大院 / 驳岸 / 石桥 | 见 §3.3 | **缺失**，现由民居或代码盒子占位 | 新建 |
| 城墙三材质 + 破损档 | `assets/glb/fort/wall_*.glb` | 已有 | 按 §4.6 精修 |
| 塔 3 型 × 3 材质 | `assets/glb/towers/tower_*_*.glb` | 已有 | 按 §4.2 精修剪影与 fire 动画 |
| 民兵/士兵/精英 × 4 兵种 | `assets/glb/units/{militia,soldier,unit}_*.glb` | 已有，**不合格**（民兵/士兵过精致、三档无区分） | 按 §4.3 重做 |
| 英雄、敌人、Boss、武器 | 见 §4.2 | 已有基线 | 精修 |
| 道具 | `assets/glb/props/*.glb` | 已有 | 继续用 |
| 农田块 | `assets/glb/props/field_patch.glb` | 已有 | **城内停用**：农田并入 `farm_fishery.glb` |
