# AI 使用与素材声明（持续更新）

> 比赛要求：如实申报所用模型、用途、生成内容与人工修改；第三方内容需可核实许可。
> 本文档随每次提交更新；「已发生」与「计划中」严格分开。

---

## 1. 项目性质

- 引擎：Godot Engine 4.7.2（MIT 许可），未修改引擎源码。
- 代码：GDScript；全部业务逻辑、数据配置、测试与文档由 AI 生成后经人工检查、运行与修正。
- 美术：A 包体素模型由 **DeepSeek 编写 Blender Python 参数化脚本 + 本机 Blender 5.3 生成**；ART-002~013 的由 **GPT-6.2 Sol** 交付并接入，源脚本/清单在 `art_source/` 与各 `deliver_ART*` 目录。
- 音乐：**ACE-Step 1.5** 本地生成 10 首纯器乐；生成参数、seed、循环区间与客观检测见 `assets/audio/SOURCES.md` 与 `deliver_MUSIC_20261127/README_music.md`。

## 2. AI 使用表（已发生）

| 模型 / 工具 | 提供方 | 用途 | 生成内容 | 人工修改 |
|---|---|---|---|---|
| DeepSeek V4.1 Flash（OpenCode 代理） | DeepSeek | 架构、GDScript、JSON 数值骨架、测试、文档 | `scripts/**`、`content/**`、`tests/**`、`docs/**`、`README.md` | 用户确认 70 项玩法决策；开发者审查规则一致性并运行修复 |
| 用户提供的《开发大纲》 | 用户与早期 AI 协作 | 需求基线 | 70 项锁定决策、历史考据纪律、排期 | 以用户确认为最高优先级 |

说明：模型名称以实际调用记录为准；“DeepSeek”在此指代开发代理，不代表官方产品背书。

## 3. AI 使用表（已发生 / 进行中）

| 模型 / 工具 | 用途 | 状态 | 约束 |
|---|---|---|---|
| GPT-6.2 Sol（原代号 Astra） | 体素模型、骨骼/动画、Blender Python 生成脚本、界面/叙事插画 | ART-002~013 已交付并接入（2026-11-27） | 全部资产登记 manifest；禁止第三方 IP；历史表达受图鉴约束 |
| ACE-Step 1.5（`acestep-v15-turbo`，LM 关闭） | 纯器乐背景音乐生成 | 10 首已生成并接入（2026-11-27）；未经人耳验收 | 无参考音频、无歌词；仅剪切/交叉淡化/响度统一/转码；授权与参数见 `assets/audio/SOURCES.md` |
| Google Antigravity / Gemini（Flash 线程） | 章节开场、事件提示、图鉴文案、UI 短文案 | 已改写 `content/narrative`、`chapters`、`bosses` | 保留 `image/portrait` 等技术字段；不新编史实；DeepSeek 不覆盖其文案 |
| 独立 AI 审查者 | 规则/接口/性能/许可审查 | 尚未独立开工；DeepSeek 已做部分自查 | 审查报告不等于已修复 |

> “Astra 6.2”为用户对美术工作流的命名，本项目不声称其对应可公开核验的商用型号。

## 4. 第三方素材与许可

| 素材 | 来源 | 许可 | 使用位置 |
|---|---|---|---|
| Godot Engine 4.7.2 | godotengine.org | MIT | 引擎运行时 |
| Noto Sans / Noto Serif CJK SC | notofonts/noto-cjk | SIL OFL 1.1（`assets/fonts/OFL.txt`） | 正文无衬线、标题衬线；`NotoSansCJKsc-Regular.otf`、`NotoSerifCJKsc-Bold.otf` |
| 霞鹜文楷 LXGW WenKai | lxgw/LxgwWenKai | SIL OFL 1.1（`assets/fonts/OFL-LXGW.txt`） | 剧情台词、史料风味文字；`LXGWWenKai-Medium.ttf` |
| 项目内所有灰盒几何与体素模型 | 本项目代码/Blender 脚本生成 | 项目自制 | 决战场、界面、角色与建筑 |
| 战斗/UI 音效 | Kenney Impact Sounds + Freesound 选段 | CC0 1.0 | 命中、闪避、技能、城防、强化、Boss、胜负；见 `assets/audio/SOURCES.md` |
| 背景音乐 10 首 | ACE-Step 1.5 本地生成（未开 LM，无参考音频） | 模型与代码 MIT；生成内容按模型卡可用于商业用途 | 主菜单/备战/三关战斗/Boss/ch01 过场/结算/胜负提示音；见 `assets/audio/SOURCES.md` |
| 章节叙事与辅助卡文案 | DeepSeek 初稿 + Gemini 改写 + DeepSeek 2026-11-26 二次统一润色（`content/narrative/narrative.json`、`chapters.json`、`bosses.json`） | 项目自制 | 史实口径受 `docs/history/sources.md` 约束；提交前仍需逐条最终签字 |

- 当前已引入 Kenney/Freesound 的 CC0 音效、Noto Sans/Serif CJK SC 与 LXGW WenKai 字体（SIL OFL），以及 ACE-Step 1.5（MIT）生成的背景音乐；未引入第三方图片、视频或其他商业模型。
- 后续新增音频/美术必须在此表逐项登记：文件名、来源链接、许可类型、作者、是否需要署名。
- 背景音乐已在 `assets/audio/SOURCES.md` 登记生成模型、每首 seed、采用区间、人工处理与许可证位置；提交材料中必须保留“背景音乐由 ACE-Step 1.5 生成”的说明。

## 5. 历史表达

- `content/historical_codex/codex.json` 中每条记录包含 `claim`、`source_name`、`source_url`、`source_excerpt`、`confidence`、`is_fictional`。
- 2026-11-21 已抓取温州博物馆与温州市地方志页面原文，图鉴中的史实条目改为逐字引文（`excerpt_is_paraphrase=false`），核对记录见 `docs/history/sources.md`；正式提交前仍建议人工再复核一次链接可用性。
- 第一章守城战、英雄技能、塔型数值、Boss 名称（如“海寇首领·冯三”）均为虚构演绎，界面与图鉴中标注。
- 不将游戏机制包装为史料；不使用“据史书记载”描述无来源内容。

## 6. 开源与提交

- 仓库与发行版的开源/私有策略由用户在报名时确认；本仓库不预设许可证。
- 提交前需固定 AtomGit commit、导出 Windows 发行版、准备 ≤5 分钟演示视频与至少 3 篇开发日志。
- 任何新增 AI 生成内容，在提交前补登本表。

## 7. 变更记录

| 日期 | 变更 |
|---|---|
| 2026-11-21 | 建立声明；登记灰盒垂直切片的代码/文档生成情况；记录计划中的美术与文案工作流 |
| 2026-11-26 | 回填 Sol ART-002~008 已接入、ART-009/010/011 进行中；Gemini 已改写文案；补充独立审查仍未开工。最终逐文件许可清单仍待提交前定稿 |
| 2026-11-27 | ART-009~013 全部接入；ACE-Step 1.5 生成 10 首背景音乐并登记模型、seed、许可证与人工处理；待用户试听验收 |
