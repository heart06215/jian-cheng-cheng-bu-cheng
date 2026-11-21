"""生成 A 包城防与防御塔（TASK-ART-001）。

运行：
    blender --background --python art_source/blender_scripts/gen_structures.py
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy

from voxel_common import (  # noqa: E402
    PALETTE, VoxelBuilder, build_armature, color, export_asset, make_action, reset_scene,
)

P = PALETTE


def build_wall_kit() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 8 m 长墙段，正面 -Y
    b.box((0.0, 0.0, 3.0), (8.0, 2.2, 6.0), color(P["stone"]))
    b.box((0.0, -1.08, 2.2), (8.0, 0.08, 4.2), color(P["darkstone"]))
    # 城垛
    for i in range(3):
        b.box((-2.7 + i * 2.7, -0.5, 6.45), (1.2, 1.2, 0.9), color(P["darkstone"]))
    # 内侧步道与女墙
    b.box((0.0, 0.7, 5.55), (8.0, 0.9, 0.3), color(P["stone"]))
    b.box((0.0, 1.02, 6.1), (8.0, 0.25, 0.8), color(P["darkstone"]))
    # 砖缝装饰
    for i in range(4):
        b.box((-3.0 + i * 2.0, -1.13, 4.2), (1.4, 0.04, 0.18), color(P["darkstone"]))
    mesh = b.build("wall_kit")
    export_asset("wall_kit", "fort", "gen_structures.py", [mesh], [],
                 "assets/glb/fort/wall_kit.glb", "8×6×2.2 m 可拼接墙段")


def build_gate() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 两侧墩台
    for x in (-3.5, 3.5):
        b.box((x, 0.0, 3.9), (2.2, 3.2, 7.8), color(P["stone"]))
        b.box((x, -1.7, 3.9), (2.2, 0.12, 7.8), color(P["darkstone"]))
    # 门洞上方墙身
    b.box((0.0, 0.0, 6.9), (9.0, 3.0, 1.8), color(P["stone"]))
    # 门扇（内外两面）
    b.box((0.0, -1.5, 2.3), (4.6, 0.2, 4.6), color(P["darkwood"]))
    b.box((0.0, 1.5, 2.3), (4.6, 0.2, 4.6), color(P["darkwood"]))
    for i in range(3):
        b.box((0.0, -1.64, 1.2 + i * 1.4), (4.8, 0.1, 0.18), color(P["iron"]))
        b.box((0.0, 1.64, 1.2 + i * 1.4), (4.8, 0.1, 0.18), color(P["iron"]))
    # 门楼屋檐
    b.box((0.0, 0.0, 8.2), (10.4, 4.0, 0.45), color(P["darkwood"]))
    b.box((0.0, 0.0, 8.6), (8.6, 3.0, 0.4), color(P["tile"]))
    # 门额（简化木牌）
    b.box((0.0, -1.7, 6.4), (3.2, 0.12, 0.9), color(P["wood"]))
    # 旗杆
    b.box((-4.2, 0.0, 9.6), (0.16, 0.16, 2.4), color(P["darkwood"]))
    b.box((-3.2, 0.0, 10.4), (1.9, 0.1, 1.0), color(P["banner"]))
    mesh = b.build("gate")
    export_asset("gate", "fort", "gen_structures.py", [mesh], [],
                 "assets/glb/fort/gate.glb", "城门与门楼，正面 -Y")


def build_bastion() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.6), (4.0, 4.0, 1.2), color(P["stone"]))
    b.box((0.0, 0.0, 1.25), (4.4, 4.4, 0.15), color(P["darkstone"]))
    mesh = b.build("bastion")
    export_asset("bastion", "fort", "gen_structures.py", [mesh], [],
                 "assets/glb/fort/bastion.glb", "敌台/塔基座")


def build_ground_tile() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, -0.1), (4.0, 4.0, 0.2), color(P["field"]))
    b.box((0.0, 0.0, 0.01), (3.2, 0.7, 0.02), color(P["earth"]))
    mesh = b.build("ground_tile")
    export_asset("ground_tile", "fort", "gen_structures.py", [mesh], [],
                 "assets/glb/fort/ground_tile.glb", "4×4 m 地面地块")


def build_tower(asset_id: str, kind: str) -> None:
    reset_scene()
    b = VoxelBuilder()
    if kind == "bow":
        b.box((0.0, 0.0, 0.5), (3.0, 3.0, 1.0), color(P["stone"]), "root")
        b.box((0.0, 0.0, 2.7), (1.8, 1.8, 3.4), color(P["wood"]), "root")
        b.box((0.0, 0.0, 4.55), (2.6, 2.6, 0.5), color(P["darkwood"]), "top")
        b.box((0.0, 0.0, 5.05), (2.9, 2.9, 0.4), color(P["tile"]), "top")
        b.box((0.0, 0.0, 5.45), (2.2, 2.2, 0.4), color(P["tile"]), "top")
        b.box((0.0, 0.0, 5.8), (1.4, 1.4, 0.3), color(P["tile"]), "top")
        b.box((0.0, -1.1, 4.9), (2.0, 0.15, 0.5), color(P["darkstone"]), "top")
        b.box((1.1, 0.0, 6.0), (0.12, 0.12, 2.0), color(P["darkwood"]), "top")
        b.box((1.7, 0.0, 6.6), (1.1, 0.08, 0.7), color(P["banner"]), "top")
        height = 6.0
    elif kind == "cannon":
        b.box((0.0, 0.0, 0.6), (3.2, 3.2, 1.2), color(P["stone"]), "root")
        b.box((0.0, 0.0, 1.9), (2.2, 2.2, 1.4), color(P["iron"]), "root")
        b.box((0.0, -0.9, 2.4), (0.8, 2.6, 0.8), color(P["darkstone"]), "top")
        b.box((0.0, -2.3, 2.4), (1.0, 0.35, 1.0), color(P["iron"]), "top")
        for x in (-1.3, 1.3):
            b.box((x, 0.0, 1.0), (0.35, 2.2, 1.0), color(P["darkwood"]), "root")
        b.box((0.0, 0.0, 3.0), (2.4, 2.4, 0.35), color(P["tile"]), "top")
        height = 4.0
    else:
        b.box((0.0, 0.0, 0.45), (2.8, 2.8, 0.9), color(P["stone"]), "root")
        b.box((0.0, 0.0, 2.6), (1.5, 1.5, 3.4), color(P["wood"]), "root")
        b.box((0.0, 0.0, 4.4), (2.1, 2.1, 0.4), color(P["darkwood"]), "top")
        b.box((0.0, -0.9, 4.2), (0.45, 2.2, 0.45), color(P["iron"]), "top")
        b.box((0.0, -2.0, 4.2), (0.7, 0.3, 0.7), color(P["darkstone"]), "top")
        b.box((0.9, 0.0, 5.1), (0.1, 0.1, 1.8), color(P["darkwood"]), "top")
        b.box((1.4, 0.0, 5.6), (0.9, 0.07, 0.6), color(P["banner"]), "top")
        height = 5.2

    mesh = b.build(asset_id)
    bones = [
        ("root", (0, 0, 0), (0, 0, 0.2), None),
        ("top", (0, 0, height * 0.55), (0, 0, height), "root"),
    ]
    armature = build_armature(asset_id, bones, mesh)
    make_action(armature, "idle", [(1, {}), (40, {"top": (0.015, 0.0, 0.0)}), (80, {})])
    make_action(armature, "fire", [
        (1, {}),
        (4, {"top": (-0.18, 0.0, 0.0)}),
        (12, {}),
    ])
    export_asset(asset_id, "tower", "gen_structures.py", [mesh, armature],
                 ["idle", "fire"], f"assets/glb/towers/{asset_id}.glb", f"{kind} 塔，含 fire 动作")


def main() -> None:
    build_wall_kit()
    build_gate()
    build_bastion()
    build_ground_tile()
    build_tower("tower_bow", "bow")
    build_tower("tower_cannon", "cannon")
    build_tower("tower_firelance", "firelance")
    print("[gen_structures] done")


if __name__ == "__main__":
    main()
