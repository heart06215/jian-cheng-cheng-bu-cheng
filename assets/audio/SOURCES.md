# 音效来源与许可

> 本轮起，战斗/UI 音效改用 Kenney 与 Freesound 的 CC0 素材；旧的项目自制程序化音效已移除。
> 音乐仍为项目自制（见 `docs/AI_USAGE_AND_ASSET_LICENSES.md`）。
> 原始下载文件保存在 `_source/`，游戏实际加载的是 `sfx/*.ogg`。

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

## 3. 使用原则

- 当前只保留低频关键反馈：英雄命中、技能、闪避、城防、塔发射（0.32 s 节流）、强化/Boss/胜负、UI 点击（0.08 s 节流）。
- **小兵近战不播放音效**；塔发射/UI 点击音量也压到最低一档。
- 音效文件可替换，但必须保持 CC0/可商用许可并更新本文件。
- 不要把 Freesound 预览文件当作“已购买/独家”；它们只是 CC0 预览，足够本项目使用。
