# 战斗特效与音效密度调整（2026-11-22）

> **历史快照：** ART-007/008 刀光/枪风已接入，Boss/苗刀/五雷等 VFX 仍待 Sol；测试退出资源泄漏已清零。当前状态见 `docs/qa/test_matrix.md`。

> 范围：战斗 VFX、音效触发策略、Astra 建模交接。
> 模型交给 Astra；音效已换 Kenney Impact Sounds + Freesound CC0（见 `assets/audio/SOURCES.md`）。

## 1. 战斗特效

本轮把“命中只有数字和小方块”改成了可读的战斗反馈：

| 效果 | 做法 | 文件 |
|---|---|---|
| 近战刀光 | **ART-007 已接入（0241558）**：`vfx_slash.glb` / `vfx_slash_spin.glb`；文件不存在才回退临时月牙 | `scripts/battle/battle_root.gd::spawn_slash`、`assets/glb/vfx/vfx_slash*.glb` |
| 长枪突刺 | **ART-008 已接入（0241558）**：当前用细长临时枪风；资产到位后 `vfx_spear_thrust.glb` 自动替换 | `scripts/battle/battle_root.gd::spawn_spear_thrust` |
| 命中 | 地面细环 + 中心闪光 + 6 根定向火花；大伤害触发轻微震屏 | `spawn_impact` |
| 伤害数字 | 56px 大字（≥20 伤害）、弹出缩放、上浮延迟淡出 | `spawn_damage_number` |
| 受击闪光 | 英雄/Boss/攻城槌的模型材质短暂自发光；普通杂兵只做缩放+冲击，避免复制 300 份材质 | `scripts/combat/combat_unit.gd::_hit_flash` |
| 状态 | 灼烧/减速单位脚下显示橙色/蓝色脉冲环，首次中状态才创建 | `combat_unit.gd::_update_status_ring` |
| 弹道 | 弹体加光晕与拖尾；重矢更宽更亮 | `scripts/combat/projectile.gd::_build_mesh` |
| 枪口 | 英雄/塔/远程单位发射时生成小闪光 | `battle_root.gd::spawn_muzzle_flash` |
| 爆炸/范围 | 细环冲击波 + 8 块尘土，Boss 大范围额外震屏 | `spawn_aoe_effect` |
| 死亡 | 体素碎块四散 + 旋转缩小；Boss 额外冲击环与震屏 | `spawn_death_burst` |
| 城墙受击 | 墙面粉尘碎块；投射物撞墙时也在命中点生成 | `spawn_wall_dust` |
| 高画质 | 开启低强度 Glow，让自发光火花/刀光有轻微辉光；低画质关闭 | `_setup_environment` |
| 低特效 | `Meta.reduced_vfx` 下火花减半、拖尾关闭、伤害数字关闭 | 多处 |

预算：每帧最多 10 次冲击、12 个伤害数字；低特效再减半。AOE/死亡不受小预算限制但只创建短寿命节点。

## 2. 音效密度

用户反馈“太密集”。本轮直接删除非必要触发，而不是单纯调小音量：

| 处理 | 内容 |
|---|---|
| 删除 | 每个友军/敌人命中的通用 hit 音 |
| 删除 | 每座塔开火的 `tower_fire` |
| 删除 | 所有按钮的 `ui_click` |
| 保留 | 英雄命中/受击（0.14 s 节流）、闪避、技能、城防（0.65 s 节流、-13 dB）、强化、Boss 登场、胜负 |
| 调整 | 音效节流改为**按声音独立计时**，避免城墙与命中互相抢时间片 |

代码：`scripts/core/audio_manager.gd`、`battle_root.gd`、`tower_slot.gd`、`ui_kit.gd`、`settings_panel.gd`。
音效已替换为 Kenney/Freesound CC0 OGG；不要再恢复高频触发。

## 3. 回归与证据

- 逻辑测试：263 通过 / 0 失败。
- 场景冒烟：57 通过 / 0 失败。
- 战斗规则：56 通过 / 0 失败。
- 特效截图：`.screenshots/09_fx_showcase.png`、`09b_fx_showcase.png`（已纳入 `docs/evidence/ui/1280x720/1600x900/1920x1080/`）。
- 150 固定负荷、高画质：约 152 FPS / P95 11.1 ms（当前会话，关闭垂直同步）。
- 300 固定负荷：104–120 FPS / P95 9–15 ms；300 实战：恢复体素基线 + 夜战灯火 + 三档单位/三材质塔后 324.2 FPS / P95 8.33 ms（单轮基准）；Astra 低模快照已暂停。
- 关键修复：把 O(n²) 分离力改为 2.4 m 网格空间哈希（0.12 s 重建），300 人固定负荷从 8 FPS 恢复到 120 FPS 左右。

## 4. Astra 交接

- `docs/handoff/astra_voxel_assets.md` 已重写为当前 `TASK-ART-007`（近战刀光）；
  - 主开发停止手工建模，模型/骨骼/动画/LOD 全部交给 Astra；
  - 明确现有 A/B 包只是基线，必须精修/替换；
  - 新增穿模检查、关键帧渲染、英雄/战略双镜头验收；
  - 统一朝向为 Godot +Z / Blender −Y；
  - 音效不在 Astra 范围，后续用开源库。
