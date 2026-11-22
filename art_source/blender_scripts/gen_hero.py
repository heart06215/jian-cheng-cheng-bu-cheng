"""生成不带内置武器的英雄，武器由游戏侧挂到 weapon_r。"""
from __future__ import annotations
import os, sys
sys.path.append(os.path.dirname(os.path.abspath(__file__)))
from gen_units import P, build_human  # noqa: E402

if __name__ == "__main__":
    build_human(
        "hero", "character", "units", 1.05,
        body_color=P["cloth"], arm_color=P["iron"], leg_color=P["tile"],
        trim_color=P["gold"], helmet_color=P["gold"], weapon="",
        cape=True, notes="主将：金盔红披风、无内置武器（挂点 weapon_r）",
    )
