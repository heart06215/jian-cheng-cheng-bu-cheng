# Dora 掌机（吉祥机 / Auspice Gear）适配说明

> 状态：Dora SSR GodotNode 兼容工程与 Android 掌机预设均已完成；Dora SSR 1.10.2 Windows x64 已实跑主菜单。最后更新 2026-12-06。

## 0. Dora SSR 开源仓库适配

本仓库同时作为 **Dora SSR 兼容的 Godot 4.7 工程**提交：

- 根目录 `init.lua`：Dora 宿主入口，用 `Dora.GodotNode` 加载同目录的 `project.godot`；输出 1600×900，按 Dora 视图等比缩放。
- `.dora/repo.json`：Dora 项目标题/简介；`.dora/banner.png`：1000×640 实机封面。
- `project.godot`：`config/features` 含 `4.7`，桌面与移动端渲染均设为 `gl_compatibility`，不含 C#/.csproj。
- `LICENSE`：AGPL-3.0-only；`LICENSES/CC-BY-4.0.txt`：原创非代码资产协议。

运行方式：

```bash
# Dora SSR 1.10.2 Windows x64 OpenGL
Dora.exe cli run -p /path/to/建城成不成 --entry init.lua
```

或在 Dora Web IDE 中把仓库目录作为项目打开，点击运行。2026-12-06 已在 Dora SSR 1.10.2 中加载成功并渲染主菜单。

> 注意：`builds/dora/建城成不成-Dora.apk` 是 Android 掌机安装包；Dora SSR 开源适配走的是根目录 `init.lua` + `GodotNode`，两者不是同一交付物。

## 1. 目标硬件

| 项目 | 参数 |
|---|---|
| 名称 | 吉祥机（Auspice Gear，鲁班比特） |
| SoC | RockChip RK3568，4×Cortex-A55 @2.0 GHz |
| GPU | Mali-G52（OpenGL ES 3.2） |
| 内存 / 存储 | 4 GB / 32 GB TF |
| 屏幕 | 3.5 英寸 IPS，640×480（4:3），电容多点触控 |
| 输入 | 十键游戏手柄、12×4 背光键盘、轨迹球鼠标 |
| 系统 | Android / Debian / Ubuntu / 鸿蒙（本适配以 Android 为交付目标） |
| 引擎 | Dora SSR 内置；2026 大赛规则把 **Godot v4.7** 也列为 Dora 平台兼容版本 |

## 2. 平台识别

`scripts/core/platform_service.gd` 新增掌机分支：

- 启动参数 `--dora` 或 `--handheld`；
- 调试开关 `Platform.force_handheld = true`；
- Android 设备型号含 `dora` / `auspice` / `jixiang` / `吉祥`；
- 移动端且屏幕 ≤ 1024×768（640×480 / 800×600 小屏设备）。

命中后：

- 逻辑分辨率改为 **800×600（4:3）**，`content_scale_size` 覆盖工程默认 1600×900；
- UI 字号统一 ×1.15（`UIKit.fs()`），640×480 上正文约 15–16 物理像素；
- 不创建触摸摇杆浮层（`prefers_touch_controls() == false`），战斗改用手柄 + 自动瞄准；
- 首次启动按硬件自动检测画质，掌机固定低画质（有存档时尊重玩家手动设置）；**不默认精简特效**——滚木、火油等主动战法的反馈在任何画质档都必须可见；
- 安全区逻辑沿用手机端；桌面 `--dora` 调试时安全区为 0。

## 3. 手柄键位

| 动作 | 键位 | 说明 |
|---|---|---|
| 移动 | 左摇杆 / 十字键 | 镜头相对方向 |
| 攻击 | A | 近战按住连击；弓按住蓄力、2 秒满蓄、松开射出（点按不发射） |
| 武器技能 | X | 对应 `skill` 动作 |
| 火油 / 副技能 | Y | 对应 `secondary` |
| 格挡 | LB | 仅盾刀生效 |
| 闪避 | RB | 独立闪避 |
| 疾跑 | RT（按住） | 短按 RT 也复用“短按闪避” |
| 战略 / 英雄模式 | Back | 对应 `toggle_strategy` |
| 战况 / 暂停 | Start | 打开/关闭战况面板 |
| 取消 / 关闭弹窗 | B | 关闭设置、图鉴、操作指南、备战建筑面板 |
| 确认 | A | 菜单、卡牌、章节、结算按钮 |

菜单与弹窗沿用 Godot 的 `ui_*` 焦点导航：按钮获得焦点后十字键/左摇杆移动、A 确认。
掌机进入章节选择会把焦点放在首个“进入备战”，备战界面聚焦“开始决战”，兵器选择聚焦首个“择定”。

## 4. 战斗瞄准

掌机没有鼠标指针：`HeroUnit.auto_aim_input = true` 时，`_update_aim()` 在无鼠标移动的情况下自动锁定射程内最近敌人；
若玩家使用吉祥机轨迹球移动鼠标，则立即回到鼠标指向瞄准，自动瞄准作为兜底。近战/弓的朝向跟随瞄准方向。

## 5. UI 适配清单

- 主菜单：460→400 宽木牌、标题 44、按钮 34 高，底部统计隐藏。
- 章节选择：三列改 **单列滚动**，卡片压缩（隐藏年代、40 px 横幅），首个进入按钮自动聚焦。
- 备战：顶栏压缩（隐藏征收提示、资源速率、标题副行），建筑铭牌字号 34→42；建筑面板可滚动；兵器选择 5 张卡塞进 760 宽。
- 战斗 HUD：资源条隐藏兵力段；城防悬旗 640→330 宽；右上模式面板 300→186 宽；底部指挥栏 96 高，技能格 54 px，键帽显示 `X / RT / Y`。
- 三选一：卡牌 212×292，弹层内边距压缩，换一批按钮保留。
- 战况面板：宽度 740，关键数字 3 列，构筑/战法改上下排布并滚动。
- 结算：改为深色纸张单列滚动，隐藏重复的累计功勋行；右下战况明细在下方滚动查看。
- 武库：分支页签改为横向一排；850×600 连线画布改为单列节点列表 + 下方可滚动详情。
- 设置/图鉴/操作指南：`modal_frame` 在掌机上也启用滚动，高度按 600 逻辑高度预留 200 px。

## 6. 构建

先安装 Godot 4.7.2 导出模板与 Android SDK（与手机端相同）：

```bash
Godot_v4.7.2-stable_win64.exe --headless --path . --export-debug "Dora Handheld (Android)" builds/dora/建城成不成-Dora.apk
```

- 预设：`export_presets.cfg` 的 `Dora Handheld (Android)`，应用名「建城成不成（Dora掌机）」，仅 `arm64-v8a`，包名 `com.yongchang.dora`，APK 输出到 `builds/dora/`。
- Debug 包使用 Godot 默认 debug keystore，可直接侧载；发布包仍需自备 release keystore。
- 桌面无手柄调试：

```bash
Godot_v4.7.2-stable_win64.exe --path . --dora
```

- 640×480 视觉回归：

```bash
Godot_v4.7.2-stable_win64.exe --path . --resolution 640x480 --shot-res=640x480 --dora res://tests/visual_check.tscn
```

## 7. 性能与已知限制

- 战场两侧布景用 `MultiMeshInstance3D` 铺草/苇/田块，掌机数量减半；远景树使用已有 LOD1；装饰不投影。
- 掌机固定低画质：关闭阴影/辉光/SSAO/MSAA 与远景人群；滚木/火油使用不依赖光照的程序化特效，低画质档也保留。
- 未实机验证：Mali-G52 上 150+ 敌人的实际帧率、摇杆死区、吉祥机手柄的 SDL 映射名称需实机复核。
- 若设备运行 Debian/Ubuntu 而非 Android，需要额外的 Linux arm64 导出与 GLES 驱动验证；当前未提供该预设。
- 备战界面以轨迹球/触摸点选建筑为主；纯手柄只能操作焦点按钮（开始决战、整军议事、返回章节）。
- 申请 Dora 开源社区奖还需：代码 AGPL-3.0、原创资产 CC BY 4.0、原子派社区 ≥20 赞；本仓库当前许可证需按参赛声明单独确认。
