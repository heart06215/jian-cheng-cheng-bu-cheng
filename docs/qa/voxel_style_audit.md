# 体素风格事故复盘：ART-002 低多边形批次

> 日期：2026-11-22 ｜ 触发：用户发现游戏从“像素风 3D”变成“多边形 3D”
> 结论：**不是引擎或渲染问题，是 Astra 的 ART-002 资产把方块体素替换成了低多边形挤出网格。该批次已退回，游戏恢复 TASK-ART-001 体素基线。**

---

## 1. 现象与证据

- 游戏内英雄、兵种、城墙、城门、民居、塔从方块体素变成斜面/倒角/锥形肢体。
- ART-002 生成脚本 `art_source/blender_scripts/art002_mesh.py` 使用 `tessellate_polygon` 与任意角度挤出面；这不是体素管线。
- `art_source/asset_manifest.csv` 中 ART-002 行标注 `OpenAI Codex / Blender`、`TASK-ART-002`、50 件 `delivered`；其中建筑出现斜屋面、三角山墙、圆弧门洞。
- 交付说明 `README_delivery.md` 明确写“两层青灰瓦檐、翘脊、石券洞”等，这些都是多边形/曲面造型。

## 2. 处理

1. 备份 ART-002 低多边形批次：
   `（本机临时目录，未纳入仓库）`
   包含该批 `assets/glb`、`art_source`、`renders`、`clipping_checks`、`assets/textures`、`README_delivery.md`。
2. 从 Git 恢复 TASK-ART-001 的体素资产到 `assets/glb`，恢复 `art_source` 的体素脚本/清单。
3. 移除工程内的 ART-002 低多边形新资产，避免被 `content/*.json` 自动加载。
4. 重新运行视觉检查：`docs/evidence/ui/1600x900/10_voxel_restore.png` 显示方块英雄、方块兵种与体素地面已恢复。
5. 更新任务书与契约，加入“轴对齐体素”硬门禁；Astra 必须重做，不能把低模再交回来。

## 3. 硬门禁（已写入任务书/契约）

- 所有可见几何必须由轴对齐长方体/方块组成。
- 三角化后每个面法线只能沿 ±X/±Y/±Z；斜面、倒角、圆柱、圆锥、锥形肢体、任意角度三角面一律拒收。
- 屋顶/拱门/旗面褶皱用阶梯方块近似，不允许一个斜面三角形代替。
- 平直着色；禁止平滑着色、模糊贴图、PBR 反射。
- 必须交 `validate_voxel_style.py`，逐面检查并以非 0 退出报告失败。
- 必须交正面/侧面/俯视三张正交渲染，能看出阶梯结构。

## 4. 当前状态

- **游戏已恢复体素基线**，不是最终美术；英雄/兵种仍是 200–400 面方块人。
- Astra 的 ART-002 精修没有接受，后续需要按新门禁重做。
- `wall_damaged`、`gate_damaged`、`rubble`、LOD 等新增文件也已随低模批次移出，尚未接入；修完风格后再接。
- Windows 包需要在本轮恢复后重新导出，不能继续用低模快照。
