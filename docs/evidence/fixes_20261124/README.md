# 2026-11-24 问题清单修复证据

对应清单：`docs/qa/issues_for_deepseek_20261123.md`

- 代码提交：`2c04efb`
- 清单状态提交：`bd0bde3`
- 逻辑测试：**263 通过 / 0 失败**
- 场景冒烟：**57 通过 / 0 失败**
- 战斗规则：**56 通过 / 0 失败**
- Windows 包：`builds/windows/yongchang.exe`（本地构建，不入库）
- SHA256：`cf23dbe018582847e6874b83010992065446899cbcef355054aaa7757b5e41a6`

## 截图

| 文件 | 用于 |
|---|---|
| `01_main_menu.png` | P2-02 主菜单描述自然换行 |
| `02_chapters.png` | P2-03 战局编号输入框完整可见 |
| `02b_tech_tree.png` | P2-01 科技树深蓝背景 |
| `03_preparation.png` | P0-05 城池镜头、P0-06 匾额、P1-01 点位；Sol ART-003 城池模型 |
| `03d_collected.png` | P1-02 三座产能建筑收取后顶栏显示 `+N` |
| `03g_tower.png` | P1-21 空塔基建造菜单 |
| `03a_hover.png` | 建筑轮廓悬停微光；名称标签常态显示 |
| `03g_tower.png` | 防御塔双路线：土/木/石 × 投矛/弩箭/大炮 |
| `03e_wall.png` | P1-04 城墙等级/费用/逐级按钮 |
| `03f_wall_upgraded.png` | P1-04 木墙升级后立即刷新 |
| `04a_battle_start.png` | P0-01 官道/田畦；P1-05 首帧敌军 8；Shift 疾跑技能格；空塔基 HUD |
| `04_battle_hero.png` | P0-01/P0-02/P1-07 英雄模式、阵营环、无大白光；Sol 单位/特效 |
| `09b_fx_showcase.png` | Sol `vfx_explosion` / 灼烧与命中特效 |
| `05_battle_strategy.png` | P0-02/P2-05 战略模式阵营区分、降雾；Sol 城池模型 |
| `06_upgrade_picker.png` | P2-06 “换一批”次级样式 |
| `07_results.png` | P0-04 坚守时长、隐藏 seed 0、P2-06 累计点 |
| `08_info_panel.png` | P0-03 暂停面板显示“战略 ×0.25” |
| `11_arrow.png` | P1-07 木杆红羽箭，无激光拖尾 |

## 2026-11-24 Sol 资产导入

- ART-003 50 个 GLB + ART-004 75 个 GLB 及 `.glb.import` 已拷入 `assets/glb/`。
- 城池/建筑/城墙/城门/单位/主将/塔/道具模型已加载；主将按武器选择 `hero_with_*`，有 `run` 动画时疾跑用 `run`。
- 主将 Shift 疾跑；`dodge/闪避/KEY_SPACE` 在 `scripts/`、`content/`、`tests/` 搜索为 0。
- ART-004 的爆炸/灼烧/复活/炮弹/火罐已接入战斗；`WorldLOD` 已给城池/城墙/城门接 LOD1，`VoxelModel` 已给单位/主将/敌人/Boss/塔接 LOD1。

## 2026-11-24 晚追加

- 友军 HP×3、价格×2.5、只保留 +1 招募；火器弹速/射程与打击感调整。
- ch02 敌人 `opening/enemy_scale/kill_reference/boss_threshold/enemy_alive_cap` 下调。
- 产能建筑与城墙等级跨关继承；塔位每关空塔基、手动建造、共享城防。
- 设置作弊模式；关底 Boss 卡牌；主城开局三选一；ch01 剧情杀文字回退过场。
- 英雄默认朝向与受击缩放累积修复。

## 未完成/保留

- P1-06 单位动画 10 秒视频未生成：代码侧补了 `AnimationPlayer.playback_default_blend_time = 0.1`，攻击/受击/死亡逻辑已有；录屏验收仍需人工操作。
- P2-04 全量手写 `Color(...)` 换 token：本轮 WONTFIX，避免大范围样式回归。
- P3 交付项（AtomGit、视频、报名、互评等）仍由用户/后续专项执行。
