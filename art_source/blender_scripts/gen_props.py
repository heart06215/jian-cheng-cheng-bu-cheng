"""生成 B 包场景道具（TASK-ART-001-B）。

运行：
    blender --background --python art_source/blender_scripts/gen_props.py
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402

from voxel_common import PALETTE, VoxelBuilder, color, export_asset, reset_scene  # noqa: E402

P = PALETTE


def build_house(asset_id: str, wall: str, roof: str, width: float = 4.6, depth: float = 4.6, height: float = 2.7) -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, height * 0.5), (width, depth, height), color(wall))
    b.box((0.0, 0.0, height + 0.12), (width + 0.7, depth + 0.7, 0.24), color(P["darkwood"]))
    b.box((0.0, 0.0, height + 0.5), (width + 0.5, depth + 0.5, 0.55), color(roof))
    b.box((0.0, 0.0, height + 0.95), (width - 0.4, depth - 0.4, 0.5), color(roof))
    b.box((0.0, 0.0, height + 1.35), (width - 1.6, depth - 1.6, 0.45), color(roof))
    # 门与窗
    b.box((0.0, -depth * 0.5 - 0.03, 0.85), (0.95, 0.12, 1.7), color(P["darkwood"]))
    for x in (-1.3, 1.3):
        b.box((x, -depth * 0.5 - 0.03, 1.65), (0.7, 0.1, 0.6), color(P["ink"]))
        b.box((x, -depth * 0.5 - 0.06, 1.65), (0.78, 0.04, 0.08), color(P["gold"]))
    # 檐下木柱
    for x in (-width * 0.42, width * 0.42):
        b.box((x, -depth * 0.42, height * 0.5), (0.18, 0.18, height), color(P["darkwood"]))
    mesh = b.build(asset_id)
    export_asset(asset_id, "prop", "gen_props.py", [mesh], [], f"assets/glb/fort/{asset_id}.glb", "民居")


def build_city_hall() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 1.8), (9.0, 6.0, 3.6), color(P["cloth"]))
    b.box((0.0, 0.0, 3.7), (10.2, 7.0, 0.35), color(P["darkwood"]))
    b.box((0.0, 0.0, 4.15), (8.6, 5.6, 0.65), color(P["tile"]))
    b.box((0.0, 0.0, 4.7), (6.4, 4.0, 0.55), color(P["tile"]))
    b.box((0.0, 0.0, 5.2), (3.6, 2.4, 0.45), color(P["darkstone"]))
    for x in (-3.4, -1.3, 1.3, 3.4):
        b.box((x, -3.05, 1.7), (0.35, 0.35, 3.4), color(P["banner"]))
    b.box((0.0, -3.02, 0.95), (1.5, 0.14, 1.9), color(P["darkwood"]))
    b.box((0.0, -3.1, 2.85), (2.2, 0.12, 0.5), color(P["gold"]))
    mesh = b.build("city_hall")
    export_asset("city_hall", "prop", "gen_props.py", [mesh], [], "assets/glb/fort/city_hall.glb", "宗祠/大堂（游戏化）")


def build_tree(asset_id: str, leaf: str, tall: bool = False) -> None:
    reset_scene()
    b = VoxelBuilder()
    trunk_height = 2.4 if tall else 1.9
    b.box((0.0, 0.0, trunk_height * 0.5), (0.42, 0.42, trunk_height), color(P["wood"]))
    base = trunk_height + 0.3
    b.box((0.0, 0.0, base), (2.4, 2.4, 1.6), color(leaf))
    b.box((0.0, 0.0, base + 1.1), (1.8, 1.8, 1.4), color(leaf))
    b.box((0.0, 0.0, base + 2.0), (1.0, 1.0, 1.0), color(leaf))
    mesh = b.build(asset_id)
    export_asset(asset_id, "prop", "gen_props.py", [mesh], [], f"assets/glb/props/{asset_id}.glb", "树")


def build_rock() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.45), (1.6, 1.3, 0.9), color(P["darkstone"]))
    b.box((0.35, 0.1, 1.0), (1.0, 0.9, 0.5), color(P["stone"]))
    b.box((-0.5, -0.15, 0.8), (0.7, 0.7, 0.45), color(P["stone"]))
    mesh = b.build("rock_a")
    export_asset("rock_a", "prop", "gen_props.py", [mesh], [], "assets/glb/props/rock_a.glb", "岩石")


def build_barricade() -> None:
    reset_scene()
    b = VoxelBuilder()
    for x in (-1.0, 1.0):
        b.box((x, 0.0, 0.55), (0.2, 0.2, 1.1), color(P["darkwood"]))
    b.box((0.0, 0.0, 0.85), (2.4, 0.18, 0.18), color(P["wood"]))
    b.box((0.0, 0.0, 0.5), (2.4, 0.18, 0.18), color(P["wood"]))
    b.box((0.6, 0.0, 0.68), (0.18, 0.18, 1.5), color(P["darkwood"]))
    b.box((-0.6, 0.0, 0.68), (0.18, 0.18, 1.5), color(P["darkwood"]))
    mesh = b.build("barricade")
    export_asset("barricade", "prop", "gen_props.py", [mesh], [], "assets/glb/props/barricade.glb", "拒马")


def build_banner() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 1.6), (0.12, 0.12, 3.2), color(P["darkwood"]))
    b.box((0.0, 0.0, 3.15), (0.12, 0.12, 0.12), color(P["gold"]))
    b.box((0.62, 0.0, 2.45), (1.2, 0.08, 1.2), color(P["banner"]))
    b.box((0.62, -0.02, 2.95), (1.3, 0.1, 0.16), color(P["gold"]))
    mesh = b.build("banner")
    export_asset("banner", "prop", "gen_props.py", [mesh], [], "assets/glb/props/banner.glb", "战旗")


def build_cart() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.8), (2.0, 1.2, 0.7), color(P["wood"]))
    b.box((0.0, 0.0, 1.2), (1.8, 1.0, 0.2), color(P["earth"]))
    for x in (-0.8, 0.8):
        b.box((x, 0.0, 0.35), (0.5, 0.16, 0.5), color(P["darkwood"]))
    b.box((0.0, -0.8, 0.55), (0.12, 0.5, 0.12), color(P["darkwood"]))
    mesh = b.build("cart")
    export_asset("cart", "prop", "gen_props.py", [mesh], [], "assets/glb/props/cart.glb", "粮车")


def build_well() -> None:
    reset_scene()
    b = VoxelBuilder()
    for x, y in ((-0.7, -0.7), (0.7, -0.7), (-0.7, 0.7), (0.7, 0.7)):
        b.box((x, y, 0.5), (0.3, 0.3, 1.0), color(P["stone"]))
    b.box((0.0, 0.0, 0.15), (1.5, 1.5, 0.3), color(P["water"]))
    b.box((0.0, 0.0, 1.05), (1.8, 1.8, 0.12), color(P["wood"]))
    b.box((0.0, 0.0, 1.55), (0.14, 0.14, 1.0), color(P["darkwood"]))
    mesh = b.build("well")
    export_asset("well", "prop", "gen_props.py", [mesh], [], "assets/glb/props/well.glb", "水井")


def build_field_patch() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.06), (4.0, 4.0, 0.12), color(P["earth"]))
    for i in range(5):
        b.box((0.0, -1.5 + i * 0.75, 0.22), (3.6, 0.22, 0.24), color(P["field"]))
    mesh = b.build("field_patch")
    export_asset("field_patch", "prop", "gen_props.py", [mesh], [], "assets/glb/props/field_patch.glb", "城内农田")


def main() -> None:
    build_house("house_a", P["cloth"], P["tile"])
    build_house("house_b", P["stone"], P["tile"])
    build_house("house_c", P["earth"], P["darkwood"], 5.2, 4.2, 2.4)
    build_city_hall()
    build_tree("tree_a", P["field"])
    build_tree("tree_b", P["darkgreen"], tall=True)
    build_rock()
    build_barricade()
    build_banner()
    build_cart()
    build_well()
    build_field_patch()
    print("[gen_props] done")


if __name__ == "__main__":
    main()
