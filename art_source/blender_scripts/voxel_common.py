"""共用体素生成工具（Blender 5.x，仅 bpy / mathutils / 标准库）。

约定：
- 1 Blender 单位 = 1 米；Z 轴向上；角色正面朝 -Y
  导出为 glTF（+Y Up）后，Godot 中正面朝 +Z，与 `rotation.y = atan2(dir.x, dir.z)` 一致。
- 所有颜色写入顶点色属性 "Col"，全模型共用 1 个材质。
- 每个动作单独 Action，名字固定：idle/walk/attack/hit/death（Boss 加 skill_a/skill_b）。

用法：被 gen_units.py / gen_structures.py import。
"""

from __future__ import annotations

import csv
import math
import os

import bmesh
import bpy

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GLB_DIR = os.path.join(ROOT, "assets", "glb")
BLEND_DIR = os.path.join(ROOT, "art_source", "blend_files")
MANIFEST = os.path.join(ROOT, "art_source", "asset_manifest.csv")

MANIFEST_HEADER = [
    "asset_id", "category", "source_script", "blend", "glb",
    "bounds_x", "bounds_y", "bounds_z", "tris", "materials",
    "animations", "author_ai", "human_edits", "license",
    "prompt_ref", "status", "notes",
]

PALETTE = {
    "stone": "#B9B3A4",
    "darkstone": "#7A7468",
    "tile": "#4F5A5E",
    "wood": "#6B4B32",
    "darkwood": "#3F2C1E",
    "earth": "#A98A5B",
    "field": "#5C6B3C",
    "darkgreen": "#37452A",
    "banner": "#A23A2F",
    "iron": "#6E6A63",
    "leather": "#8A6A46",
    "cloth": "#C9BE9E",
    "water": "#3E5F6B",
    "gold": "#C9A24A",
    "ink": "#24211D",
    "skin": "#D8B48C",
    "enemy": "#7D2F2A",
    "enemy_light": "#A34A3A",
}

def human_bones(scale: float = 1.0):
    return [
        (name, (head[0] * scale, head[1] * scale, head[2] * scale),
         (tail[0] * scale, tail[1] * scale, tail[2] * scale), parent)
        for name, head, tail, parent in BONES_HUMAN
    ]


BONES_HUMAN = [
    ("root", (0.0, 0.0, 0.0), (0.0, 0.0, 0.14), None),
    ("hips", (0.0, 0.0, 0.80), (0.0, 0.0, 0.92), "root"),
    ("spine", (0.0, 0.0, 0.92), (0.0, 0.0, 1.36), "hips"),
    ("head", (0.0, 0.0, 1.40), (0.0, 0.0, 1.82), "spine"),
    ("arm_l", (0.34, 0.0, 1.30), (0.34, 0.0, 0.86), "spine"),
    ("arm_r", (-0.34, 0.0, 1.30), (-0.34, 0.0, 0.86), "spine"),
    ("weapon_r", (-0.34, 0.0, 0.86), (-0.34, 0.0, 0.48), "arm_r"),
    ("leg_l", (0.15, 0.0, 0.80), (0.15, 0.0, 0.02), "hips"),
    ("leg_r", (-0.15, 0.0, 0.80), (-0.15, 0.0, 0.02), "hips"),
]


def srgb_to_linear(value: float) -> float:
    if value <= 0.04045:
        return value / 12.92
    return ((value + 0.055) / 1.055) ** 2.4


def shade(value, factor: float) -> tuple[float, float, float, float]:
    return (min(1.0, max(0.0, value[0] * factor)),
            min(1.0, max(0.0, value[1] * factor)),
            min(1.0, max(0.0, value[2] * factor)), 1.0)


def color(hex_value: str) -> tuple[float, float, float, float]:
    value = hex_value.lstrip("#")
    return (
        srgb_to_linear(int(value[0:2], 16) / 255.0),
        srgb_to_linear(int(value[2:4], 16) / 255.0),
        srgb_to_linear(int(value[4:6], 16) / 255.0),
        1.0,
    )


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.render.fps = 30
    scene.unit_settings.system = "METRIC"


class VoxelBuilder:
    """累积方块，最后生成一个带顶点色与顶点组的网格。"""

    def __init__(self) -> None:
        self.verts: list[tuple[float, float, float]] = []
        self.faces: list[tuple[int, int, int, int]] = []
        self.colors: list[tuple[float, float, float, float]] = []
        self.groups: dict[str, list[int]] = {}

    def box(self, center, size, color_value, bone: str = "root") -> None:
        cx, cy, cz = center
        sx, sy, sz = size
        hx, hy, hz = sx / 2.0, sy / 2.0, sz / 2.0
        base = len(self.verts)
        signs = [
            (-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1),
            (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1),
        ]
        for sx_sign, sy_sign, sz_sign in signs:
            self.verts.append((cx + sx_sign * hx, cy + sy_sign * hy, cz + sz_sign * hz))
        self.faces.extend([
            (base + 0, base + 3, base + 2, base + 1),
            (base + 4, base + 5, base + 6, base + 7),
            (base + 0, base + 1, base + 5, base + 4),
            (base + 2, base + 3, base + 7, base + 6),
            (base + 0, base + 4, base + 7, base + 3),
            (base + 1, base + 2, base + 6, base + 5),
        ])
        self.colors.extend([color_value] * 8)
        self.groups.setdefault(bone, []).extend(range(base, base + 8))

    def mirrored_box(self, center, size, color_value, bone_left: str, bone_right: str) -> None:
        x, y, z = center
        sx, sy, sz = size
        self.box((x, y, z), (sx, sy, sz), color_value, bone_left)
        self.box((-x, y, z), (sx, sy, sz), color_value, bone_right)

    def build(self, name: str):
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.verts, [], self.faces)
        mesh.validate()
        mesh.update()
        bm = bmesh.new()
        bm.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        bm.to_mesh(mesh)
        bm.free()
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)

        attribute = mesh.color_attributes.new(name="Col", type="FLOAT_COLOR", domain="CORNER")
        for polygon in mesh.polygons:
            for loop_index in polygon.loop_indices:
                vertex_index = mesh.loops[loop_index].vertex_index
                attribute.data[loop_index].color = self.colors[vertex_index]

        material = bpy.data.materials.get("M_Voxel")
        if material is None:
            material = make_material()
        mesh.materials.append(material)

        for bone_name, indices in self.groups.items():
            group = obj.vertex_groups.new(name=bone_name)
            group.add(indices, 1.0, "REPLACE")
        return obj


def make_material():
    material = bpy.data.materials.new("M_Voxel")
    material.use_nodes = True
    tree = material.node_tree
    tree.nodes.clear()
    output = tree.nodes.new("ShaderNodeOutputMaterial")
    output.location = (300, 0)
    bsdf = tree.nodes.new("ShaderNodeBsdfPrincipled")
    bsdf.location = (0, 0)
    bsdf.inputs["Roughness"].default_value = 0.9
    bsdf.inputs["Metallic"].default_value = 0.0
    attribute = tree.nodes.new("ShaderNodeVertexColor")
    attribute.layer_name = "Col"
    attribute.location = (-260, 0)
    tree.links.new(attribute.outputs["Color"], bsdf.inputs["Base Color"])
    tree.links.new(bsdf.outputs["BSDF"], output.inputs["Surface"])
    return material


def build_armature(name: str, bones, mesh_obj):
    armature_data = bpy.data.armatures.new(name + "_Arm")
    armature = bpy.data.objects.new(name + "_Arm", armature_data)
    bpy.context.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    edit_bones = {}
    for bone_name, head, tail, parent_name in bones:
        bone = armature_data.edit_bones.new(bone_name)
        bone.head = head
        bone.tail = tail
        if parent_name and parent_name in edit_bones:
            bone.parent = edit_bones[parent_name]
            bone.use_connect = False
        edit_bones[bone_name] = bone
    bpy.ops.object.mode_set(mode="OBJECT")

    mesh_obj.parent = armature
    modifier = mesh_obj.modifiers.new("Armature", "ARMATURE")
    modifier.object = armature
    armature.animation_data_create()
    return armature


def clear_pose(armature) -> None:
    for pose_bone in armature.pose.bones:
        pose_bone.rotation_mode = "XYZ"
        pose_bone.rotation_euler = (0.0, 0.0, 0.0)
        pose_bone.location = (0.0, 0.0, 0.0)


def make_action(armature, name: str, keys: list[tuple[int, dict]]) -> None:
    """keys: [(frame, {bone: (rx,ry,rz)}), ...]；所有骨骼在第 1 帧归零。"""
    clear_pose(armature)
    action = bpy.data.actions.new(name)
    action.use_fake_user = True
    armature.animation_data.action = action
    for pose_bone in armature.pose.bones:
        pose_bone.keyframe_insert(data_path="rotation_euler", frame=1)
    for frame, poses in keys:
        for bone_name, rotation in poses.items():
            pose_bone = armature.pose.bones[bone_name]
            pose_bone.rotation_mode = "XYZ"
            pose_bone.rotation_euler = rotation
            pose_bone.keyframe_insert(data_path="rotation_euler", frame=frame)
    clear_pose(armature)


def humanoid_actions(armature, scale: float = 1.0, boss: bool = False, weapon: str = "melee", tier: str = "elite") -> None:
    """更接近动作游戏的可读性：预备、命中、收势三段式；待机有呼吸与重心。

    weapon 决定近战挥砍或远程拉弓/举铳；命中帧仍对齐代码 0.12s 前摇。
    """
    s = scale
    make_action(armature, "idle", [
        (1, {}),
        (15, {"spine": (0.035, 0.0, 0.0), "head": (0.03, 0.0, 0.0),
              "arm_l": (0.07, 0.0, 0.03), "arm_r": (-0.07, 0.0, -0.03),
              "hips": (0.0, 0.0, 0.02)}),
        (30, {"spine": (0.0, 0.0, 0.0), "head": (0.0, 0.0, 0.02),
              "hips": (-0.02, 0.0, 0.0)}),
        (45, {"spine": (-0.02, 0.0, 0.0), "head": (-0.02, 0.0, 0.0),
              "arm_l": (-0.04, 0.0, 0.0), "arm_r": (0.04, 0.0, 0.0)}),
        (60, {}),
    ])
    make_action(armature, "walk", [
        (1, {}),
        (7, {"leg_l": (0.72, 0.0, 0.0), "leg_r": (-0.72, 0.0, 0.0),
             "arm_l": (-0.5, 0.0, 0.0), "arm_r": (0.5, 0.0, 0.0),
             "hips": (0.0, 0.0, 0.08), "spine": (0.04, 0.0, -0.08),
             "head": (0.0, 0.0, 0.06)}),
        (13, {"leg_l": (0.0, 0.0, 0.0), "leg_r": (0.0, 0.0, 0.0),
              "hips": (0.03, 0.0, 0.0), "spine": (0.02, 0.0, 0.0)}),
        (19, {"leg_l": (-0.72, 0.0, 0.0), "leg_r": (0.72, 0.0, 0.0),
              "arm_l": (0.5, 0.0, 0.0), "arm_r": (-0.5, 0.0, 0.0),
              "hips": (0.0, 0.0, -0.08), "spine": (0.04, 0.0, 0.08),
              "head": (0.0, 0.0, -0.06)}),
        (25, {}),
    ])
    if tier == "militia":
        # 民兵：动作短、幅度小，像匆忙应战。
        if weapon in ("bow", "firelance"):
            make_action(armature, "attack", [
                (1, {}),
                (4, {"arm_l": (-0.75, 0.0, 0.0), "arm_r": (0.2, 0.0, 0.0),
                     "spine": (0.0, 0.0, 0.08)}),
                (8, {"arm_l": (-1.15, 0.0, 0.0), "arm_r": (-0.1, 0.0, 0.0),
                     "spine": (0.02, 0.0, -0.04)}),
                (12, {}),
            ])
        else:
            make_action(armature, "attack", [
                (1, {}),
                (4, {"arm_r": (0.8, 0.0, -0.25), "spine": (0.0, 0.0, 0.22),
                     "leg_l": (0.1, 0.0, 0.0)}),
                (8, {"arm_r": (-1.35, 0.0, 0.2), "spine": (0.04, 0.0, -0.26),
                     "leg_r": (0.14, 0.0, 0.0)}),
                (12, {}),
            ])
    elif weapon in ("bow", "firelance"):
        # 远程：举器/拉弦 → 击发 → 后坐 → 收势
        make_action(armature, "attack", [
            (1, {}),
            (4, {"arm_l": (-1.0, 0.0, 0.0), "arm_r": (0.35, 0.0, 0.0),
                 "spine": (0.0, 0.0, 0.12), "head": (0.0, 0.0, 0.08)}),
            (8, {"arm_l": (-1.45, 0.0, 0.0), "arm_r": (0.55, 0.0, -0.1),
                 "spine": (0.04, 0.0, 0.18), "head": (0.0, 0.0, 0.1),
                 "leg_l": (0.12, 0.0, 0.0)}),
            (10, {"arm_l": (-1.62, 0.0, 0.0), "arm_r": (-0.15, 0.0, 0.0),
                  "spine": (-0.03, 0.0, -0.08), "head": (0.0, 0.0, -0.1)}),
            (13, {"arm_l": (-1.25, 0.0, 0.0), "arm_r": (-0.45, 0.0, 0.0),
                  "spine": (0.05, 0.0, -0.14), "head": (0.0, 0.0, -0.05)}),
            (18, {}),
        ])
    else:
        # 近战：压步 → 蓄力 → 命中 → 过冲 → 收势
        make_action(armature, "attack", [
            (1, {}),
            (3, {"arm_r": (0.7, 0.0, -0.2), "spine": (-0.04, 0.0, 0.18),
                 "head": (0.0, 0.0, 0.12), "leg_r": (-0.1, 0.0, 0.0)}),
            (6, {"arm_r": (1.25, 0.0, -0.5), "spine": (0.0, 0.0, 0.38),
                 "head": (0.0, 0.0, 0.28), "leg_l": (0.2, 0.0, 0.0),
                 "hips": (0.0, 0.0, 0.05)}),
            (10, {"arm_r": (-1.85, 0.0, 0.34), "spine": (0.08, 0.0, -0.42),
                  "head": (0.0, 0.0, -0.24), "leg_r": (0.24, 0.0, 0.0),
                  "hips": (0.08, 0.0, -0.08)}),
            (14, {"arm_r": (-1.5, 0.0, 0.25), "spine": (0.05, 0.0, -0.28),
                  "head": (0.0, 0.0, -0.12)}),
            (20, {}),
        ])
    make_action(armature, "hit", [
        (1, {}),
        (3, {"spine": (-0.38, 0.0, 0.18), "head": (-0.28, 0.0, 0.12),
             "arm_l": (0.35, 0.0, 0.0), "arm_r": (-0.35, 0.0, 0.0),
             "leg_l": (0.12, 0.0, 0.0)}),
        (6, {"spine": (-0.18, 0.0, -0.1), "head": (-0.1, 0.0, -0.06)}),
        (9, {"spine": (0.04, 0.0, 0.0)}),
        (12, {}),
    ])
    if tier == "militia":
        make_action(armature, "hit", [
            (1, {}),
            (3, {"spine": (-0.5, 0.0, 0.26), "head": (-0.35, 0.0, 0.18),
                 "arm_l": (0.5, 0.0, 0.0), "arm_r": (-0.5, 0.0, 0.0)}),
            (7, {"spine": (-0.2, 0.0, -0.12), "head": (-0.12, 0.0, -0.08)}),
            (11, {}),
        ])
    make_action(armature, "death", [
        (1, {}),
        (6, {"root": (0.3, 0.0, 0.0), "spine": (-0.3, 0.0, 0.18),
             "arm_l": (0.5, 0.0, 0.0), "arm_r": (-0.5, 0.0, 0.0),
             "head": (-0.25, 0.0, 0.0)}),
        (12, {"root": (1.05, 0.0, 0.0), "spine": (-0.2, 0.0, -0.1),
              "arm_l": (1.0, 0.0, 0.0), "arm_r": (-1.0, 0.0, 0.0)}),
        (18, {"root": (1.55, 0.0, 0.0), "spine": (0.12, 0.0, 0.0),
              "arm_l": (0.5, 0.0, 0.0), "arm_r": (-0.5, 0.0, 0.0)}),
        (26, {"root": (1.5, 0.0, 0.0), "spine": (0.0, 0.0, 0.0),
              "arm_l": (0.6, 0.0, 0.0), "arm_r": (-0.6, 0.0, 0.0)}),
    ])
    if boss:
        make_action(armature, "skill_a", [
            (1, {}),
            (8, {"spine": (-0.45, 0.0, 0.0), "arm_r": (1.35, 0.0, -0.2),
                 "arm_l": (0.85, 0.0, 0.0), "head": (-0.35, 0.0, 0.0),
                 "leg_l": (0.2, 0.0, 0.0)}),
            (14, {"spine": (0.4, 0.0, 0.0), "arm_r": (-2.0, 0.0, 0.15),
                  "arm_l": (-0.8, 0.0, 0.0), "head": (0.25, 0.0, 0.0),
                  "hips": (0.2, 0.0, 0.0)}),
            (24, {"spine": (0.2, 0.0, 0.0), "arm_r": (-1.6, 0.0, 0.1)}),
            (32, {}),
        ])
        make_action(armature, "skill_b", [
            (1, {}),
            (10, {"arm_l": (0.0, 0.0, 2.5), "arm_r": (0.0, 0.0, -2.5),
                  "head": (-0.3, 0.0, 0.0), "spine": (-0.2, 0.0, 0.0)}),
            (20, {"arm_l": (0.0, 0.0, 2.2), "arm_r": (0.0, 0.0, -2.2),
                  "head": (-0.15, 0.0, 0.0)}),
            (32, {}),
        ])


def export_asset(name: str, category: str, source_script: str, objects, animations: list[str],
                 glb_relative: str, notes: str = "", manipulator_scale: float = 1.0):
    glb_path = os.path.join(ROOT, glb_relative)
    os.makedirs(os.path.dirname(glb_path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[-1]
    bpy.ops.export_scene.gltf(
        filepath=glb_path,
        export_format="GLB",
        use_selection=True,
        export_apply=False,
        export_yup=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_cameras=False,
        export_lights=False,
        export_materials="EXPORT",
        export_vertex_color="MATERIAL",
    )

    mesh_objects = [obj for obj in objects if obj.type == "MESH"]
    tris = 0
    bounds = [0.0, 0.0, 0.0]
    for obj in mesh_objects:
        mesh = obj.data
        mesh.calc_loop_triangles()
        tris += len(mesh.loop_triangles)
        for index, value in enumerate(obj.dimensions):
            bounds[index] = max(bounds[index], value)

    blend_name = os.path.splitext(os.path.basename(glb_path))[0] + ".blend"
    blend_path = os.path.join(BLEND_DIR, blend_name)
    os.makedirs(BLEND_DIR, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=blend_path)

    row = {
        "asset_id": name,
        "category": category,
        "source_script": source_script,
        "blend": os.path.relpath(blend_path, ROOT).replace("\\", "/"),
        "glb": glb_relative,
        "bounds_x": f"{bounds[0] * manipulator_scale:.2f}",
        "bounds_y": f"{bounds[2] * manipulator_scale:.2f}",
        "bounds_z": f"{bounds[1] * manipulator_scale:.2f}",
        "tris": str(tris),
        "materials": "1",
        "animations": "|".join(animations),
        "author_ai": "DeepSeek + Blender 5.3",
        "human_edits": "参数化脚本生成",
        "license": "项目自制",
        "prompt_ref": "TASK-ART-001",
        "status": "delivered",
        "notes": notes,
    }
    append_manifest(row)
    print(f"[asset] {name} -> {glb_relative} tris={tris} anims={len(animations)}")
    return glb_path


def append_manifest(row: dict) -> None:
    os.makedirs(os.path.dirname(MANIFEST), exist_ok=True)
    rows = []
    if os.path.exists(MANIFEST):
        with open(MANIFEST, "r", encoding="utf-8-sig", newline="") as handle:
            reader = csv.DictReader(handle)
            rows = [item for item in reader if item.get("asset_id") and item.get("asset_id") != row["asset_id"]]
    rows.append(row)
    with open(MANIFEST, "w", encoding="utf-8", newline="") as handle:
        writer = csv.DictWriter(handle, fieldnames=MANIFEST_HEADER)
        writer.writeheader()
        for item in rows:
            writer.writerow({key: item.get(key, "") for key in MANIFEST_HEADER})


def save_group_blend(name: str) -> None:
    os.makedirs(BLEND_DIR, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND_DIR, name))
