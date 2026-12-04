"""Reuse the rigid tower deck and palette from each Blender-authored ballista GLB."""

import json
from pathlib import Path
import struct


TOWERS = Path(__file__).resolve().parents[2] / "assets/glb/towers"
COMPONENT_FORMAT = {5121: "B", 5123: "H", 5125: "I", 5126: "f"}
COMPONENT_COUNT = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4}


def deck_from_ballista(source: Path) -> None:
    glb = source.read_bytes()
    length = struct.unpack_from("<I", glb, 12)[0]
    scene = json.loads(glb[20 : 20 + length])
    binary = glb[28 + length :]
    primitive = scene["meshes"][0]["primitives"][0]
    attributes = primitive["attributes"]

    def read_accessor(index):
        accessor = scene["accessors"][index]
        view = scene["bufferViews"][accessor["bufferView"]]
        layout = struct.Struct(
            "<" + COMPONENT_FORMAT[accessor["componentType"]] * COMPONENT_COUNT[accessor["type"]]
        )
        offset = view.get("byteOffset", 0) + accessor.get("byteOffset", 0)
        stride = view.get("byteStride", layout.size)
        return [layout.unpack_from(binary, offset + i * stride) for i in range(accessor["count"])]

    joint_names = [scene["nodes"][index]["name"] for index in scene["skins"][0]["joints"]]
    root = joint_names.index("root")
    deck_vertices = {
        index for index, (joints, weights) in enumerate(
            zip(read_accessor(attributes["JOINTS_0"]), read_accessor(attributes["WEIGHTS_0"]))
        )
        if all(joint == root for joint, weight in zip(joints, weights) if weight > 0)
    }
    indices = [value for (value,) in read_accessor(primitive["indices"])]
    deck_indices = [
        index for start in range(0, len(indices), 3)
        if all(index in deck_vertices for index in indices[start : start + 3])
        for index in indices[start : start + 3]
    ]
    assert deck_indices and len(deck_indices) < len(indices)
    selected = sorted(set(deck_indices))
    remap = {previous: new for new, previous in enumerate(selected)}

    output = bytearray()
    views = []
    accessors = []

    def append_view(payload, target=None):
        output.extend(bytes(-len(output) % 4))
        view = {"buffer": 0, "byteOffset": len(output), "byteLength": len(payload)}
        if target is not None:
            view["target"] = target
        output.extend(payload)
        views.append(view)
        return len(views) - 1

    for name in ("POSITION", "NORMAL", "TEXCOORD_0"):
        values = read_accessor(attributes[name])
        rows = [values[index] for index in selected]
        layout = struct.Struct("<" + "f" * len(rows[0]))
        view = append_view(b"".join(layout.pack(*row) for row in rows), 34962)
        accessor = {"bufferView": view, "componentType": 5126, "count": len(rows),
                    "type": scene["accessors"][attributes[name]]["type"]}
        if name == "POSITION":
            accessor.update(min=list(map(min, zip(*rows))), max=list(map(max, zip(*rows))))
        accessors.append(accessor)
    index_bytes = struct.pack("<" + "H" * len(deck_indices), *(remap[i] for i in deck_indices))
    accessors.append({"bufferView": append_view(index_bytes, 34963), "componentType": 5123,
                      "count": len(deck_indices), "type": "SCALAR"})
    images = scene["images"]
    for image in images:
        view = scene["bufferViews"][image["bufferView"]]
        start = view.get("byteOffset", 0)
        image["bufferView"] = append_view(binary[start : start + view["byteLength"]])

    name = source.stem.replace("tower_bow", "tower_archer")
    result = {key: scene[key] for key in ("asset", "materials", "textures", "samplers")
              if key in scene}
    result.update(
        scene=0, scenes=[{"nodes": [0]}], nodes=[{"name": name, "mesh": 0}],
        meshes=[{"name": name, "primitives": [{
            "attributes": {"POSITION": 0, "NORMAL": 1, "TEXCOORD_0": 2},
            "indices": 3, "material": primitive["material"],
        }]}],
        accessors=accessors, bufferViews=views, buffers=[{"byteLength": len(output)}], images=images,
    )
    if "extensionsUsed" in scene:
        result["extensionsUsed"] = scene["extensionsUsed"]
    encoded = json.dumps(result, separators=(",", ":")).encode("utf-8")
    encoded += b" " * (-len(encoded) % 4)
    output.extend(bytes(-len(output) % 4))
    target = source.with_name(name + ".glb")
    target.write_bytes(
        struct.pack("<4sIIII", b"glTF", 2, 28 + len(encoded) + len(output), len(encoded), 0x4E4F534A)
        + encoded + struct.pack("<II", len(output), 0x004E4942) + output
    )


if __name__ == "__main__":
    for material in ("earth", "wood", "stone"):
        for lod in ("", "_lod1"):
            deck_from_ballista(TOWERS / f"tower_bow_{material}{lod}.glb")
