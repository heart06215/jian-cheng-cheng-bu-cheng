<a href="https://2026gamejam.osgame.org/"><img src="https://atompie.osgame.org/api/v1/promotions/9/revisions/14/image?file_id=2963" alt="2026 开源游戏开发大赛" width="100%" /></a>

# 建城成不成 · Jian Cheng Cheng Bu Cheng

![Dora SSR 1.10.2](https://img.shields.io/badge/Dora%20SSR-1.10.2-526D82?style=for-the-badge)
![Godot 4.7.2](https://img.shields.io/badge/Godot-4.7.2-478CBF?style=for-the-badge)
[![代码许可 AGPL-3.0-only](https://img.shields.io/badge/License-AGPL--3.0--only-527A35?style=for-the-badge)](LICENSE)
[![原创资产 CC BY 4.0](https://img.shields.io/badge/Assets-CC%20BY%204.0-647B36?style=for-the-badge)](LICENSES/CC-BY-4.0.txt)

## 游戏介绍

《建城成不成》是一款明代永昌堡题材的体素守城 Roguelite。你要在有限的乡里物力中经营产业、招募守军、选择兵种路线与城防塔型，然后亲自出城迎战不断增多的海寇，并在一场战斗中随时切换“英雄动作”与“战略经营”两种模式。

游戏包含三段历史锚点战役（1558 年王沛王德抗倭、1632 年刘香围攻、1648 年何兆龙之乱）和独立「无尽守城」模式。每局资源、敌潮、主将和强化卡都不同；胜利会转化为下一局的永久成长。

主要特色：

- **同一战场双模式**：英雄模式 100% 手动攻击/闪避/技能；战略模式全局 25% 慢速、拉高镜头、AI 接管英雄。
- **有限资源经营**：产业一次性收取，资源总量有限；城防、塔型、兵种和卡牌构筑需要取舍。
- **五种主武器**：盾刀、长枪、反曲弓、火铳、苗刀，各自有独立连段、技能和命中帧。
- **防御塔与兵种路线**：土/木/石三材质，投矛/弩箭/火炮/火铳塔型；民兵、士兵、精锐三档。
- **无尽守城**：敌潮无限、敌将按轮次归来，城防归零后结算。
- **历史与虚构分流**：24 条永昌志记录标明史料来源、可信度与虚构边界。

![建城成不成实机画面](docs/press/cover_1600x900.png)

## 开发过程

《建城成不成》从 2026-11-21 的第一个空工程提交起步，在 16 天内依次完成灰盒验证、核心战斗、经营与卡牌、美术替换、数值平衡和发布准备。仓库保留了完整的逐日提交记录：从第一条提交到当前版本，每一次玩法调整、修复和打包都能在历史里查到，没有套用现成的游戏模板。

查看从零开始的全过程：

```bash
git log --reverse --oneline
```

## 演示与开发日志

- **实机演示视频（B 站）**：[16天开发出的游戏长什么样？](https://www.bilibili.com/video/BV1TWC3zBEGG)
- **原子派项目页**：[建城成不成 · Dora 社区奖](https://atompie.osgame.org/assets/1377)
- **开发日志 1**：[16 天从零搭出雏形](https://www.xiaoheihe.cn/app/bbs/link/198700974)
- **开发日志 2**：[把肉鸽卡牌做进守城](https://www.xiaoheihe.cn/app/bbs/link/198701059)
- **开发日志 3**：[数值平衡与手感打磨](https://www.xiaoheihe.cn/app/bbs/link/198701117)

## 操作说明

### 启动方式（Windows 10 / 11）

1. **Dora SSR 1.10.2（推荐，兼容工程）**：把完整仓库目录放入 Dora SSR 工作空间，在项目列表中运行「建城成不成」。根目录 `init.lua` 会通过 `GodotNode` 优先加载同目录的预导入资源包 `game.pck`，缺失时回退到 `project.godot`；主场景为 `res://scenes/menus/main_menu.tscn`。需要 Dora 构建包包含匹配的 Godot 4.7 运行库。
2. **Godot 4.7.2 标准版**：用 Godot 4.7.2 打开根目录 `project.godot`，按 `F5` 运行。首次打开会导入资源。
3. **Windows 独立包**：从本仓库的「发行版」页面下载 `JianChengChengBuCheng-Windows-x64-v0.4.5.zip`，完整解压后双击 `建城成不成.exe`。

**退出方式**：Dora SSR 点击运行工具栏的停止按钮；Godot 编辑器按 `F8` 停止；Windows 独立包关闭游戏窗口或按 `Esc` 打开菜单后退出。

### 按键对照

| 动作 | 键盘 / 鼠标 | 手柄 | 触屏 |
| --- | --- | --- | --- |
| 移动 | `WASD` / 方向键 | 左摇杆 | 左下虚拟摇杆 |
| 瞄准 | 鼠标移动 | 自动锁定最近敌人 | 自动锁定最近敌人 |
| 攻击 / 蓄力弓 | 鼠标左键 | `A` | 右下「攻」 |
| 武器技能 | `E` | `X` | 右下「技」 |
| 副技能（火油） | `R` | `Y` | 右下「火」 |
| 闪避 / 疾跑 | `Shift` 短按闪避、长按疾跑；鼠标右键也可闪避 | `RB` / `RT` | 右下「闪」/「跑」 |
| 格挡 | 按住 `Q` | `LB` | 右下「盾」 |
| 战略模式 | `Tab` | `Back` | 右上「战略」 |
| 战况 / 暂停 | `Esc` | `Start` | 右上「菜单」 |
| 继续 / 跳过过场 | 鼠标左键 / `Esc` | `A` / `B` | 点击「继续」/「跳过」 |

## 源码导读

- `init.lua`：Dora SSR 宿主入口，使用 `GodotNode` 优先加载 `game.pck`，缺失时回退到根目录 Godot 工程。
- `game.pck`：预导入资源包，避免 Dora 首次运行缺少 `.godot` 导入缓存；源码仍完整保留在 `project.godot`、`assets/`、`scripts/`。
- `project.godot`：Godot 4.7.2 工程配置，主场景为 `scenes/menus/main_menu.tscn`。
- `scripts/`：战斗、经营、UI、章节流程与存档逻辑。
- `content/`：章节、卡牌、科技、敌人、无尽模式等 JSON 数据。
- `assets/`：体素模型、界面、字体、音效与音乐；第三方来源见下文。
- `tests/`：逻辑、战斗、场景、无尽、卡牌、战斗美术回归。
- `.dora/`：Dora 项目标题、简介与实机封面。

开发与测试细节、构建命令和回归记录见 [`docs/TECH.md`](docs/TECH.md) 与 [`docs/DORA.md`](docs/DORA.md)。

重新生成 Dora 资源包：

```bash
Godot_v4.7.2-stable_win64.exe --headless --path . --export-pack "Windows Desktop" game.pck
```

## 开源协议

| 范围 | 适用许可 | 署名与再利用 |
| --- | --- | --- |
| 项目原创代码、GDScript、场景、JSON 配置与工程文件 | [AGPL-3.0-only](LICENSE) | 《建城成不成》项目贡献者；再分发修改版须按 AGPL-3.0 提供对应源码 |
| 团队原创非代码资产：体素模型、界面图形、章节/过场插画、原创文案、原创音乐与实机截图 | [CC BY 4.0](LICENSES/CC-BY-4.0.txt) | 《建城成不成》项目贡献者；再利用时注明项目来源、许可及所作修改 |

## 第三方素材与组件

| 素材或组件 | 作者与来源 | 许可证或授权依据 | 使用位置及修改 |
| --- | --- | --- | --- |
| Dora SSR 1.10.2 | [IppClub / Dora SSR](https://github.com/IppClub/Dora-SSR) | MIT | 提供 GodotNode 宿主、窗口与运行环境；不随本仓库分发引擎本体 |
| Godot Engine 4.7.2 运行时 | [Godot Engine 及其贡献者](https://godotengine.org/license/) | [MIT](LICENSES/Godot-MIT.txt)（及[第三方声明](LICENSES/Godot-third-party.txt)） | GDScript 运行、渲染、输入与场景管理 |
| Noto Sans CJK SC / Noto Serif CJK SC | [Noto CJK](https://github.com/notofonts/noto-cjk) | [SIL OFL 1.1](LICENSES/OFL-1.1-Noto-CJK.txt) | 正文与标题字体；已按游戏文本子集化 |
| 霞鹜文楷 LXGW WenKai Medium | [LXGW WenKai](https://github.com/lxgw/LxgwWenKai) | [SIL OFL 1.1](LICENSES/OFL-1.1-LXGW-WenKai.txt) | 剧情、史料与风味文字；已按游戏文本子集化 |
| Kenney Impact Sounds | [Kenney](https://kenney.nl/assets/impact-sounds) | [CC0 1.0](LICENSES/CC0-1.0.txt) | 命中、受击、发射与界面音效；裁剪/转码后使用 |
| Freesound 选段（9 条） | [Freesound](https://freesound.org/) | [CC0 1.0](LICENSES/CC0-1.0.txt) | 闪避、技能、武器与胜负提示音；作者/ID/链接见 [`assets/audio/SOURCES.md`](assets/audio/SOURCES.md) |
| ACE-Step 1.5 模型与代码 | [ACE-Step](https://github.com/ace-step/ACE-Step-1.5) | [MIT](LICENSES/ACE-Step-MIT.txt) | 纯文本提示词本地生成 BGM 与提示音；生成参数/seed 见 `assets/audio/SOURCES.md`，生成内容按项目原创音乐声明 |

**赛前已有内容披露**：项目于 2026-11-21 开始开发，核心玩法与代码围绕本届赛题创作；未使用赛前已有的代码、美术、音频或关卡。以随游戏分发的独立图像、字体和音频文件计，第三方素材约 3%（主要为字体与 CC0 音效）；Godot/Dora 引擎与工具见上表。

## AIGC 声明

| 工具或模型 | 生成或辅助的内容 | 人工修改与核对 |
| --- | --- | --- |
| DeepSeek（OpenCode） | GDScript 游戏逻辑、JSON 数据、自动化测试与部分 README | 人工设定玩法、数值与验收标准；经运行测试、试玩与调优后合入 |
| GPT-6.2 Sol（工作流代号 Astra） | 体素角色/建筑/武器/特效模型、UI 贴图、图标、章节/过场插画 | 人工确定美术风格、尺寸规范、动作验收与返修 |
| Google Antigravity / Gemini | 历史图鉴、章节与 Boss 文案改写、体验优化建议及部分手感修复代码 | 人工审校史实边界、文本风格与代码行为后定稿 |
| ACE-Step 1.5（`acestep-v15-turbo`） | 8 首循环 BGM + 2 首胜负提示音 | 人工循环剪切、交叉淡化、响度统一与 OGG 转码 |

## 开发与测试

```bash
# 逻辑 / 战斗 / 场景 / 无尽 / 卡牌 / 战斗美术回归
Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/test_runner.tscn
Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/combat_rules.tscn
Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/scene_smoke.tscn
Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/endless_rules.tscn
Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/card_audit.tscn
Godot_v4.7.2-stable_win64.exe --headless --path . res://tests/combat_art.tscn
```

回归条目见 [`docs/qa/test_matrix.md`](docs/qa/test_matrix.md)，性能数据见 [`docs/qa/performance_results.md`](docs/qa/performance_results.md)，版本说明见 [`docs/RELEASE_NOTES.md`](docs/RELEASE_NOTES.md)。
