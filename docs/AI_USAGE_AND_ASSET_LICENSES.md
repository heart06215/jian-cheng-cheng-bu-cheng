# AI 使用与素材声明

> **更新日期**：2026-12-03

## 1. 基本信息

- **作品名称**：《建城成不成》（明代永昌堡守城 Roguelite）
- **引擎**：Godot Engine 4.7.2（MIT License，未修改引擎源码）
- **平台**：Windows / Android / Dora SSR（GodotNode 兼容工程）
- **项目许可**：代码 AGPL-3.0-only；团队原创非代码资产 CC BY 4.0（见根目录 `LICENSE`、`LICENSES/`）

---

## 2. AI 使用声明

本项目由作者统筹玩法设计、数值定案与最终验收，开发过程中使用了以下 AI 工具辅助生产，所有生成内容均经人工筛选、验证或修改后合入：

| 模型 / 工具 | 用途 | 生成内容 | 人工处理 |
|---|---|---|---|
| **DeepSeek（OpenCode）** | 程序与配置 | GDScript 游戏逻辑、JSON 数据配置、自动化测试脚本 | 人工设定玩法与数值规则，经运行测试与调优后合入 |
| **GPT-6.2 Sol（工作流代号 Astra）** | 美术与建模 | 体素角色/建筑/武器/特效模型生成脚本、UI 贴图、图标与宣传/过场插画 | 人工确定美术风格、尺寸规范与验收调整 |
| **Google Antigravity / Gemini** | 文案与辅助调优 | 历史图鉴、章节与 Boss 文案改写、体验优化建议及部分手感修复代码 | 人工审校史实边界与文本风格后定稿 |
| **ACE-Step 1.5（`acestep-v15-turbo`）** | 背景音乐 | 8 首循环 BGM + 2 首胜负提示音（纯文本提示词本地生成，未开 LM，未使用参考音频） | 人工进行循环剪切、40 ms 交叉淡化、尾部淡出、约 −16 LUFS 响度统一与 OGG 转码 |

---

## 3. 第三方素材与许可

本项目不包含任何来自商业游戏的素材、音频、字体或代码，所用第三方内容均具备可核实授权：

| 素材 / 组件 | 来源 | 许可协议 | 说明 |
|---|---|---|---|
| **Dora SSR 1.10.2** | https://github.com/IppClub/Dora-SSR | MIT | GodotNode 宿主；不随仓库分发引擎本体 |
| **Godot Engine 4.7.2** | https://godotengine.org | MIT | 游戏引擎运行时 |
| **Noto Sans / Noto Serif CJK SC** | https://github.com/notofonts/noto-cjk | SIL OFL 1.1 | 正文与标题字体（已按文本子集化，见 `assets/fonts/OFL.txt`） |
| **霞鹜文楷 LXGW WenKai Medium** | https://github.com/lxgw/LxgwWenKai | SIL OFL 1.1 | 剧情与史料风味文字（已按文本子集化，见 `assets/fonts/OFL-LXGW.txt`） |
| **Kenney Impact Sounds** | https://kenney.nl/assets/impact-sounds | CC0 1.0 | 5 个命中/受击/发射/UI 音效（见 `assets/audio/SOURCES.md`） |
| **Freesound 选段（9 条）** | Freesound | CC0 1.0 | 闪避、技能、武器与胜负提示等 9 个音效（作者与链接见 `assets/audio/SOURCES.md`） |
| **ACE-Step 1.5 模型输出（10 首）** | `ACE-Step/Ace-Step1.5` | 模型与代码 MIT | 模型卡注明生成音乐可用于商业用途；参数与 seed 见 `assets/audio/SOURCES.md` |

> `requests/` 目录下的地方志与民俗参考资料仅作内部考据参考，未打包进入游戏发行版本。

---

## 4. 历史考据与虚构边界

- 本作以明代温州永昌堡抗倭历史为背景（1558 年抗倭、1632 年刘香围攻、1648 年动乱）。
- 游戏内「史实与虚构图鉴」（`content/historical_codex/codex.json`）共 24 条记录，逐条标明来源链接、引文与是否虚构；史料引文核对见 `docs/history/sources.md`。
- 战役战斗流程、英雄武器技能、防御塔与卡牌机制、三名章节 Boss（柳龙光、刘香、何兆龙）的技能与数值均属于**游戏玩法演绎**，不作为史实陈述。
