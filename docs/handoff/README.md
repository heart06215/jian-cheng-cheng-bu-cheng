# 外包与协作任务索引

> **所有 Agent 开工前必读：** [`OWNER_DIRECTIVES.md`](OWNER_DIRECTIVES.md)（用户指令、产品方向、分工与不要做的事）。

本目录存放“主开发不擅长 / 必须并行”的工作包。每个工作包都可以整份复制给对应 AI 或协作者。

| 工作包 | 接收方 | 文件 | 状态 |
|---|---|---|---|
| 战斗、弹道、局内强化和战斗特效 | DeepSeek（主开发） | [执行指南](deepseek_combat_upgrade_guide.md) · [复核状态](../qa/deepseek_combat_review.md) | P0 已修，R09–R14 大部分收尾；缺两组构筑对照与录屏 |
| UI、玩法机制和首局易上手性优化 | DeepSeek（主开发） | [`deepseek_gameplay_polish.md`](deepseek_gameplay_polish.md) | 已完成多轮优化；ON-05 真人试玩仍缺 |
| 短时试玩流程与第一印象打磨（2026-11-26） | DeepSeek（主开发） | [`deepseek_short_session_polish.md`](deepseek_short_session_polish.md) | 已完成（`POL-01`～`POL-07` + 战略模式友军号令） |
| 试玩反馈与修复清单 v1.3（2026-11-28，28 项） | DeepSeek + Sol | [`playtest_feedback_v1_3.md`](playtest_feedback_v1_3.md) | **28 项已全部落地**：含无尽模式；剩余为真人试玩调参与可选横向扩建 |
| Sol 试玩反馈美术任务（2026-11-28） | Sol（GPT-6.2） | [`sol_playtest_v1_3_art_tasks.md`](sol_playtest_v1_3_art_tasks.md) | P0 已交付并接入；可选任务待定 |
| Sol 地面 / 技能图标 / 技能特效（2026-12-03） | Sol（GPT-6.2） | [sol_ground_skills_vfx.md](sol_ground_skills_vfx.md) | 待交付；P0 地面+图标，P1 特效 |
| 体素美术（角色/敌人/Boss/城墙/塔/道具/特效/2D） | GPT-6.2 Sol | [`astra_voxel_assets.md`](astra_voxel_assets.md) | **ART-002~008 已交付接入；当前 TASK-ART-009/010/011：Boss、苗刀、连击、VFX** |
| 章节文案、Boss 文案、图鉴、UI 短文案 | **Gemini（当前）** | [`narrative_copy_gemini.md`](narrative_copy_gemini.md) · [`flash_copywriting.md`](flash_copywriting.md) | **已改写 `content/narrative`、`chapters`、`bosses`；DeepSeek 不覆盖文案文件** |
| 音效（后续换开源库） + ≤5 分钟演示视频 | 视频待指派 | [`audio_and_trailer.md`](audio_and_trailer.md) | 音效已降密度并完成 CC0 替换；视频未做 |
| 美学/设计/UI 整体提升 | Opus 5.5 | [`opus55_aesthetic_ui.md`](opus55_aesthetic_ui.md) | 已交付多轮 UI 报告；主开发已接入并补跑测试 |
| 独立审查（规则/性能/许可/历史表达） | 独立 AI 审查者 | 见 `docs/qa/test_matrix.md` | 部分规则/性能复核已由 DeepSeek 自查；独立第三方审查仍未开工 |

## 交接规则（所有工作包通用）

1. 先读 `docs/contracts/asset_contract.md` 与 `docs/TECH.md`，再动手。
2. 只改自己工作包范围内的文件；不得无说明重写项目。
3. 每个交付必须带：任务号、变更文件清单、复现命令、已知问题。
4. 历史相关文字必须区分“史实 / 虚构演绎”，不得新编史实。
5. **交付目录必须带空 `.gdignore`**，避免 Godot 扫描交付副本产生重复 UID、打断主工程导入。
6. 主开发负责最终合并与验收；验收结论写回任务文档。

## 当前技术现实

- 游戏已可完整游玩一场：章节 → **3D 城池点击经营（建筑升级/招募/塔型/主武器）** → 决战（英雄/战略双模式、敌潮、Boss、三选一强化）→ 结算 → 局外成长。
- 角色/敌人/Boss/塔/英雄/城池/道具的模型路径已接入，`.glb` 放入即自动替换灰盒；ART-009/010/011 的独立 Boss、苗刀、连击与部分 VFX 仍待 Sol。
- 音效已使用 Kenney/Freesound CC0；小兵近战无声，塔/UI 低音量节流；测试退出显式释放播放器。建模归 Sol，UI/美学归 Opus，主开发负责代码集成。
