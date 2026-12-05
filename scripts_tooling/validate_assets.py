#!/usr/bin/env python3
"""资产交付校验器（TASK-ART-001 验收辅助）。

用法（在项目根目录）：
    python scripts_tooling/validate_assets.py
    python scripts_tooling/validate_assets.py --manifest art_source/asset_manifest.csv

检查内容：
- manifest 表头与列顺序；
- 每个登记行引用的 .glb 是否存在、是否合法 glTF 2.0 二进制；
- 命名规范（小写字母/数字/下划线）；
- 材质数量、动画名、三角面数、是否混入相机/灯光；
- A 包必交资产是否齐全。

退出码：0 全部通过；1 有错误；2 只有警告。
只依赖 Python 标准库。
"""

from __future__ import annotations

import json
import os
import re
import struct
import sys

if hasattr(sys.stdout, "reconfigure"):
    sys.stdout.reconfigure(encoding="utf-8")

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

HEADER = [
    "asset_id", "category", "source_script", "blend", "glb",
    "bounds_x", "bounds_y", "bounds_z", "tris", "materials",
    "animations", "author_ai", "human_edits", "license",
    "prompt_ref", "status", "notes",
]

REQUIRED_A = [
    "assets/glb/units/hero.glb",
    "assets/glb/units/unit_spear.glb",
    "assets/glb/units/unit_sword.glb",
    "assets/glb/units/unit_archer.glb",
    "assets/glb/units/unit_gunner.glb",
    "assets/glb/enemies/enemy_grunt.glb",
    "assets/glb/enemies/enemy_raider.glb",
    "assets/glb/enemies/enemy_bowman.glb",
    "assets/glb/enemies/enemy_ram.glb",
    "assets/glb/bosses/boss_warlord_feng.glb",
    "assets/glb/fort/wall_kit.glb",
    "assets/glb/fort/gate.glb",
    "assets/glb/fort/bastion.glb",
    "assets/glb/fort/ground_tile.glb",
    "assets/glb/towers/tower_bow.glb",
    "assets/glb/towers/tower_cannon.glb",
    "assets/glb/towers/tower_firelance.glb",
]

NAME_RE = re.compile(r"^[a-z0-9_]+(_lod1)?\.glb$")
ANIM_OK = {
    "idle", "walk", "run", "attack", "attack_1", "attack_2", "attack_3",
    "hit", "death", "dodge", "dash", "fire", "skill", "skill_a", "skill_b",
    "draw", "draw_hold", "release",
}

errors: list[str] = []
warnings: list[str] = []


def error(msg: str) -> None:
    errors.append(msg)


def warn(msg: str) -> None:
    warnings.append(msg)


def read_glb(path: str) -> dict:
    with open(path, "rb") as handle:
        data = handle.read()
    if len(data) < 20:
        raise ValueError("文件过小")
    magic, version, length = struct.unpack_from("<III", data, 0)
    if magic != 0x46546C67:
        raise ValueError("不是 glTF 二进制（magic 错误）")
    if version != 2:
        raise ValueError(f"glTF 版本应为 2，实际 {version}")
    if length != len(data):
        raise ValueError(f"头部声明长度 {length} 与文件大小 {len(data)} 不一致")
    offset = 12
    doc = None
    while offset < len(data):
        chunk_len, chunk_type = struct.unpack_from("<II", data, offset)
        offset += 8
        chunk = data[offset:offset + chunk_len]
        offset += chunk_len
        if chunk_type == 0x4E4F534A:  # JSON
            doc = json.loads(chunk.decode("utf-8"))
    if doc is None:
        raise ValueError("缺少 JSON chunk")
    return {"doc": doc, "size": len(data)}


def triangles(doc: dict) -> int:
    accessors = doc.get("accessors", [])
    total = 0
    for mesh in doc.get("meshes", []):
        for primitive in mesh.get("primitives", []):
            if "indices" in primitive:
                index = primitive["indices"]
                if 0 <= index < len(accessors):
                    total += int(accessors[index].get("count", 0)) // 3
            else:
                position = primitive.get("attributes", {}).get("POSITION")
                if position is not None and 0 <= position < len(accessors):
                    total += int(accessors[position].get("count", 0)) // 3
    return total


def validate_glb(rel_path: str, row: dict) -> None:
    path = os.path.join(ROOT, rel_path)
    if not os.path.exists(path):
        error(f"缺少文件: {rel_path}")
        return
    name = os.path.basename(rel_path)
    if not NAME_RE.match(name):
        error(f"命名不合规（应小写+下划线）: {rel_path}")
    try:
        glb = read_glb(path)
    except Exception as exc:  # noqa: BLE001
        error(f"GLB 解析失败 {rel_path}: {exc}")
        return
    doc = glb["doc"]
    materials = len(doc.get("materials", []))
    if materials > 1:
        error(f"{rel_path} 材质数量 {materials} > 1")
    if doc.get("cameras"):
        error(f"{rel_path} 含相机，不应导出")
    extensions = doc.get("extensions", {}) or doc.get("extensionsUsed", [])
    if "KHR_lights_punctual" in extensions:
        error(f"{rel_path} 含灯光，不应导出")
    anims = [a.get("name", "") for a in doc.get("animations", [])]
    for anim in anims:
        if anim and anim not in ANIM_OK:
            warn(f"{rel_path} 动画名不在契约内: {anim}")
    if row:
        recorded = row.get("animations", "").split("|") if row.get("animations") else []
        missing = [a for a in recorded if a and a not in anims]
        if missing:
            error(f"{rel_path} manifest 登记了不存在的动画: {missing}")
        expected_tris = int(float(row.get("tris") or 0))
        actual_tris = triangles(doc)
        if expected_tris and abs(actual_tris - expected_tris) > max(10, expected_tris * 0.1):
            warn(f"{rel_path} 三角面 {actual_tris} 与 manifest {expected_tris} 差异 >10%")
        size_mb = glb["size"] / (1024 * 1024)
        if size_mb > 2.5:
            warn(f"{rel_path} 文件 {size_mb:.2f} MB 偏大（角色上限 1.5 MB）")


def main() -> int:
    manifest = os.path.join(ROOT, "art_source", "asset_manifest.csv")
    args = sys.argv[1:]
    if "--manifest" in args:
        manifest = os.path.abspath(args[args.index("--manifest") + 1])

    if not os.path.exists(manifest):
        error(f"找不到 manifest: {manifest}")
        return report()

    with open(manifest, "r", encoding="utf-8-sig") as handle:
        lines = [line.rstrip("\n") for line in handle if line.strip()]
    if not lines:
        error("manifest 为空")
        return report()

    header = [cell.strip() for cell in lines[0].split(",")]
    if header[: len(HEADER)] != HEADER:
        error("manifest 表头与契约不一致")
        error(f"  期望: {','.join(HEADER)}")
        error(f"  实际: {','.join(header)}")

    rows = []
    for index, line in enumerate(lines[1:], start=2):
        cells = line.split(",")
        if len(cells) < len(HEADER):
            warn(f"manifest 第 {index} 行列数不足，已跳过")
            continue
        row = dict(zip(HEADER, cells))
        rows.append(row)
        glb_rel = row.get("glb", "").strip()
        if not glb_rel:
            error(f"manifest 第 {index} 行缺少 glb 路径")
            continue
        if os.path.isabs(glb_rel) or ".." in glb_rel:
            error(f"manifest 第 {index} 行 glb 必须是项目相对路径: {glb_rel}")
            continue
        validate_glb(glb_rel, row)
        status = row.get("status", "")
        if status not in {"wip", "delivered", "accepted", "rejected"}:
            warn(f"第 {index} 行 status 非法: {status}")

    if not rows:
        warn("manifest 还没有资产行（A 包尚未交付）")

    missing = [p for p in REQUIRED_A if not os.path.exists(os.path.join(ROOT, p))]
    if missing:
        warn(f"A 包必交资产缺少 {len(missing)} 项")
        for path in missing:
            print(f"  - 待交付: {path}")

    return report()


def report() -> int:
    print()
    for item in warnings:
        print("[警告] " + item)
    for item in errors:
        print("[错误] " + item)
    print(f"校验完成：{len(errors)} 个错误，{len(warnings)} 个警告")
    if errors:
        return 1
    if warnings:
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
