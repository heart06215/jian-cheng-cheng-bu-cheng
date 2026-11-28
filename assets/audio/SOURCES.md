# 音频来源与许可

> 战斗/UI 音效用 Kenney 与 Freesound 的 CC0 素材；背景音乐用 **ACE-Step 1.5** 本地生成。
> 音乐生成参数、seed、循环区间与客观检测见 `docs/handoff/music_acestep.md`、`deliver_MUSIC_20261127/README_music.md`。
> 原始下载音效保存在 `_source/`，游戏实际加载的是 `sfx/*.ogg`。

## 1. Kenney Impact Sounds

- 包名：Impact Sounds（130 assets）
- 作者：Kenney（https://kenney.nl）
- 许可：**CC0 1.0 Universal（公共领域）**
- 来源：https://kenney.nl/assets/impact-sounds
- 下载日期：2026-11-22
- 许可原文：`_source/kenney_impact/License.txt`
- 完整原始包：`_source/kenney_impact/Kenney_Impact_Sounds.zip`（130 个 OGG）

本项目使用并重命名：

| 游戏文件 | 原始文件 | 用途 |
|---|---|---|
| `sfx/sfx_hit_melee.ogg` | `Audio/impactPunch_heavy_000.ogg` | 英雄近战命中/受击 |
| `sfx/sfx_hit_ranged.ogg` | `Audio/impactGeneric_light_000.ogg` | 英雄远程命中/受击 |
| `sfx/sfx_wall_hit.ogg` | `Audio/impactMining_000.ogg` | 城防受击 |
| `sfx/sfx_tower_fire.ogg` | `Audio/impactPlate_heavy_000.ogg` | 塔发射（低音量、节流） |
| `sfx/sfx_ui_click.ogg` | `Audio/impactPlate_light_000.ogg` | UI 点击（低音量、节流） |

## 2. Freesound CC0

以下声音均来自 Freesound，许可为 **Creative Commons 0**。原始预览 MP3 保存在 `_source/freesound/`；游戏文件已用 ffmpeg 裁剪、淡出并转成 48 kHz 单声道 OGG。CC0 不要求署名，此处仍保留作者与链接。

| 游戏文件 | Freesound 标题 / 作者 / ID | 用途 | 处理 |
|---|---|---|---|
| `sfx/sfx_dodge.ogg` | Dodge - [Rpg] 1 / colorsCrimsonTears / 641893 | 闪避 | 0.35 s，尾部 0.1 s 淡出 |
| `sfx/sfx_skill.ogg` | Sword Swing 1 / Nomagician / 840716 | 技能挥砍 | 0.76 s，尾部淡出 |
| `sfx/sfx_attack_swing.ogg` | swing.mp3 / GaussTheWizard / 367182 | 刀/枪近战挥击 | 0.60 s，尾部 0.12 s 淡出 |
| `sfx/sfx_attack_bow.ogg` | Longbow Release 2.wav / saturdaysoundguy / 394179 | 弓/弩释放 | 0.30 s，尾部 0.05 s 淡出 |
| `sfx/sfx_attack_gun.ogg` | Musket Shot.wav / mlsulli / 234869 | 火铳/枪手发射 | 1.15 s，尾部 0.25 s 淡出 |
| `sfx/sfx_upgrade.ogg` | Upgrade 2 / NIKOS34 / 656396 | 强化选择/购买 | 取 0–1.4 s，尾部淡出 |
| `sfx/sfx_boss_enter.ogg` | Gong Brilliant Paiste 32" / JensZygar / 486629 | Boss 登场 | 取 0–3.8 s，尾部淡出 |
| `sfx/sfx_victory.ogg` | Temple Gong 2 / kerozenne / 803159 | 胜利 | 取 0–4.0 s，尾部淡出 |
| `sfx/sfx_defeat.ogg` | Low Gong Hit / Qvantor / 879271 | 失败 | 取 0–3.2 s，尾部淡出 |

链接：

- https://freesound.org/people/colorsCrimsonTears/sounds/641893/
- https://freesound.org/people/Nomagician/sounds/840716/
- https://freesound.org/people/NIKOS34/sounds/656396/
- https://freesound.org/people/JensZygar/sounds/486629/
- https://freesound.org/people/kerozenne/sounds/803159/
- https://freesound.org/people/Qvantor/sounds/879271/
- https://freesound.org/people/GaussTheWizard/sounds/367182/
- https://freesound.org/people/saturdaysoundguy/sounds/394179/
- https://freesound.org/people/mlsulli/sounds/234869/

## 3. 背景音乐（ACE-Step 1.5 生成）

- 生成工具：**ACE-Step 1.5** 官方仓库 `ace-step/ACE-Step-1.5`（代码 MIT）。
- 模型：`acestep-v15-turbo`（2B DiT，int8 weight-only，8 步），**未开 LM**；文本编码器 Qwen3-Embedding-0.6B，官方 VAE。
- 生成日期：2026-11-27；生成硬件：RTX 4050 Laptop 6 GB。
- 模型许可：Hugging Face `ACE-Step/Ace-Step1.5` 标注 **MIT**；模型卡写明生成音乐可用于商业用途，要求使用者自行确认原创性并说明使用了 AI。许可原文与页面截图：`assets/audio/licenses/`、`docs/evidence/audio/ace_step_model_page_20261127.png`。
- 生成方式：纯文本提示词生成，**未使用参考音频**，未喂任何现成音乐；每首的 Caption/Lyrics/参数/seed 见 `deliver_MUSIC_20261127/prompts_music.md`。
- 人工修改：只做循环区间剪切、40 ms 预卷交叉淡化、提示音 0.5 s 尾部淡出、约 −16 LUFS 响度统一、48 kHz 立体声 OGG Vorbis q6 转码；**没有改写旋律或重新编曲**。

| 游戏文件 | 用途 | 源版本 / seed | 采用区间 | 处理 |
|---|---|---|---|---|
| `bgm/bgm_menu.ogg` | 主菜单、章节选择、永昌武库 | v6 / 5461306 | 0:04.76–2:14.64 | 循环，预卷交叉淡化 |
| `bgm/bgm_prep.ogg` | 城池备战 | v7 / 1939807 | 0:11.37–2:30.30 | 循环，预卷交叉淡化 |
| `bgm/bgm_battle_ch01.ogg` | 第一关战斗 | v8 / 8901908 | 0:14.51–2:22.36 | 循环，预卷交叉淡化 |
| `bgm/bgm_battle_ch02.ogg` | 第二关战斗 | v8 / 8259308 | 0:13.98–2:19.42 | 循环，预卷交叉淡化 |
| `bgm/bgm_battle_ch03.ogg` | 第三关战斗 | v7 / 5570307 | 0:03.35–2:14.05 | 循环，预卷交叉淡化 |
| `bgm/bgm_boss.ogg` | Boss 登场后 | v5 / 4460405 | 0:20.48–2:03.09 | 循环，预卷交叉淡化 |
| `bgm/bgm_cutscene_ch01.ogg` | 第一关开场过场 | v13 / 1688513 | 完整 1:47.5 | 不循环，尾部淡出 |
| `bgm/bgm_results.ogg` | 结算页 | v6 / 4129506 | 0:13.50–1:49.50 | 循环，预卷交叉淡化 |
| `bgm/sting_victory.ogg` | 胜利提示音 | v3 / 3756603 | 0:00–0:08.9 | 单次，尾部 0.5 s 淡出 |
| `bgm/sting_defeat.ogg` | 失败提示音 | v4 / 8154804 | 0:00–0:09.3 | 单次，尾部 0.5 s 淡出 |

> 音频由 AI 生成，未经过人耳试听验收；如试听后需要换曲或重剪，替换同名 OGG 即可，代码路径不变。

## 4. 使用原则

- 当前只保留低频关键反馈：英雄命中、技能、闪避、城防、塔发射（0.32 s 节流）、强化/Boss/胜负、UI 点击（0.08 s 节流）。
- **小兵近战不播放音效**；塔发射/UI 点击音量也压到最低一档。
- 音效文件可替换，但必须保持 CC0/可商用许可并更新本文件。
- 不要把 Freesound 预览文件当作“已购买/独家”；它们只是 CC0 预览，足够本项目使用。
