"""手搓像素3D英雄武器（TASK-ART-001 扩展）。

运行：
    blender --background --python art_source/blender_scripts/gen_weapons.py

握把中心在原点，刃/杆朝 Blender -Y；全部轴对齐方块。
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402

from voxel_common import PALETTE, VoxelBuilder, color, export_asset, reset_scene  # noqa: E402

P = PALETTE
C = {
    "blade": "#B8B7AE", "blade_light": "#E3E0D1", "blade_dark": "#6B6A63",
    "iron": "#6E6A63", "gold": "#C9A24A", "wood": "#6B4B32",
    "darkwood": "#3F2C1E", "leather": "#8A6A46", "red": "#A23A2F",
    "string": "#C9BE9E", "match": "#C06A32",
}


def build_sword() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 握把/柄头/护手
    b.box((0.0, 0.08, 0.0), (0.08, 0.22, 0.08), color(C["leather"]))
    b.box((0.0, 0.23, 0.0), (0.13, 0.06, 0.13), color(C["gold"]))
    b.box((0.0, -0.08, 0.0), (0.38, 0.07, 0.1), color(C["gold"]))
    b.box((0.0, -0.13, 0.0), (0.12, 0.06, 0.12), color(C["iron"]))
    # 刀身：分段收尖，带脊线
    b.box((0.0, -0.5, 0.0), (0.12, 0.7, 0.055), color(C["blade"]))
    b.box((0.0, -0.85, 0.0), (0.09, 0.12, 0.05), color(C["blade_light"]))
    b.box((0.0, -0.93, 0.0), (0.05, 0.1, 0.045), color(C["blade_dark"]))
    b.box((0.0, -0.52, 0.035), (0.035, 0.62, 0.012), color(C["blade_light"]))
    # 刀鞘挂环
    b.box((0.11, -0.1, 0.0), (0.06, 0.06, 0.06), color(C["gold"]))
    mesh = b.build("hero_sword")
    export_asset("hero_sword", "weapon", "gen_weapons.py", [mesh], [],
                 "assets/glb/weapons/hero_sword.glb", "像素3D腰刀：握把原点，刀尖 -Y")


def build_spear() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.0), (0.055, 2.1, 0.055), color(C["wood"]))
    b.box((0.0, 0.0, 0.0), (0.075, 0.28, 0.075), color(C["leather"]))
    b.box((0.0, 1.12, 0.0), (0.09, 0.12, 0.09), color(C["iron"]))
    # 叶形枪头：阶梯方块
    b.box((0.0, -1.2, 0.0), (0.15, 0.28, 0.07), color(C["blade"]))
    b.box((0.0, -1.38, 0.0), (0.1, 0.18, 0.06), color(C["blade_light"]))
    b.box((0.0, -1.5, 0.0), (0.055, 0.12, 0.05), color(C["blade_dark"]))
    # 红缨
    for x in (-0.08, 0.0, 0.08):
        b.box((x, -1.02, 0.0), (0.06, 0.18, 0.07), color(C["red"]))
    mesh = b.build("hero_spear")
    export_asset("hero_spear", "weapon", "gen_weapons.py", [mesh], [],
                 "assets/glb/weapons/hero_spear.glb", "像素3D长枪：木杆、叶形枪头、红缨")


def build_bow() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 握把
    b.box((0.0, 0.0, 0.0), (0.1, 0.3, 0.12), color(C["leather"]))
    # 上下反曲弓臂：用多段方块拼出弧线
    for side, sign in (("up", -1.0), ("down", 1.0)):
        b.box((0.0, sign * 0.25, 0.0), (0.08, 0.32, 0.1), color(C["wood"]))
        b.box((0.06, sign * 0.52, 0.0), (0.08, 0.3, 0.09), color(C["wood"]))
        b.box((0.14, sign * 0.75, 0.0), (0.08, 0.24, 0.08), color(C["darkwood"]))
        b.box((0.2, sign * 0.9, 0.0), (0.06, 0.12, 0.06), color(C["gold"]))
    # 弓弦
    b.box((0.16, 0.0, 0.0), (0.018, 1.65, 0.018), color(C["string"]))
    # 箭台
    b.box((-0.09, 0.0, 0.0), (0.14, 0.1, 0.08), color(C["iron"]))
    mesh = b.build("hero_bow")
    export_asset("hero_bow", "weapon", "gen_weapons.py", [mesh], [],
                 "assets/glb/weapons/hero_bow.glb", "像素3D反曲弓：多段弓臂、弓弦、箭台")


def build_firelance() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 木托
    b.box((0.0, 0.2, 0.0), (0.14, 0.7, 0.16), color(C["wood"]))
    b.box((0.0, 0.48, 0.0), (0.16, 0.18, 0.18), color(C["darkwood"]))
    # 铳管与加固环
    b.box((0.0, -0.42, 0.0), (0.11, 1.0, 0.11), color(C["iron"]))
    b.box((0.0, -0.95, 0.0), (0.16, 0.16, 0.16), color(C["blade_dark"]))
    for y in (-0.15, -0.45, -0.75):
        b.box((0.0, y, 0.0), (0.15, 0.06, 0.15), color(C["gold"]))
    # 扳机、火绳
    b.box((0.0, 0.1, -0.12), (0.06, 0.12, 0.06), color(C["iron"]))
    b.box((0.13, 0.12, 0.0), (0.03, 0.18, 0.03), color(C["match"]))
    b.box((0.13, 0.23, 0.0), (0.06, 0.08, 0.06), color(C["red"]))
    mesh = b.build("hero_firelance")
    export_asset("hero_firelance", "weapon", "gen_weapons.py", [mesh], [],
                 "assets/glb/weapons/hero_firelance.glb", "像素3D火铳：木托、铳管、加固环、火绳")


def main() -> None:
    build_sword()
    build_spear()
    build_bow()
    build_firelance()


if __name__ == "__main__":
    main()
