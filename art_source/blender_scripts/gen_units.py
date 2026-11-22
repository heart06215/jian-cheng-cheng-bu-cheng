"""生成 A 包角色与武器（TASK-ART-001）。

运行：
    blender --background --python art_source/blender_scripts/gen_units.py

输出：assets/glb/units/*.glb、assets/glb/enemies/*.glb、assets/glb/bosses/*.glb、assets/glb/weapons/*.glb
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import bpy

from voxel_common import (  # noqa: E402
    PALETTE, VoxelBuilder, build_armature, color, export_asset,
    human_bones, humanoid_actions, make_action, reset_scene, shade,
)

P = PALETTE


def add_weapon(builder: VoxelBuilder, kind: str, scale: float, bone: str = "arm_r") -> None:
    s = scale
    if kind == "sword":
        x = -0.55 * s
        builder.box((x, -0.1 * s, 1.12 * s), (0.1 * s, 0.12 * s, 0.18 * s), color(P["leather"]), bone)
        builder.box((x, -0.12 * s, 1.03 * s), (0.24 * s, 0.08 * s, 0.06 * s), color(P["gold"]), bone)
        builder.box((x, -0.12 * s, 0.7 * s), (0.08 * s, 0.11 * s, 0.64 * s), color(P["iron"]), bone)
        builder.box((x, -0.12 * s, 0.35 * s), (0.05 * s, 0.08 * s, 0.12 * s), color(P["stone"]), bone)
    elif kind == "spear":
        x = -0.56 * s
        builder.box((x, -0.12 * s, 1.1 * s), (0.05 * s, 0.05 * s, 2.15 * s), color(P["wood"]), bone)
        builder.box((x, -0.12 * s, 2.26 * s), (0.09 * s, 0.09 * s, 0.22 * s), color(P["iron"]), bone)
        builder.box((x, -0.12 * s, 1.0 * s), (0.09 * s, 0.09 * s, 0.22 * s), color(P["leather"]), bone)
    elif kind == "bow":
        x = 0.45 * s
        builder.box((x, -0.16 * s, 1.32 * s), (0.06 * s, 0.09 * s, 0.5 * s), color(P["wood"]), bone)
        builder.box((x, -0.16 * s, 0.86 * s), (0.06 * s, 0.09 * s, 0.46 * s), color(P["wood"]), bone)
        builder.box((x - 0.03 * s, -0.09 * s, 1.09 * s), (0.02 * s, 0.02 * s, 1.05 * s), color(P["cloth"]), bone)
    elif kind == "firelance":
        x = -0.45 * s
        builder.box((x, -0.55 * s, 1.02 * s), (0.1 * s, 0.8 * s, 0.12 * s), color(P["iron"]), bone)
        builder.box((x, -0.05 * s, 1.0 * s), (0.13 * s, 0.3 * s, 0.16 * s), color(P["darkwood"]), bone)
        builder.box((x, -1.0 * s, 1.02 * s), (0.14 * s, 0.1 * s, 0.16 * s), color(P["gold"]), bone)
    elif kind == "axe":
        x = -0.5 * s
        builder.box((x, -0.12 * s, 1.18 * s), (0.07 * s, 0.07 * s, 1.3 * s), color(P["darkwood"]), bone)
        builder.box((x, -0.12 * s, 1.62 * s), (0.3 * s, 0.14 * s, 0.36 * s), color(P["iron"]), bone)
        builder.box((x, -0.12 * s, 1.84 * s), (0.34 * s, 0.18 * s, 0.08 * s), color(P["gold"]), bone)


def build_human(
    asset_id: str,
    category: str,
    target_dir: str,
    scale: float,
    body_color: str,
    arm_color: str,
    leg_color: str,
    trim_color: str,
    helmet_color: str,
    weapon: str,
    bone_weapon: str = "arm_r",
    shield: bool = False,
    cape: bool = False,
    horns: bool = False,
    boss: bool = False,
    tier: str = "elite",
    notes: str = "",
) -> None:
    reset_scene()
    b = VoxelBuilder()
    s = scale
    skin = color(P["skin"])
    trim = color(trim_color)
    body = color(body_color)
    arm = color(arm_color)
    leg = color(leg_color)
    helmet = color(helmet_color)

    # 腿：分段 + 靴 + 护膝，留出站立间隙
    for side, bone in ((-1, "leg_r"), (1, "leg_l")):
        b.box((side * 0.14 * s, 0.0, 0.43 * s), (0.2 * s, 0.24 * s, 0.7 * s), leg, bone)
        b.box((side * 0.14 * s, -0.13 * s, 0.45 * s), (0.18 * s, 0.05 * s, 0.12 * s), trim, bone)
        b.box((side * 0.14 * s, -0.02 * s, 0.08 * s), (0.24 * s, 0.32 * s, 0.14 * s), color(P["darkwood"]), bone)
    # 腰、下摆、躯干、胸甲
    b.box((0.0, 0.0, 0.86 * s), (0.42 * s, 0.3 * s, 0.16 * s), color(P["leather"]), "hips")
    b.box((0.0, 0.0, 0.76 * s), (0.46 * s, 0.27 * s, 0.2 * s), shade(body, 0.85), "hips")
    b.box((0.0, 0.0, 1.12 * s), (0.5 * s, 0.3 * s, 0.5 * s), body, "spine")
    b.box((0.0, -0.17 * s, 1.22 * s), (0.36 * s, 0.04 * s, 0.2 * s), trim, "spine")
    b.box((0.0, 0.17 * s, 1.12 * s), (0.44 * s, 0.04 * s, 0.42 * s), shade(body, 0.9), "spine")
    if cape:
        # 窄披风：不遮住手臂与腿，背面用深红与金边提高辨识度
        b.box((0.0, 0.21 * s, 1.06 * s), (0.34 * s, 0.05 * s, 0.6 * s), color(P["banner"]), "spine")
        b.box((0.0, 0.235 * s, 1.34 * s), (0.36 * s, 0.03 * s, 0.07 * s), trim, "spine")
        b.box((0.0, 0.245 * s, 1.06 * s), (0.12 * s, 0.02 * s, 0.12 * s), trim, "spine")
    if shield:
        b.box((0.3 * s, 0.03 * s, 1.02 * s), (0.07 * s, 0.46 * s, 0.66 * s), color(P["wood"]), "arm_l")
        b.box((0.34 * s, 0.03 * s, 1.02 * s), (0.03 * s, 0.32 * s, 0.38 * s), trim, "arm_l")
    # 肩甲 + 手臂（上臂/前臂/手套）
    for side, bone in ((-1, "arm_r"), (1, "arm_l")):
        b.box((side * 0.34 * s, 0.0, 1.36 * s), (0.2 * s, 0.28 * s, 0.14 * s), trim, bone)
        b.box((side * 0.37 * s, 0.0, 1.16 * s), (0.14 * s, 0.2 * s, 0.28 * s), arm, bone)
        b.box((side * 0.37 * s, -0.01 * s, 0.96 * s), (0.12 * s, 0.18 * s, 0.2 * s), shade(arm, 0.92), bone)
        b.box((side * 0.37 * s, -0.02 * s, 0.83 * s), (0.13 * s, 0.16 * s, 0.1 * s), color(P["leather"]), bone)
    # 颈、头、面部、头盔
    b.box((0.0, 0.0, 1.42 * s), (0.16 * s, 0.16 * s, 0.1 * s), skin, "head")
    b.box((0.0, 0.0, 1.56 * s), (0.32 * s, 0.32 * s, 0.3 * s), skin, "head")
    b.box((0.0, -0.165 * s, 1.58 * s), (0.22 * s, 0.02 * s, 0.05 * s), color(P["ink"]), "head")
    b.box((0.0, -0.16 * s, 1.47 * s), (0.12 * s, 0.02 * s, 0.03 * s), color(P["leather"]), "head")
    b.box((0.0, 0.0, 1.73 * s), (0.36 * s, 0.36 * s, 0.1 * s), helmet, "head")
    b.box((0.0, -0.17 * s, 1.68 * s), (0.3 * s, 0.06 * s, 0.14 * s), helmet, "head")
    b.box((0.0, -0.19 * s, 1.62 * s), (0.06 * s, 0.03 * s, 0.1 * s), shade(helmet, 0.85), "head")
    if horns:
        b.box((-0.2 * s, 0.0, 1.88 * s), (0.08 * s, 0.08 * s, 0.26 * s), color(P["gold"]), "head")
        b.box((0.2 * s, 0.0, 1.88 * s), (0.08 * s, 0.08 * s, 0.26 * s), color(P["gold"]), "head")
    if asset_id == "hero":
        b.box((0.0, 0.0, 1.82 * s), (0.07 * s, 0.3 * s, 0.12 * s), color(P["banner"]), "head")
    if weapon != "":
        add_weapon(b, weapon, s, bone_weapon)

    mesh = b.build(asset_id)
    armature = build_armature(asset_id, human_bones(s), mesh)
    humanoid_actions(armature, scale=s, boss=boss, weapon=weapon, tier=tier)
    if asset_id == "hero":
        make_action(armature, "dodge", [
            (1, {}),
            (5, {"spine": (0.6, 0.0, 0.0), "root": (-0.2, 0.0, 0.0)}),
            (10, {}),
        ])
    animations = ["idle", "walk", "attack", "hit", "death"]
    if boss:
        animations += ["skill_a", "skill_b"]
    if asset_id == "hero":
        animations.append("dodge")
    export_asset(
        asset_id, category, "gen_units.py", [mesh, armature], animations,
        f"assets/glb/{target_dir}/{asset_id}.glb", notes,
    )


def build_ram() -> None:
    reset_scene()
    b = VoxelBuilder()
    # 车体
    b.box((0.0, 0.0, 0.95), (2.4, 2.8, 0.9), color(P["wood"]), "body")
    b.box((0.0, 0.0, 1.7), (2.6, 3.0, 0.3), color(P["darkwood"]), "body")
    b.box((0.0, 0.0, 2.15), (1.9, 2.2, 0.7), color(P["leather"]), "body")
    # 轮子
    for x in (-1.05, 1.05):
        for y in (-0.95, 0.95):
            b.box((x, y, 0.45), (0.28, 0.7, 0.7), color(P["darkwood"]), "body")
    # 撞木
    b.box((0.0, -0.9, 1.05), (0.5, 2.6, 0.5), color(P["iron"]), "ram")
    b.box((0.0, -2.25, 1.05), (0.75, 0.5, 0.75), color(P["darkstone"]), "ram")
    # 顶棚支柱
    for x in (-1.0, 1.0):
        b.box((x, 0.0, 1.5), (0.16, 0.16, 1.0), color(P["wood"]), "body")
    mesh = b.build("enemy_ram")
    bones = [
        ("root", (0, 0, 0), (0, 0, 0.2), None),
        ("body", (0, 0, 0.5), (0, 0, 1.2), "root"),
        ("ram", (0, -0.4, 1.05), (0, -2.2, 1.05), "body"),
    ]
    armature = build_armature("enemy_ram", bones, mesh)
    make_action(armature, "idle", [(1, {}), (30, {"ram": (0.02, 0.0, 0.0)}), (60, {})])
    make_action(armature, "walk", [
        (1, {}),
        (10, {"body": (0.04, 0.0, 0.02)}),
        (20, {"body": (-0.02, 0.0, -0.02)}),
        (30, {}),
    ])
    make_action(armature, "attack", [
        (1, {}),
        (8, {"ram": (0.18, 0.0, 0.0)}),
        (14, {"ram": (-0.12, 0.0, 0.0)}),
        (24, {}),
    ])
    make_action(armature, "hit", [(1, {}), (5, {"body": (-0.15, 0.0, 0.0)}), (10, {})])
    make_action(armature, "death", [(1, {}), (24, {"root": (1.2, 0.0, 0.0)})])
    export_asset(
        "enemy_ram", "enemy", "gen_units.py", [mesh, armature],
        ["idle", "walk", "attack", "hit", "death"],
        "assets/glb/enemies/enemy_ram.glb", "攻城槌：撞木为独立骨骼",
    )


def build_weapon(asset_id: str, kind: str) -> None:
    reset_scene()
    b = VoxelBuilder()
    add_weapon(b, kind, 1.0, "root")
    mesh = b.build(asset_id)
    export_asset(
        asset_id, "weapon", "gen_units.py", [mesh], [],
        f"assets/glb/weapons/{asset_id}.glb", "握把在原点，刃/杆朝 -Y（Blender）",
    )


def main() -> None:
    build_human(
        "hero", "character", "units", 1.05,
        body_color=P["cloth"], arm_color=P["iron"], leg_color=P["tile"],
        trim_color=P["gold"], helmet_color=P["gold"], weapon="sword",
        cape=True, notes="主将：金盔红披风、深色护臂、腰刀",
    )
    build_human(
        "unit_spear", "character", "units", 1.0,
        body_color=P["earth"], arm_color=P["earth"], leg_color=P["leather"],
        trim_color=P["gold"], helmet_color=P["iron"], weapon="spear",
        notes="长枪兵：长杆武器",
    )
    build_human(
        "unit_sword", "character", "units", 1.0,
        body_color=P["stone"], arm_color=P["stone"], leg_color=P["iron"],
        trim_color=P["banner"], helmet_color=P["iron"], weapon="sword", shield=True,
        notes="刀盾兵：盾牌在左臂",
    )
    build_human(
        "unit_archer", "character", "units", 1.0,
        body_color=P["darkgreen"], arm_color=P["darkgreen"], leg_color=P["leather"],
        trim_color=P["earth"], helmet_color=P["field"], weapon="bow", bone_weapon="arm_l",
        notes="弓箭手：弓在左手",
    )
    build_human(
        "unit_gunner", "character", "units", 1.0,
        body_color=P["iron"], arm_color=P["leather"], leg_color=P["darkstone"],
        trim_color=P["gold"], helmet_color=P["iron"], weapon="firelance",
        notes="火器手：火铳",
    )
    build_human(
        "enemy_grunt", "enemy", "enemies", 1.0,
        body_color=P["enemy"], arm_color=P["enemy"], leg_color=P["darkwood"],
        trim_color=P["iron"], helmet_color=P["ink"], weapon="sword",
        notes="海寇杂兵（虚构）",
    )
    build_human(
        "enemy_raider", "enemy", "enemies", 1.08,
        body_color=P["enemy_light"], arm_color=P["iron"], leg_color=P["darkwood"],
        trim_color=P["gold"], helmet_color=P["iron"], weapon="sword",
        notes="精锐倭刀手（虚构）",
    )
    build_human(
        "enemy_bowman", "enemy", "enemies", 1.0,
        body_color=P["leather"], arm_color=P["leather"], leg_color=P["darkstone"],
        trim_color=P["iron"], helmet_color=P["cloth"], weapon="bow", bone_weapon="arm_l",
        notes="敌弓手（虚构）",
    )
    build_human(
        "boss_warlord_feng", "boss", "bosses", 1.72,
        body_color=P["ink"], arm_color=P["enemy"], leg_color=P["darkwood"],
        trim_color=P["banner"], helmet_color=P["iron"], weapon="axe",
        cape=True, horns=True, boss=True,
        notes="海寇首领·冯三（虚构）：角盔、巨斧、披风",
    )
    build_human(
        "boss_strategist_liu", "boss", "bosses", 1.8,
        body_color=P["tile"], arm_color=P["darkgreen"], leg_color=P["darkstone"],
        trim_color=P["gold"], helmet_color=P["tile"], weapon="bow", bone_weapon="arm_l",
        cape=True, boss=True,
        notes="海寇军师·柳七（虚构）：远程弓手主将",
    )
    build_human(
        "boss_brute_tieniu", "boss", "bosses", 2.15,
        body_color=P["darkwood"], arm_color=P["enemy"], leg_color=P["ink"],
        trim_color=P["iron"], helmet_color=P["darkstone"], weapon="axe",
        cape=True, horns=True, boss=True,
        notes="巨寇·铁牛（虚构）：重甲巨斧主将",
    )
    build_ram()
    for weapon_id, kind in (
        ("hero_sword", "sword"), ("hero_spear", "spear"),
        ("hero_bow", "bow"), ("hero_firelance", "firelance"),
    ):
        build_weapon(weapon_id, kind)
    print("[gen_units] done")


if __name__ == "__main__":
    main()
