"""生成像素3D战场补充件：箭矢 + 战场地面（TASK-ART-001 扩展）。

运行：
    blender --background --python art_source/blender_scripts/gen_battlefield.py

所有几何都是轴对齐长方体，符合像素3D门禁。
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402

from voxel_common import PALETTE, VoxelBuilder, color, export_asset, reset_scene  # noqa: E402

P = PALETTE


def build_arrow() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 箭杆沿 Blender -Y 指向前方；导出后为 Godot +Z。
    b.box((0.0, 0.0, 0.0), (0.055, 1.02, 0.055), color(P["wood"]))
    # 箭头：阶梯方块，禁止锥形。
    b.box((0.0, -0.45, 0.0), (0.10, 0.12, 0.055), color(P["iron"]))
    b.box((0.0, -0.54, 0.0), (0.065, 0.08, 0.05), color(P["stone"]))
    b.box((0.0, -0.39, 0.0), (0.13, 0.06, 0.11), color(P["gold"]))
    # 尾羽：左右两片，最后一段留出箭槽。
    for x in (-0.065, 0.065):
        b.box((x, 0.34, 0.0), (0.11, 0.22, 0.02), color(P["banner"]))
        b.box((x, 0.43, 0.0), (0.08, 0.06, 0.02), color(P["cloth"]))
    b.box((0.0, 0.42, 0.0), (0.07, 0.12, 0.07), color(P["darkwood"]))
    # 握位/缠绳，帮助在远处读出“箭”。
    b.box((0.0, 0.04, 0.0), (0.08, 0.12, 0.08), color(P["leather"]))
    mesh = b.build("arrow")
    export_asset(
        "arrow", "prop", "gen_battlefield.py", [mesh], [],
        "assets/glb/props/arrow.glb",
        "像素3D箭矢：木杆、铁镞、朱羽；全部轴对齐方块",
    )


def build_battlefield_ground() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 只做叠在旧地面着色器上的细节，不覆盖整块地面/道路，避免把战场压成一块平色。
    for x in (-17.2, 17.2):
        b.box((x, 0.0, 0.08), (0.6, 60.0, 0.08), color("#3A4148"))
    for x in (-2.0, 2.0):
        b.box((x, 0.0, 0.07), (0.28, 57.0, 0.035), color(P["darkwood"]))
    for z in (-22.0, -10.0, 4.0, 18.0, 29.0):
        b.box((0.0, z, 0.075), (31.0, 0.18, 0.035), color("#3A4148"))
    rng = __import__("random").Random(1559)
    for i in range(26):
        side = -1.0 if i % 2 == 0 else 1.0
        x = side * rng.uniform(18.0, 23.0)
        y = rng.uniform(-29.0, 29.0)
        b.box((x, y, 0.10), (0.7, 0.7, 0.2), color(P["darkgreen"]))
        if i % 4 == 0:
            b.box((x + 0.2, y - 0.2, 0.24), (0.22, 0.22, 0.26), color(P["field"]))
    for i in range(14):
        x = rng.uniform(-15.0, 15.0)
        y = rng.uniform(-26.0, 26.0)
        b.box((x, y, 0.13), (rng.uniform(0.3, 0.6), rng.uniform(0.3, 0.6), 0.12), color("#3A4148"))
    for i in range(8):
        x = rng.uniform(-20.0, 20.0)
        y = rng.uniform(-27.0, 27.0)
        b.box((x, y, 0.13), (rng.uniform(0.7, 1.4), 0.12, 0.14), color(P["wood"]))
    for x, y in [(-8.0, 12.0), (11.0, -6.0), (-4.0, 23.0)]:
        b.box((x, y, 0.085), (2.8, 1.2, 0.04), color("#1B3F4A"))
    for z in (-15.0, 8.0, 22.0):
        b.box((0.0, z, 0.09), (0.9, 2.2, 0.02), color("#3A4148"))
    mesh = b.build("battlefield_ground")
    export_asset(
        "battlefield_ground", "fort", "gen_battlefield.py", [mesh], [],
        "assets/glb/fort/battlefield_ground.glb",
        "像素3D战场细节：车辙、草块、碎石、断木与浅水洼；叠在旧地面着色器上，全部轴对齐方块",
    )


def main() -> None:
    build_arrow()
    build_battlefield_ground()


if __name__ == "__main__":
    main()
