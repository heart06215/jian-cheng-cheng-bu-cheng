"""像素3D永昌堡：民居/宗祠/花树（TASK-ART-001 风格升级）。

运行：
    blender --background --python art_source/blender_scripts/gen_diorama.py

所有几何为轴对齐方块，屋顶用阶梯体素，不做斜面/低模。
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy  # noqa: E402

from voxel_common import PALETTE, VoxelBuilder, color, export_asset, reset_scene  # noqa: E402

P = PALETTE
# 参考图的明代海防/夜市色板：奶油墙、深蓝瓦、暖窗、粉花树。
C = {
    "wall": "#D8C9A8",
    "wall_light": "#E8DDC4",
    "wall_shadow": "#B5A585",
    "stone": "#5C6570",
    "stone_dark": "#3B4652",
    "roof": "#1E3440",
    "roof_light": "#2D4C57",
    "roof_edge": "#12232C",
    "wood": "#4A3222",
    "wood_dark": "#2A1B12",
    "window": "#FFD27A",
    "window_hot": "#FFF0B0",
    "pink": "#F0AFC2",
    "pink_light": "#FFD0DC",
    "pink_dark": "#B96F86",
    "leaf": "#4D6B3F",
    "leaf_dark": "#31452C",
    "water": "#2A5360",
    "gold": "#C9A24A",
}


def _beam(b: VoxelBuilder, x: float, y: float, z: float, sx: float, sy: float, sz: float) -> None:
    b.box((x, y, z), (sx, sy, sz), color(C["wood"]))


def _windows(b: VoxelBuilder, width: float, depth: float, height: float, stories: int) -> None:
    # 正面朝 Blender -Y；房子在场景里旋转 PI 后朝向城内镜头。
    front = -depth * 0.5 - 0.045
    for floor in range(stories):
        z = 1.05 + floor * 1.35
        for x in (-width * 0.27, width * 0.27):
            b.box((x, front, z), (0.65, 0.08, 0.72), color(C["window"]))
            b.box((x, front - 0.02, z + 0.34), (0.82, 0.05, 0.08), color(C["wood_dark"]))
            b.box((x, front - 0.02, z - 0.34), (0.82, 0.05, 0.08), color(C["wood_dark"]))
            b.box((x, front - 0.02, z), (0.08, 0.05, 0.7), color(C["wood_dark"]))
            # 窗内一点更亮的芯，夜间像灯火
            b.box((x, front - 0.045, z), (0.3, 0.035, 0.36), color(C["window_hot"]))
    # 侧窗，增加巷子里的层次
    for floor in range(stories):
        z = 1.05 + floor * 1.35
        for side in (-1.0, 1.0):
            b.box((side * (width * 0.5 + 0.04), -0.1, z), (0.08, 0.55, 0.6), color(C["window"]))


def _roof(b: VoxelBuilder, width: float, depth: float, base_z: float, tiers: int = 3) -> None:
    # 阶梯瓦顶：每层都是方块，不是斜面。
    b.box((0.0, 0.0, base_z), (width + 1.15, depth + 1.15, 0.22), color(C["roof_edge"]))
    for tier in range(tiers):
        w = width + 0.55 - tier * 0.72
        d = depth + 0.55 - tier * 0.72
        z = base_z + 0.28 + tier * 0.3
        b.box((0.0, 0.0, z), (max(w, 1.2), max(d, 1.2), 0.28), color(C["roof"] if tier % 2 == 0 else C["roof_light"]))
        # 瓦垄/檐口
        b.box((0.0, 0.0, z + 0.16), (max(w * 0.78, 0.8), max(d * 0.78, 0.8), 0.06), color(C["roof_edge"]))
    b.box((0.0, 0.0, base_z + 0.28 + tiers * 0.3), (max(width * 0.24, 0.7), max(depth * 0.24, 0.7), 0.22), color(C["roof_light"]))
    # 两端小翘角（仍是方块）
    for side in (-1.0, 1.0):
        b.box((side * (width * 0.5 + 0.48), 0.0, base_z + 0.25), (0.24, depth + 1.0, 0.16), color(C["gold"]))


def build_house(asset_id: str, width: float, depth: float, height: float, stories: int, shop: bool = False) -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.2), (width + 0.45, depth + 0.45, 0.4), color(C["stone"]))
    b.box((0.0, 0.0, 0.48), (width + 0.15, depth + 0.15, 0.18), color(C["stone_dark"]))
    b.box((0.0, 0.0, 0.7 + height * 0.5), (width, depth, height), color(C["wall"]))
    # 墙脚与木构架
    b.box((0.0, 0.0, 0.72), (width + 0.08, depth + 0.08, 0.16), color(C["wood_dark"]))
    for x in (-width * 0.46, width * 0.46):
        _beam(b, x, -depth * 0.5 - 0.02, height * 0.5 + 0.65, 0.16, 0.12, height)
        _beam(b, x, 0.0, 0.74, 0.2, depth + 0.1, 0.14)
    for floor in range(stories + 1):
        z = 0.75 + floor * (height / max(stories, 1))
        b.box((0.0, -depth * 0.5 - 0.02, z), (width, 0.1, 0.14), color(C["wood"]))
    _windows(b, width, depth, height, stories)
    # 门与门楣
    b.box((0.0, -depth * 0.5 - 0.06, 1.0), (0.95, 0.12, 1.75), color(C["wood_dark"]))
    b.box((0.0, -depth * 0.5 - 0.1, 1.95), (1.3, 0.08, 0.14), color(C["gold"]))
    b.box((0.0, -depth * 0.5 - 0.1, 0.15), (1.25, 0.1, 0.12), color(C["stone"]))
    if shop:
        # 临街布棚：木柱 + 布面，全部方块
        b.box((0.0, -depth * 0.5 - 0.75, 1.95), (width * 0.78, 1.35, 0.12), color(C["wood"]))
        b.box((0.0, -depth * 0.5 - 0.75, 2.02), (width * 0.7, 1.15, 0.06), color(C["brown"] if "brown" in C else C["wood"]))
        for x in (-width * 0.34, width * 0.34):
            b.box((x, -depth * 0.5 - 1.35, 1.15), (0.14, 0.14, 1.7), color(C["wood_dark"]))
    _roof(b, width, depth, height + 0.7, 3 if stories == 1 else 4)
    # 檐下灯笼：暖色方块
    for side in (-1.0, 1.0):
        b.box((side * width * 0.36, -depth * 0.5 - 0.28, height + 0.35), (0.24, 0.24, 0.5), color(C["window"]))
        b.box((side * width * 0.36, -depth * 0.5 - 0.28, height + 0.62), (0.3, 0.3, 0.08), color(C["gold"]))
    mesh = b.build(asset_id)
    export_asset(asset_id, "fort", "gen_diorama.py", [mesh], [], f"assets/glb/fort/{asset_id}.glb", "像素3D民居：奶油墙、深蓝阶梯瓦顶、暖窗、木构")


def build_city_hall() -> None:
    reset_scene()
    b = VoxelBuilder()
    w, d, h = 9.0, 6.0, 4.2
    b.box((0.0, 0.0, 0.3), (w + 1.0, d + 1.0, 0.6), color(C["stone"]))
    b.box((0.0, 0.0, 0.65), (w + 0.6, d + 0.6, 0.18), color(C["stone_dark"]))
    b.box((0.0, 0.0, 0.7 + h * 0.5), (w, d, h), color(C["wall_light"]))
    for x in (-3.7, -1.25, 1.25, 3.7):
        b.box((x, -d * 0.5 - 0.05, 1.7), (0.3, 0.3, 3.4), color(C["wood"]))
    for floor in range(3):
        z = 0.8 + floor * 1.3
        b.box((0.0, -d * 0.5 - 0.02, z), (w, 0.12, 0.16), color(C["wood"]))
    _windows(b, w, d, h, 2)
    b.box((0.0, -d * 0.5 - 0.1, 1.2), (1.6, 0.14, 2.2), color(C["wood_dark"]))
    b.box((0.0, -d * 0.5 - 0.18, 2.8), (2.4, 0.12, 0.42), color(C["gold"]))
    # 宗祠牌匾
    b.box((0.0, -d * 0.5 - 0.20, 3.45), (2.8, 0.1, 0.5), color(C["window_hot"]))
    _roof(b, w, d, h + 0.7, 5)
    # 后部高塔/重檐
    b.box((0.0, 1.4, h + 2.25), (4.4, 3.6, 2.1), color(C["wall"]))
    _windows(b, 4.4, 3.6, 2.1, 1)
    _roof(b, 4.4, 3.6, h + 3.35, 3)
    # 灯笼
    for side in (-1.0, 1.0):
        b.box((side * 3.0, -d * 0.5 - 0.28, 3.1), (0.34, 0.34, 0.8), color(C["window"]))
    mesh = b.build("city_hall")
    export_asset("city_hall", "fort", "gen_diorama.py", [mesh], [], "assets/glb/fort/city_hall.glb", "像素3D宗祠：重檐深蓝瓦顶、暖窗、木柱")


def build_tree(asset_id: str, pink: bool) -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 1.25), (0.5, 0.5, 2.5), color(C["wood_dark"]))
    for dx, dy in ((-0.65, 0.0), (0.65, 0.0), (0.0, -0.55), (0.0, 0.55)):
        b.box((dx, dy, 2.55), (0.32, 0.32, 1.2), color(C["wood"]))
    canopy = C["pink"] if pink else C["leaf"]
    canopy_light = C["pink_light"] if pink else C["leaf"]
    canopy_dark = C["pink_dark"] if pink else C["leaf_dark"]
    # 阶梯花冠：多组方块，避免球体/锥体。
    clusters = [
        (0.0, 0.0, 3.35, 2.6, 2.6, 1.1, canopy),
        (-1.0, 0.2, 3.0, 1.5, 1.6, 0.9, canopy_light),
        (1.0, -0.2, 3.1, 1.5, 1.5, 0.9, canopy_dark),
        (0.0, 1.0, 3.15, 1.7, 1.3, 0.8, canopy),
        (0.0, -1.0, 3.2, 1.6, 1.4, 0.8, canopy_light),
        (-0.6, -1.0, 3.8, 1.2, 1.1, 0.7, canopy_light),
        (0.7, 1.0, 3.9, 1.2, 1.0, 0.7, canopy),
        (0.0, 0.0, 4.35, 1.5, 1.4, 0.7, canopy_light),
    ]
    for x, y, z, sx, sy, sz, col in clusters:
        b.box((x, y, z), (sx, sy, sz), color(col))
    # 花簇亮点
    for x, y, z in [(-1.6, 0.8, 3.7), (1.4, -0.9, 4.0), (0.2, 1.2, 4.4), (-0.4, -1.1, 4.3)]:
        b.box((x, y, z), (0.42, 0.42, 0.42), color(C["pink_light"] if pink else C["leaf"]))
    mesh = b.build(asset_id)
    export_asset(asset_id, "prop", "gen_diorama.py", [mesh], [], f"assets/glb/props/{asset_id}.glb", "像素3D花树：阶梯花冠、深木树干")




def build_waterfall() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 岩壁/阶梯水口 + 下方水池；水柱用多段方块，不用透明面。
    b.box((0.0, 0.0, 0.35), (3.2, 2.0, 0.7), color(C["stone"]))
    for side in (-1.0, 1.0):
        b.box((side * 1.35, 0.0, 2.6), (0.5, 2.2, 4.8), color(C["stone_dark"]))
        b.box((side * 1.35, 0.0, 5.05), (0.9, 2.4, 0.35), color(C["stone"]))
    # 阶梯水面
    for i in range(7):
        z = 4.2 - i * 0.5
        width = 1.5 + i * 0.08
        b.box((0.0, 0.0, z), (width, 0.7, 0.45), color(C["water"]))
        if i % 2 == 0:
            b.box((0.0, -0.2, z + 0.24), (width * 0.8, 0.18, 0.08), color("#B7D7D8"))
    b.box((0.0, 0.0, 0.55), (3.8, 2.6, 0.14), color(C["water"]))
    for x in (-1.2, 0.0, 1.2):
        b.box((x, 0.0, 0.72), (0.3, 0.3, 0.12), color("#B7D7D8"))
    mesh = b.build("waterfall")
    export_asset("waterfall", "fort", "gen_diorama.py", [mesh], [],
                 "assets/glb/fort/waterfall.glb", "像素3D阶梯瀑布：岩壁、水柱、白沫与水池")


def build_smithy() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.3), (4.4, 3.8, 0.6), color(C["stone_dark"]))
    b.box((0.0, 0.0, 1.65), (3.6, 3.0, 2.7), color(C["wall_shadow"]))
    b.box((-1.1, 0.0, 3.2), (1.0, 1.4, 1.2), color(C["stone"]))
    b.box((-1.1, 0.0, 4.05), (0.8, 1.1, 0.4), color(C["stone_dark"]))
    b.box((0.0, -1.55, 1.1), (1.3, 0.1, 1.7), color(C["wood_dark"]))
    b.box((0.9, -1.55, 1.3), (0.9, 0.1, 0.9), color(C["window"]))
    b.box((0.9, -1.6, 1.3), (0.5, 0.04, 0.5), color(C["window_hot"]))
    _roof(b, 3.6, 3.0, 3.1, 2)
    mesh = b.build("smithy")
    export_asset("smithy", "fort", "gen_diorama.py", [mesh], [],
                 "assets/glb/fort/smithy.glb", "像素3D铁匠铺：石基、木墙、暖炉与烟囱")


def build_granary() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.35), (4.4, 3.6, 0.7), color(C["stone"]))
    for x in (-1.7, 1.7):
        b.box((x, 0.0, 1.8), (0.28, 0.28, 3.6), color(C["wood_dark"]))
    b.box((0.0, 0.0, 2.2), (3.4, 2.8, 1.8), color(C["wood"]))
    b.box((0.0, 0.0, 3.25), (3.7, 3.1, 0.3), color(C["wood_dark"]))
    _roof(b, 3.5, 3.0, 3.55, 2)
    b.box((0.0, -1.45, 1.4), (1.4, 0.1, 1.5), color(C["wood_dark"]))
    mesh = b.build("granary")
    export_asset("granary", "fort", "gen_diorama.py", [mesh], [],
                 "assets/glb/fort/granary.glb", "像素3D粮仓：石基、木仓、阶梯瓦顶")


def build_watchtower() -> None:
    reset_scene()
    b = VoxelBuilder()
    b.box((0.0, 0.0, 0.35), (3.2, 3.2, 0.7), color(C["stone"]))
    for x, y in ((-1.1, -1.1), (1.1, -1.1), (-1.1, 1.1), (1.1, 1.1)):
        b.box((x, y, 2.2), (0.28, 0.28, 4.4), color(C["wood_dark"]))
    for z in (1.2, 2.6, 4.0):
        b.box((0.0, 0.0, z), (2.8, 2.8, 0.18), color(C["wood"]))
    b.box((0.0, 0.0, 4.5), (3.2, 3.2, 0.35), color(C["wood_dark"]))
    b.box((0.0, 0.0, 5.05), (2.6, 2.6, 0.5), color(C["roof"]))
    b.box((0.0, 0.0, 5.45), (1.8, 1.8, 0.3), color(C["roof_light"]))
    b.box((0.0, -1.25, 4.8), (0.8, 0.1, 0.45), color(C["window"]))
    mesh = b.build("watchtower")
    export_asset("watchtower", "fort", "gen_diorama.py", [mesh], [],
                 "assets/glb/fort/watchtower.glb", "像素3D望楼：石基、木构、阶梯檐")


def main() -> None:
    build_house("house_a", 4.8, 4.6, 3.0, 2)
    build_house("house_b", 4.8, 4.6, 2.5, 1, shop=True)
    build_house("house_c", 5.0, 4.7, 3.2, 2)
    build_city_hall()
    build_tree("tree_a", True)
    build_tree("tree_b", False)
    build_waterfall()
    build_smithy()
    build_granary()
    build_watchtower()


if __name__ == "__main__":
    main()
