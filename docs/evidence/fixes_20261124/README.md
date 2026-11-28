# 2026-11-24 问题清单修复证据

对应清单：`docs/qa/issues_for_deepseek_20261123.md`

- 代码提交：`abaedd9`
- 清单状态提交：`7d5744c`
- 逻辑测试：**266 通过 / 0 失败**
- 场景冒烟：**58 通过 / 0 失败**
- 战斗规则：**67 通过 / 0 失败**
- Windows 包：`builds/windows/yongchang.exe`（本地构建，不入库）
- SHA256：`6997fc1b8a892e10222b0d790aa6c1be0d1e30d797f5dce6a74dcede888e1580`

## 截图

| 文件 | 用于 |
|---|---|
| `01_main_menu.png` | ART-005 Sol 首页背景 + 菜单可读性 |
| `02_chapters.png` | P2-03 战局编号输入框完整可见 |
| `02b_tech_tree.png` | P2-01 科技树深蓝背景 |
| `03_preparation.png` | P0-05 城池镜头、P0-06 匾额、P1-01 点位；Sol ART-003 城池模型；兵营旁专属校场方阵 |
| `03d_collected.png` | P1-02 三座产能建筑收取后顶栏显示 `+N` |
| `03b_barracks.png` | P1-37 点将卡、属性预览、军阵双色条、+1/募5 |
| `03g_tower.png` | 投矛塔改为弓箭塔；空塔基只能先建弓箭塔；防御塔双路线 |
| `13_cutscene.png` | P1-19 / P1-28 三章开场过场（ch01 5 句） |
| `15_art005_upgrade.png` | ART-005 `vfx_upgrade` 木架/金块/彩纸升级特效（测试位） |
| `03a_hover.png` | 建筑轮廓悬停微光；名称标签常态显示 |
| `03g_tower.png` | P1-21 空塔基建造菜单；防御塔双路线 |
| `03e_wall.png` | P1-04 城墙等级/费用/逐级按钮 |
| `03f_wall_upgraded.png` | P1-04 木墙升级后立即刷新 |
| `04a_battle_start.png` | P0-01 官道/田畦；P1-05 首帧敌军 8；主将 2400 HP；P1-25 城墙/塔遮挡虚化 |
| `04_battle_hero.png` | P0-01/P0-02/P1-07 英雄模式、阵营环、无大白光；Sol 单位/特效 |
| `09b_fx_showcase.png` | Sol `vfx_explosion` / 灼烧 / 火铳命中碎屑 |
| `09_fx_showcase.png` | ART-007 `vfx_slash` 前向刀光 |
| `06_upgrade_picker.png` | 卡牌宽度 300、描述最多 4 行；趣味卡三选一 |
| `17_soul_echo.png` | 透明白色武魂残影 |
| `05_battle_strategy.png` | P0-02/P2-05 战略模式阵营区分、降雾；P1-29 镜头拉近；Boss 300% 体型与 HUD 血条 |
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
- 英雄模式隐藏系统鼠标，鼠标移动控制朝向；Tab 切战略模式并恢复指针。
- ART-005/006 首页、过场、头像、图标、升级特效、火铳三件已接入。
- 英雄默认朝向与受击缩放累积修复。

## 2026-11-25 批次

- ART-007 刀光、ART-008 长枪双手突刺与枪风已接入；长枪模型替换为新攻击动画。
- 主将 2400 HP、移速 4.8；友军 570/780/372/420；兵营 +1 / 募 5。
- 三章开场过场、Gemini 文案、Boss 韧性条、战略镜头拉近、城墙/塔遮挡虚化。

## 2026-11-24 夜 ART-005/006 接入

- 首页背景、4 张过场插画、4 个头像、4 个资源图标已接入；`13_cutscene.png`。
- `vfx_upgrade`、`proj_bullet`、`vfx_muzzle_smoke`、`vfx_gun_hit` 已接入建筑升级、火器手/火铳主将/三眼火铳塔。
- 近战刀光仍是临时扁平扇形，已把 `TASK-ART-007` 写入 Sol 文档；新 `vfx_slash.glb` 到位后代码自动优先加载。

## 2026-11-26 收尾批次

- 逻辑 **519** / 场景 **86** / 战斗规则 **72** 全通过；三套测试退出无音频资源泄漏。
- 新增：存档 v2 迁移、伤害数字固定池、远景人群降频、自动画质、色盲友好、ch02 水门侧袭、图鉴 24 条。
- 本次没有新增截图；上述功能以自动测试与代码路径为证据。

## 未完成/保留

- P1-06 单位动画 10 秒视频未生成：代码侧补了 `AnimationPlayer.playback_default_blend_time = 0.1`，攻击/受击/死亡逻辑已有；录屏验收仍需人工操作。
- P2-04 全量手写 `Color(...)` 换 token：本轮 WONTFIX，避免大范围样式回归。
- P3 交付项（AtomGit、视频、报名、互评等）仍由用户/后续专项执行；ART-009/010/011 仍待 Sol。
