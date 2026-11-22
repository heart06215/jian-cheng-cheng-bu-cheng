"""生成友军三档：民兵 / 士兵 / 精英（精英沿用现有 unit_* 模型）。

运行：
    blender --background --python art_source/blender_scripts/gen_tiers.py

三档都是像素3D方块，差异靠甲片/配色/体型与动作幅度，不靠低模斜面。
"""

from __future__ import annotations

import os
import sys

sys.path.append(os.path.dirname(os.path.abspath(__file__)))

import gen_units  # noqa: E402
from voxel_common import PALETTE  # noqa: E402

P = PALETTE


def build(asset_id: str, kind: str, tier: str) -> None:
    if tier == "militia":
        scale = 0.88
        if kind == "spear":
            body, arm, leg, trim, helmet = P["cloth"], P["leather"], P["darkwood"], P["earth"], P["leather"]
        elif kind == "sword":
            body, arm, leg, trim, helmet = P["earth"], P["leather"], P["darkwood"], P["cloth"], P["earth"]
        elif kind == "archer":
            body, arm, leg, trim, helmet = P["field"], P["earth"], P["leather"], P["cloth"], P["field"]
        else:
            body, arm, leg, trim, helmet = P["darkstone"], P["leather"], P["darkwood"], P["earth"], P["darkwood"]
    else:
        scale = 0.96
        if kind == "spear":
            body, arm, leg, trim, helmet = P["tile"], P["iron"], P["leather"], P["stone"], P["iron"]
        elif kind == "sword":
            body, arm, leg, trim, helmet = P["stone"], P["iron"], P["tile"], P["iron"], P["iron"]
        elif kind == "archer":
            body, arm, leg, trim, helmet = P["darkgreen"], P["tile"], P["leather"], P["stone"], P["field"]
        else:
            body, arm, leg, trim, helmet = P["iron"], P["leather"], P["darkstone"], P["stone"], P["iron"]
    weapon = kind
    build_human_kwargs = dict(
        asset_id=asset_id,
        category="character",
        target_dir="units",
        scale=scale,
        body_color=body,
        arm_color=arm,
        leg_color=leg,
        trim_color=trim,
        helmet_color=helmet,
        weapon=weapon,
        shield=(kind == "sword" and tier == "soldier"),
        tier=tier,
        notes=f"{tier} {kind}：像素3D三档单位",
    )
    if kind in ("archer",):
        build_human_kwargs["bone_weapon"] = "arm_l"
    gen_units.build_human(**build_human_kwargs)


def main() -> None:
    for kind in ("spear", "sword", "archer", "gunner"):
        build(f"militia_{kind}", kind, "militia")
        build(f"soldier_{kind}", kind, "soldier")
    print("[gen_tiers] done")


if __name__ == "__main__":
    main()
