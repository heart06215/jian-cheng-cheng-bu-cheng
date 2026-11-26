# Opus 5.5 更新检查（2026-11-23）

> 范围：工作区里 Opus 5.5 未提交的 UI/美学改动 + `docs/handoff/opus55_aesthetic_ui_report.md`
> 结论：**方向和画面质量明显提升，但当前版本不能原样交付**；有 3 个关键 UI 文件是 0 字节，主菜单/设置/图鉴/整军议事会直接解析失败。已先恢复旧实现让游戏能跑，Opus 的这三块需要补交。

---

## 1. 做得好的部分

实际截图（`.screenshots/`）：

- `01_main_menu.png`：夜景城楼、月亮/远山/灯笼、单一朱砂主按钮；比旧版强很多。
- `02_chapters.png`：三张战报卡，史实/虚构边界、目标、时长、史料注记层级清楚。
- `02b_tech_tree.png`：从长画布改成“分支页签 + 当支线画布 + 详情卷宗”，可读性大幅提升。
- `03_preparation.png`：3D 城池匾额、悬停/选中、缩放/环视、河流/桥/功能建筑分区，已经从“调试标记”变成游戏界面。
- `04a_battle_start.png`、`05_battle_strategy.png`：战斗 HUD 层级更清楚，城防/倒计时/Boss/模式不再互相抢。
- `07_results.png`：胜负情绪、评分大数字、永久点、战报明细，明显不再像数据表。
- `06_upgrade_picker.png`：强化卡统一为漆木/朱砂风格，数字键提示。

这些改动应保留，作为后续 UI 基线。

---

## 2. 当前阻塞

### 2.1 三个文件被清空（P0）

工作区里：

- `scripts/ui/settings_panel.gd`：**0 字节**
- `scripts/ui/codex_panel.gd`：**0 字节**
- `scripts/ui/upgrade_overlay.gd`：**0 字节**

后果：

- `SettingsPanel.open()` / `CodexPanel.open()` / `UpgradeOverlay.open()` 不存在。
- 主菜单打开设置/图鉴、备战整军议事、战斗 HUD 设置按钮会解析失败。
- `scene_smoke` 直接报 `Static function "open()" not found`.

**已临时处理：** 从上一提交恢复这三个文件，游戏重新可运行、场景冒烟 58 通过；但恢复的是旧风格，不是 Opus 报告里说的“第三轮弹层统一”。

**Opus 需要补交：**
- 用新的 `UIKit.modal_frame / upgrade_card` 重写这三个面板；
- 或明确告诉主开发“放弃重写，保留旧版”，不要交 0 字节文件。

### 2.2 Opus 改动范围比“只做 UI”大

- `scripts/world/fort_builder.gd`：删除了 8 栋民居和城内两条水渠，重排整城布局；这是**场景设计**改动，不只是 UI。
- `content`/场景坐标、`city_prep` 点击点也跟着改了。
- 这套布局与 Astra 文档 §3.2 已对齐，方向合理，但需要用户确认“城内取消民居、只保留功能/地标建筑”这个设计决定。

### 2.3 旧/新风格混用

- 主菜单、章节、科技、战斗 HUD、结算：Opus 新风格。
- 设置、图鉴、整军议事：仍是旧面板（因为文件为空后恢复）。
- 玩家会在同一游戏里看到两套明显不同的视觉语言。

### 2.4 小问题

- 章节卡教程标签曾回到“教程关 · 剧情杀”；已改为“教程关 · 史实结局”，并改为“史实结局 / 王沛、王德战死”。
- 结果页 QA 截图显示“战局编号 0”；真实局有种子，但建议 seed=0 时隐藏该行。
- `opus55_aesthetic_ui_report.md` 是未跟踪文件；建议保留为交付报告，但不要当验收结论。

---

## 3. 已做的兼容修复

- 恢复 `settings_panel.gd` / `codex_panel.gd` / `upgrade_overlay.gd` 旧实现，先让游戏能启动和跑测试。
- 保留 Opus 的主菜单/章节/科技/3D 城池/战斗 HUD/结算改动（未提交，待用户确认）。
- 修正章节教程标签为玩家口径。
- 在 Astra 文档重新补上用户原话“城池的下面要靠河”。

---

## 4. 建议给 Opus 的下一步

1. 先补回三个 0 字节面板，再谈新风格；不要交空文件。
2. 用 `UIKit.modal_frame` / `upgrade_card` 统一设置、图鉴、整军议事。
3. 确认是否保留“城内取消民居”的布局；如果保留，补民居时代的旧截图对照。
4. seed=0 时隐藏战局编号。
5. 交付后让主开发跑：
   ```text
   Godot --headless --path . --quit-after 500 res://tests/test_runner.tscn
   Godot --headless --path . --quit-after 1800 res://tests/scene_smoke.tscn
   Godot --headless --path . --quit-after 3200 res://tests/combat_rules.tscn
   Godot --path . --resolution 1600x900 res://tests/visual_check.tscn
   ```

---

## 5. 当前判定

**不通过原始合并**：3 个空文件 + 风格混用 + 未确认的城池布局改动。

**修复空文件后可以通过第一轮 UI 基线**：主菜单、章节、科技、3D 城池、战斗 HUD、结算已达到明显高于旧版的水平。

> **2026-11-26 关闭说明：** 三个 0 字节面板已不存在（`main_menu.gd` / `settings_panel.gd` / `codex_panel.gd` 均非空）；主开发已跑通三项测试与 `visual_check`。本判定保留为历史审查记录，当前 UI 状态见 `docs/qa/test_matrix.md`。
