"""像素3D城墙/防御塔三材质套件（TASK-ART-001 扩展）。

运行：
    blender --background --python art_source/blender_scripts/gen_walls.py

材质：
- wood：木栅/木构塔
- earth：夯土/土墙
- stone：石砌/石塔
所有几何均为轴对齐长方体；不生成斜面/圆柱。
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402

from voxel_common import PALETTE, VoxelBuilder, color, export_asset, reset_scene  # noqa: E402

P = PALETTE

MAT = {
    "wood": {
        "main": "#6B4B32", "light": "#8A6240", "dark": "#3F2C1E",
        "accent": "#C9A24A", "base": "#7A7468",
    },
    "earth": {
        "main": "#A98A5B", "light": "#C0A374", "dark": "#6B5637",
        "accent": "#8A6A46", "base": "#7A7468",
    },
    "stone": {
        "main": "#6B6A64", "light": "#85827A", "dark": "#45443F",
        "accent": "#C9A24A", "base": "#55534D",
    },
}


def _wall_wood(b: VoxelBuilder, m: dict) -> None:
    b.box((0.0, 0.0, 0.35), (8.0, 2.4, 0.7), color(m["base"]))
    # 竖向木栅
    for i in range(11):
        x = -3.75 + i * 0.75
        b.box((x, 0.0, 3.1), (0.5, 2.0, 5.0), color(m["main"] if i % 2 == 0 else m["light"]))
        b.box((x, 0.0, 5.55), (0.62, 2.05, 0.18), color(m["dark"]))
    # 横向支撑/走道
    b.box((0.0, 0.0, 3.9), (8.0, 2.05, 0.22), color(m["dark"]))
    b.box((0.0, 0.0, 4.45), (8.2, 2.25, 0.18), color(m["light"]))
    for side in (-1.0, 1.0):
        b.box((side * 3.3, 0.0, 2.6), (0.22, 2.25, 3.4), color(m["dark"]))
    # 木垛口
    for x in (-3.0, -1.0, 1.0, 3.0):
        b.box((x, 0.0, 5.9), (0.7, 2.1, 0.75), color(m["main"]))
    # 斜撑改为阶梯方块
    for side in (-1.0, 1.0):
        for step in range(3):
            b.box((side * (2.5 - step * 0.45), 0.0, 1.2 + step * 0.85), (0.2, 2.25, 0.55), color(m["dark"]))


def _wall_earth(b: VoxelBuilder, m: dict) -> None:
    b.box((0.0, 0.0, 0.3), (8.0, 2.4, 0.6), color(m["base"]))
    # 夯土分层：每层错缝
    for layer in range(6):
        z = 0.75 + layer * 0.78
        off = 0.2 if layer % 2 == 0 else -0.2
        b.box((off, 0.0, z), (7.9, 2.1, 0.72), color(m["main"] if layer % 2 == 0 else m["light"]))
        b.box((0.0, 0.0, z + 0.38), (8.0, 2.14, 0.06), color(m["dark"]))
    # 木桩/拉结
    for x in (-3.6, -1.2, 1.2, 3.6):
        b.box((x, -1.08, 3.1), (0.22, 0.2, 5.0), color(m["accent"]))
    b.box((0.0, 0.0, 4.3), (8.0, 2.16, 0.18), color(m["dark"]))
    for x in (-3.0, -1.0, 1.0, 3.0):
        b.box((x, 0.0, 5.55), (0.75, 2.1, 0.9), color(m["main"]))


def _wall_stone(b: VoxelBuilder, m: dict) -> None:
    # 石砌墙段：错缝石块 + 城垛
    for layer in range(8):
        z = 0.55 + layer * 0.68
        off = 0.22 if layer % 2 == 0 else -0.22
        b.box((0.0, 0.0, z), (8.0, 2.1, 0.64), color(m["main"] if layer % 2 == 0 else m["light"]))
        b.box((off, -1.07, z), (7.2, 0.12, 0.1), color(m["dark"]))
    b.box((0.0, 0.0, 4.7), (8.2, 2.3, 0.18), color(m["light"]))
    for x in (-3.0, -1.0, 1.0, 3.0):
        b.box((x, 0.0, 5.35), (0.8, 2.1, 1.0), color(m["main"]))
        b.box((x, 0.0, 5.9), (0.6, 2.1, 0.3), color(m["light"]))




def build_damaged_wall(material: str) -> None:
    reset_scene()
    b = VoxelBuilder()
    m = MAT[material]
    # 保留完整墙脚，顶部做阶梯式坍口；材质不同，破损方式不同。
    b.box((0.0, 0.0, 0.85), (8.0, 2.2, 1.7), color(m["base"] if material != "wood" else m["main"]))
    if material == "wood":
        for i in (0, 1, 3, 4, 6, 7):
            x = -3.5 + i
            b.box((x, 0.0, 2.4), (0.5, 1.9, 1.5), color(m["main"] if i % 2 == 0 else m["light"]))
        for x in (-1.1, 2.2):
            b.box((x, 0.0, 1.9), (0.3, 0.3, 2.4), color(m["dark"]))
    elif material == "earth":
        for i in range(7):
            if i in (2, 4):
                continue
            x = -3.2 + i
            b.box((x, 0.0, 2.1), (0.95, 2.0, 1.0), color(m["main"] if i % 2 == 0 else m["light"]))
        b.box((-0.5, -1.05, 2.9), (0.2, 0.2, 0.8), color(m["accent"]))
    else:
        for i in range(8):
            if i in (1, 3, 6):
                continue
            x = -3.5 + i
            b.box((x, 0.0, 2.1), (0.9, 1.8, 1.0), color(m["main"] if i % 2 == 0 else m["light"]))
        b.box((1.2, 0.0, 2.9), (0.8, 1.8, 0.35), color(m["light"]))
    # 墙脚碎石/断木
    for x in (-2.8, -1.0, 0.8, 2.6):
        b.box((x, -1.2, 0.3), (0.8, 0.5, 0.7), color(m["dark"]))
    mesh = b.build("wall_" + material + "_damaged")
    export_asset(
        "wall_" + material + "_damaged", "fort", "gen_walls.py", [mesh], [],
        f"assets/glb/fort/wall_{material}_damaged.glb",
        f"像素3D破损{'木' if material == 'wood' else '土' if material == 'earth' else '石'}墙：阶梯坍口与墙脚碎石",
    )


def build_wall(material: str) -> None:
    reset_scene()
    b = VoxelBuilder()
    if material == "wood":
        _wall_wood(b, MAT[material])
    elif material == "earth":
        _wall_earth(b, MAT[material])
    else:
        _wall_stone(b, MAT[material])
    mesh = b.build("wall_" + material)
    export_asset(
        "wall_" + material, "fort", "gen_walls.py", [mesh], [],
        f"assets/glb/fort/wall_{material}.glb",
        f"像素3D{'木' if material == 'wood' else '土' if material == 'earth' else '石'}墙：8×6×2.2m，轴对齐方块",
    )


def _tower_base(b: VoxelBuilder, material: str) -> None:
    m = MAT[material]
    if material == "wood":
        for x, y in ((-1.3, -1.3), (1.3, -1.3), (-1.3, 1.3), (1.3, 1.3)):
            b.box((x, y, 1.5), (0.32, 0.32, 3.0), color(m["dark"]))
        b.box((0.0, 0.0, 0.4), (3.4, 3.4, 0.8), color(m["base"]))
        b.box((0.0, 0.0, 3.0), (3.2, 3.2, 0.3), color(m["main"]))
        b.box((0.0, 0.0, 3.5), (2.8, 2.8, 0.22), color(m["light"]))
        for side in (-1.0, 1.0):
            b.box((side * 1.55, 0.0, 2.8), (0.18, 3.1, 0.2), color(m["dark"]))
    elif material == "earth":
        b.box((0.0, 0.0, 0.4), (3.7, 3.7, 0.8), color(m["base"]))
        for layer in range(5):
            z = 1.0 + layer * 0.55
            b.box((0.0, 0.0, z), (3.0, 3.0, 0.5), color(m["main"] if layer % 2 == 0 else m["light"]))
        b.box((0.0, 0.0, 3.4), (3.5, 3.5, 0.25), color(m["dark"]))
        b.box((0.0, 0.0, 3.75), (3.1, 3.1, 0.25), color(m["light"]))
    else:
        b.box((0.0, 0.0, 0.4), (3.8, 3.8, 0.8), color(m["base"]))
        for layer in range(6):
            z = 0.95 + layer * 0.45
            b.box((0.0, 0.0, z), (3.2, 3.2, 0.4), color(m["main"] if layer % 2 == 0 else m["light"]))
        b.box((0.0, 0.0, 3.45), (3.6, 3.6, 0.25), color(m["dark"]))
        b.box((0.0, 0.0, 3.8), (3.2, 3.2, 0.25), color(m["light"]))


def _tower_top(b: VoxelBuilder, material: str, type_id: str) -> None:
    m = MAT[material]
    # 统一木/石塔顶；深蓝瓦只用于 stone，土/木用深木/茅草色。
    roof = "#1E3440" if material == "stone" else MAT[material]["dark"]
    b.box((0.0, 0.0, 4.55), (3.8, 3.8, 0.22), color(roof))
    b.box((0.0, 0.0, 4.85), (3.2, 3.2, 0.24), color(MAT[material]["light"] if material != "stone" else "#2D4C57"))
    b.box((0.0, 0.0, 5.12), (2.4, 2.4, 0.2), color(roof))
    if type_id == "bow":
        b.box((0.0, 0.0, 5.45), (2.6, 0.32, 0.18), color(m["dark"]))
        b.box((0.0, 0.0, 5.45), (0.18, 0.75, 0.2), color(m["accent"]))
        for side in (-1.0, 1.0):
            b.box((side * 1.15, 0.0, 4.9), (0.3, 3.2, 0.3), color(m["dark"]))
    elif type_id == "cannon":
        b.box((0.0, -0.2, 5.15), (1.0, 2.0, 0.8), color(m["dark"]))
        b.box((0.0, -1.3, 5.2), (0.48, 1.3, 0.48), color(m["accent"]))
        b.box((0.0, 0.25, 5.2), (0.9, 1.0, 0.55), color(m["main"]))
    else:
        for x in (-0.45, 0.0, 0.45):
            b.box((x, -0.9, 5.2), (0.23, 1.5, 0.23), color(m["accent"]))
        b.box((0.0, 0.0, 5.15), (1.2, 2.0, 0.6), color(m["main"]))
    # 角落灯笼
    for x, y in ((-1.35, -1.35), (1.35, -1.35)):
        b.box((x, y, 4.15), (0.24, 0.24, 0.5), color(P["gold"]))


def build_tower(material: str, type_id: str) -> None:
    reset_scene()
    b = VoxelBuilder()
    _tower_base(b, material)
    _tower_top(b, material, type_id)
    mesh = b.build(f"tower_{type_id}_{material}")
    export_asset(
        f"tower_{type_id}_{material}", "tower", "gen_walls.py", [mesh], ["idle", "fire"],
        f"assets/glb/towers/tower_{type_id}_{material}.glb",
        f"像素3D{ '木' if material == 'wood' else '土' if material == 'earth' else '石' }塔/{type_id}：轴对齐方块",
    )


def main() -> None:
    for material in ("wood", "earth", "stone"):
        build_wall(material)
        build_damaged_wall(material)
        for type_id in ("bow", "cannon", "firelance"):
            build_tower(material, type_id)


if __name__ == "__main__":
    main()
