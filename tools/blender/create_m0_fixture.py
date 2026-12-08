"""Build the original M0 scale courtyard with Blender, without external assets.

Run from the repository root:
  blender --background --python tools/blender/create_m0_fixture.py -- --output-dir .

Coordinates in this recipe and the JSON manifest use Godot meters: +Y up.
The mesh authoring helper converts those coordinates into Blender's +Z-up space.
"""

from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import struct
import sys

import bpy
import bmesh
from math import cos, pi, sin
from mathutils import Matrix, Vector


ASSET_ID = "M0-NERAL-COURTYARD-001"
SCRIPT_PATH = "tools/blender/create_m0_fixture.py"
BLEND_PATH = "assets_source/blender/m0_scale_courtyard.blend"
GLB_PATH = "game/assets/models/m0_scale_courtyard.glb"
MANIFEST_PATH = "assets_source/blender/m0_export_manifest.json"
METADATA_PATH = "game/assets/models/m0_scale_courtyard.metadata.json"
RUNTIME_FROM_BLENDER = Matrix(
    ((1, 0, 0, 0), (0, 0, 1, 0), (0, -1, 0, 0), (0, 0, 0, 1))
)


def runtime_to_blender(point):
    x, y, z = point
    return (x, -z, y)


def blender_to_runtime(point):
    return (point.x, point.z, -point.y)


def rounded(values):
    return [round(float(value), 6) for value in values]


def checksum(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


class Fixture:
    def __init__(self):
        self.collection = bpy.data.collections.new("m0_scale_courtyard")
        bpy.context.scene.collection.children.link(self.collection)
        self.materials = {}
        self.colliders = []

    def material(self, name, rgb, roughness=0.78, metallic=0.0):
        material = bpy.data.materials.new(name)
        material.use_nodes = True
        material.use_backface_culling = True
        material.diffuse_color = (*rgb, 1.0)
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (*rgb, 1.0)
        shader.inputs["Roughness"].default_value = roughness
        shader.inputs["Metallic"].default_value = metallic
        self.materials[name] = material

    def mesh(self, name, vertices, faces, position, material):
        mesh = bpy.data.meshes.new(name + "_mesh")
        mesh.from_pydata([runtime_to_blender(v) for v in vertices], [], faces)
        mesh.update()
        editable = bmesh.new()
        editable.from_mesh(mesh)
        bmesh.ops.recalc_face_normals(editable, faces=list(editable.faces))
        editable.to_mesh(mesh)
        editable.free()
        mesh.update()
        obj = bpy.data.objects.new(name, mesh)
        obj.location = runtime_to_blender(position)
        obj.data.materials.append(self.materials[material])
        self.collection.objects.link(obj)
        return obj

    def box(self, name, position, size, material, collider=False):
        x, y, z = (component / 2.0 for component in size)
        vertices = [
            (-x, -y, -z), (x, -y, -z), (x, y, -z), (-x, y, -z),
            (-x, -y, z), (x, -y, z), (x, y, z), (-x, y, z),
        ]
        faces = [(0, 3, 2, 1), (4, 5, 6, 7), (0, 4, 7, 3),
                 (1, 2, 6, 5), (0, 1, 5, 4), (3, 7, 6, 2)]
        obj = self.mesh(name, vertices, faces, position, material)
        if collider:
            self.colliders.append({"name": name + "_collision", "shape": "box",
                                   "position": list(position), "size": list(size)})
        return obj

    def tube(self, name, start, end, radius, material, sides=12, end_radius=None):
        start, end = Vector(start), Vector(end)
        center = (start + end) * 0.5
        axis = (end - start).normalized()
        reference = Vector((0, 1, 0)) if abs(axis.y) < 0.9 else Vector((1, 0, 0))
        side = axis.cross(reference).normalized()
        other = axis.cross(side).normalized()
        vertices = []
        for endpoint, ring_radius in ((start, radius), (end, end_radius or radius)):
            for index in range(sides):
                angle = 2 * pi * index / sides
                point = endpoint - center + ring_radius * (cos(angle) * side + sin(angle) * other)
                vertices.append(tuple(point))
        faces = [tuple(reversed(range(sides))), tuple(range(sides, sides * 2))]
        faces.extend((i, (i + 1) % sides, (i + 1) % sides + sides, i + sides)
                     for i in range(sides))
        return self.mesh(name, vertices, faces, center, material)

    def anchor(self, name, position):
        obj = bpy.data.objects.new(name, None)
        obj.empty_display_type = "PLAIN_AXES"
        obj.empty_display_size = 0.12
        obj.location = runtime_to_blender(position)
        self.collection.objects.link(obj)
        return obj

    def ellipsoid(self, name, position, radii, material, segments=12, rings=6):
        vertices = [(0, -radii[1], 0)]
        for ring in range(1, rings):
            latitude = -pi / 2 + pi * ring / rings
            for segment in range(segments):
                longitude = 2 * pi * segment / segments
                vertices.append((radii[0] * cos(latitude) * cos(longitude),
                                 radii[1] * sin(latitude),
                                 radii[2] * cos(latitude) * sin(longitude)))
        vertices.append((0, radii[1], 0))
        faces = [(0, 1 + (i + 1) % segments, 1 + i) for i in range(segments)]
        for ring in range(rings - 2):
            offset = 1 + ring * segments
            faces.extend((offset + i, offset + (i + 1) % segments,
                          offset + (i + 1) % segments + segments, offset + i + segments)
                         for i in range(segments))
        top = len(vertices) - 1
        offset = 1 + (rings - 2) * segments
        faces.extend((top, offset + i, offset + (i + 1) % segments) for i in range(segments))
        return self.mesh(name, vertices, faces, position, material)


def build_fixture():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for collection in list(bpy.data.collections):
        if collection.name == "Collection":
            bpy.data.collections.remove(collection)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0
    scene.unit_settings.length_unit = "METERS"
    fixture = Fixture()
    palette = {
        "dusty_ground": ((0.39, 0.34, 0.27), 0.94, 0.0),
        "warm_plaster": ((0.71, 0.56, 0.38), 0.88, 0.0),
        "light_plaster": ((0.84, 0.73, 0.53), 0.86, 0.0),
        "stone": ((0.49, 0.46, 0.37), 0.96, 0.0),
        "timber": ((0.27, 0.12, 0.055), 0.78, 0.0),
        "teal_paint": ((0.055, 0.22, 0.20), 0.68, 0.0),
        "worn_metal": ((0.18, 0.20, 0.19), 0.55, 0.55),
        "radio_dark": ((0.035, 0.045, 0.045), 0.64, 0.05),
        "speaker_cloth": ((0.28, 0.26, 0.22), 0.96, 0.0),
        "cream": ((0.87, 0.80, 0.61), 0.80, 0.0),
        "terracotta": ((0.52, 0.22, 0.10), 0.90, 0.0),
        "leaves": ((0.13, 0.24, 0.10), 0.92, 0.0),
        "shirt": ((0.47, 0.24, 0.12), 0.90, 0.0),
        "trousers": ((0.19, 0.22, 0.23), 0.92, 0.0),
        "skin_reference": ((0.55, 0.37, 0.23), 0.85, 0.0),
    }
    for name, (color, roughness, metallic) in palette.items():
        fixture.material(name, color, roughness, metallic)

    box = fixture.box
    box("courtyard_ground", (0, -0.1, 0), (14, 0.2, 14), "dusty_ground", True)
    box("west_boundary_wall", (-6.85, 1.3, 0), (0.3, 2.6, 13.4), "warm_plaster", True)
    box("east_boundary_wall", (6.85, 1.3, 0), (0.3, 2.6, 13.4), "warm_plaster", True)
    box("north_boundary_wall", (0, 1.7, -6.85), (14, 3.4, 0.3), "warm_plaster", True)
    box("south_low_wall", (0, 0.325, 6.85), (14, 0.65, 0.3), "warm_plaster", True)
    box("central_stone_path", (0, 0.004, 0.9), (2.35, 0.008, 7.6), "stone")
    for i in range(5):
        box(f"path_seam_{i:02d}", (0, 0.009, -2.1 + i * 1.4), (2.35, 0.002, 0.025), "dusty_ground")

    # Clear opening is exactly x [-2.775,-1.825], y [0,2.1].
    box("shop_facade_left", (-4.7375, 1.7, -4.8), (3.925, 3.4, 0.25), "light_plaster", True)
    box("shop_facade_right", (2.4375, 1.7, -4.8), (8.525, 3.4, 0.25), "light_plaster", True)
    box("doorway_lintel_wall", (-2.3, 2.75, -4.8), (0.95, 1.3, 0.25), "light_plaster", True)
    box("door_jamb_left", (-2.815, 1.05, -4.65), (0.08, 2.1, 0.08), "timber")
    box("door_jamb_right", (-1.785, 1.05, -4.65), (0.08, 2.1, 0.08), "timber")
    box("door_jamb_header", (-2.3, 2.15, -4.65), (1.11, 0.1, 0.08), "timber")
    fixture.anchor("doorway_center", (-2.3, 1.05, -4.8))
    box("facade_eave", (0, 3.4, -4.55), (13.4, 0.16, 0.62), "timber")
    box("shop_shutter", (3.05, 1.26, -4.655), (2.45, 2.2, 0.035), "teal_paint")
    for i in range(11):
        box(f"shutter_slat_{i:02d}", (3.05, 0.29 + i * 0.19, -4.627), (2.45, 0.025, 0.022), "worn_metal")
    box("shutter_handle", (3.05, 1.05, -4.59), (0.22, 0.04, 0.04), "cream")
    box("shop_sign_board", (3.05, 2.75, -4.61), (2.6, 0.47, 0.08), "teal_paint")
    # An original geometric radio emblem avoids any external font or artwork.
    box("sign_radio_outline", (3.05, 2.75, -4.555), (0.64, 0.28, 0.025), "cream")
    box("sign_radio_inset", (3.05, 2.75, -4.535), (0.56, 0.20, 0.02), "teal_paint")
    for i in range(3):
        box(f"sign_radio_line_{i}", (2.96, 2.69 + i * 0.06, -4.52), (0.25, 0.016, 0.012), "cream")
    fixture.tube("sign_radio_dial", (3.20, 2.75, -4.525), (3.20, 2.75, -4.508), 0.047, "cream")
    box("shop_window_frame", (-4.62, 1.77, -4.635), (1.3, 1.1, 0.09), "timber")
    box("shop_window_recess", (-4.62, 1.77, -4.58), (1.13, 0.93, 0.025), "radio_dark")
    box("shop_window_divider_v", (-4.62, 1.77, -4.55), (0.055, 0.93, 0.025), "timber")
    box("shop_window_divider_h", (-4.62, 1.77, -4.55), (1.13, 0.055, 0.025), "timber")

    box("repair_workbench_top", (0, 0.935, -3), (1.8, 0.1, 0.7), "timber", True)
    for x in (-0.77, 0.77):
        for z in (-3.24, -2.76):
            box(f"repair_workbench_leg_{'l' if x < 0 else 'r'}_{'b' if z < -3 else 'f'}",
                (x, 0.4425, z), (0.09, 0.885, 0.09), "timber")
    # A single simple table blocker makes the collider contract easy to review.
    fixture.colliders.append({"name": "repair_workbench_lower_collision", "shape": "box",
                              "position": [0, 0.4425, -3], "size": [1.66, 0.885, 0.58]})
    box("repair_workbench_brace", (0, 0.30, -3.22), (1.62, 0.1, 0.08), "timber")
    box("radio_body", (0, 1.12, -3), (0.46, 0.27, 0.22), "radio_dark")
    box("radio_speaker", (-0.065, 1.12, -2.884), (0.235, 0.17, 0.012), "speaker_cloth")
    for i in range(5):
        box(f"radio_grille_{i}", (-0.16 + i * 0.047, 1.12, -2.876), (0.009, 0.16, 0.006), "cream")
    fixture.tube("radio_tuning_dial", (0.145, 1.15, -2.889), (0.145, 1.15, -2.86), 0.026, "cream")
    fixture.tube("radio_volume_dial", (0.145, 1.065, -2.889), (0.145, 1.065, -2.86), 0.020, "cream")
    fixture.tube("radio_antenna", (0.16, 1.255, -3.02), (0.21, 1.58, -3.02), 0.006, "worn_metal", 8)
    fixture.anchor("radio_anchor", (0, 1.12, -3))
    box("repair_phone", (-0.61, 0.996, -3.02), (0.075, 0.022, 0.15), "radio_dark")
    box("repair_cloth", (0.61, 0.991, -2.94), (0.28, 0.012, 0.24), "cream")
    box("shop_stool_seat", (1.48, 0.48, -2.85), (0.42, 0.08, 0.42), "teal_paint", True)
    fixture.colliders.append({"name": "shop_stool_base_collision", "shape": "box",
                              "position": [1.48, 0.22, -2.85], "size": [0.32, 0.44, 0.32]})
    for x in (1.32, 1.64):
        box(f"stool_support_{x}", (x, 0.22, -2.85), (0.06, 0.44, 0.32), "timber")
    for i in range(3):
        box(f"backroom_storage_box_{i}", (-4.4 + (i % 2) * 0.57, 0.25 + (i // 2) * 0.5, -5.9),
            (0.5, 0.5, 0.5), "timber", True)

    # Three visual 0.15 m steps; one convex walking ramp is described in JSON.
    for i in range(3):
        height = 0.15 * (i + 1)
        box(f"stoop_step_{i + 1}", (4.7, height / 2, 0.65 - 0.3 * i),
            (1.2, height, 0.3), "stone")
    fixture.colliders.append({
        "name": "stoop_walk_ramp_collision", "shape": "convex", "position": [4.7, 0, 0.35],
        "vertices": [[-0.6, 0, -0.45], [0.6, 0, -0.45], [-0.6, 0, 0.45],
                     [0.6, 0, 0.45], [-0.6, 0.45, -0.45], [0.6, 0.45, -0.45]],
        "note": "Smooth authored traversal proxy for three visible 0.15 m risers."
    })
    box("stoop_platform", (4.7, 0.225, -0.55), (1.2, 0.45, 0.9), "stone", True)

    for index, (x, z) in enumerate(((-5.8, -3.4), (5.8, -3.6))):
        fixture.tube(f"planter_{index}", (x, 0, z), (x, 0.46, z), 0.20, "terracotta", 12, 0.29)
        fixture.tube(f"planter_rim_{index}", (x, 0.42, z), (x, 0.47, z), 0.31, "terracotta", 12)
        fixture.tube(f"planter_soil_{index}", (x, 0.465, z), (x, 0.47, z), 0.26, "dusty_ground", 12)
        fixture.colliders.append({"name": f"planter_{index}_collision", "shape": "box",
                                  "position": [x, 0.235, z], "size": [0.62, 0.47, 0.62]})
        for leaf in range(3):
            angle = leaf * 2 * pi / 3
            tip = (x + 0.23 * cos(angle), 1.03 + leaf * 0.06, z + 0.23 * sin(angle))
            fixture.tube(f"plant_stem_{index}_{leaf}", (x, 0.46, z), tip, 0.018, "leaves", 6)
            fixture.ellipsoid(f"plant_leaf_{index}_{leaf}", tip, (0.17, 0.10, 0.12), "leaves", 8, 4)
    fixture.tube("washing_line", (-5.8, 2.55, -4.24), (-3.4, 2.55, -4.24), 0.008, "timber", 6)
    box("hanging_towel_cream", (-5.12, 2.23, -4.24), (0.48, 0.62, 0.015), "cream")
    box("hanging_towel_terracotta", (-4.4, 2.32, -4.24), (0.36, 0.44, 0.015), "terracotta")

    box("scale_cube_1m", (-5.2, 0.5, 1.5), (1, 1, 1), "teal_paint", True)
    box("meter_reference_post", (-5.84, 0.5, 1.5), (0.04, 1, 0.04), "cream")
    for i in range(5):
        box(f"meter_tick_{i}", (-5.78, i * 0.25 + (0.005 if i == 0 else -0.005 if i == 4 else 0), 1.5),
            (0.12, 0.01, 0.045), "cream")

    # Static geometric scale reference; not a rigged or playable Ayan character.
    cx, cz = 5.2, 1.5
    for side in (-1, 1):
        label = "left" if side < 0 else "right"
        box(f"reference_mannequin_{label}_foot", (cx + side * 0.11, 0.04, cz + 0.035),
            (0.13, 0.08, 0.25), "radio_dark")
        fixture.tube(f"reference_mannequin_{label}_shin", (cx + side * 0.11, 0.10, cz),
                     (cx + side * 0.11, 0.49, cz), 0.05, "trousers")
        fixture.tube(f"reference_mannequin_{label}_thigh", (cx + side * 0.11, 0.49, cz),
                     (cx + side * 0.10, 0.92, cz), 0.065, "trousers")
        fixture.tube(f"reference_mannequin_{label}_upper_arm", (cx + side * 0.23, 1.40, cz),
                     (cx + side * 0.30, 1.14, cz + 0.015), 0.055, "shirt")
        fixture.tube(f"reference_mannequin_{label}_forearm", (cx + side * 0.30, 1.14, cz + 0.015),
                     (cx + side * 0.32, 0.94, cz + 0.025), 0.043, "skin_reference")
        fixture.ellipsoid(f"reference_mannequin_{label}_hand", (cx + side * 0.32, 0.91, cz + 0.025),
                          (0.045, 0.065, 0.043), "skin_reference", 8, 4)
    box("reference_mannequin_hips", (cx, 0.94, cz), (0.31, 0.16, 0.23), "trousers")
    torso = [(-0.15, -0.24, -0.11), (0.15, -0.24, -0.11), (0.21, 0.24, -0.12), (-0.21, 0.24, -0.12),
             (-0.15, -0.24, 0.11), (0.15, -0.24, 0.11), (0.21, 0.24, 0.12), (-0.21, 0.24, 0.12)]
    fixture.mesh("reference_mannequin_torso", torso,
                 [(0, 3, 2, 1), (4, 5, 6, 7), (0, 4, 7, 3), (1, 2, 6, 5), (0, 1, 5, 4), (3, 7, 6, 2)],
                 (cx, 1.21, cz), "shirt")
    fixture.tube("reference_mannequin_neck", (cx, 1.45, cz), (cx, 1.55, cz), 0.045, "skin_reference")
    fixture.ellipsoid("reference_mannequin_head", (cx, 1.64, cz), (0.10, 0.11, 0.10), "skin_reference")
    fixture.anchor("mannequin_ground_reference", (cx, 0, cz))
    fixture.anchor("spawn_reference", (0, 0.05, 4))
    return fixture


def object_manifest(fixture):
    rows = []
    all_bounds = []
    dependency_graph = bpy.context.evaluated_depsgraph_get()
    for obj in sorted(fixture.collection.objects, key=lambda item: item.name):
        matrix = RUNTIME_FROM_BLENDER @ obj.matrix_world @ RUNTIME_FROM_BLENDER.inverted()
        row = {"name": obj.name, "type": obj.type,
               "position": rounded(blender_to_runtime(obj.matrix_world.translation)),
               "world_transform": [rounded(line) for line in matrix]}
        if obj.type == "MESH":
            corners = [blender_to_runtime(obj.matrix_world @ Vector(corner)) for corner in obj.bound_box]
            minimum = [min(point[axis] for point in corners) for axis in range(3)]
            maximum = [max(point[axis] for point in corners) for axis in range(3)]
            row["bounds"] = {"min": rounded(minimum), "max": rounded(maximum)}
            row["size"] = rounded(maximum[axis] - minimum[axis] for axis in range(3))
            evaluated = obj.evaluated_get(dependency_graph)
            mesh = evaluated.to_mesh()
            mesh.calc_loop_triangles()
            row["authoring_vertices"] = len(mesh.vertices)
            row["triangles"] = len(mesh.loop_triangles)
            row["materials"] = [material.name for material in obj.data.materials]
            evaluated.to_mesh_clear()
            all_bounds.extend(corners)
        rows.append(row)
    bounds = {"min": rounded(min(point[axis] for point in all_bounds) for axis in range(3)),
              "max": rounded(max(point[axis] for point in all_bounds) for axis in range(3))}
    return rows, bounds


def read_glb_stats(path):
    data = path.read_bytes()
    magic, version, total = struct.unpack_from("<4sII", data)
    if magic != b"glTF" or version != 2 or total != len(data):
        raise RuntimeError("Invalid generated GLB header")
    length, chunk_type = struct.unpack_from("<I4s", data, 12)
    if chunk_type != b"JSON":
        raise RuntimeError("Expected GLB JSON chunk")
    document = json.loads(data[20:20 + length])
    vertex_count = triangle_count = 0
    for mesh in document.get("meshes", []):
        for primitive in mesh["primitives"]:
            if primitive.get("mode", 4) != 4:
                raise RuntimeError("Golden asset must export triangle primitives")
            vertex_count += document["accessors"][primitive["attributes"]["POSITION"]]["count"]
            triangle_count += document["accessors"][primitive["indices"]]["count"] // 3
    return {"format": "glTF 2.0 binary", "node_count": len(document.get("nodes", [])),
            "mesh_count": len(document.get("meshes", [])), "material_count": len(document.get("materials", [])),
            "exported_vertices": vertex_count, "exported_triangles": triangle_count,
            "external_resource_count": sum(bool(item.get("uri")) for item in document.get("buffers", []))
                                       + sum(bool(item.get("uri")) for item in document.get("images", []))}


def render_preview(path):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.samples = 24
    # Some distribution Blender builds omit OpenImageDenoise; keep review renders portable.
    scene.cycles.use_denoising = False
    scene.render.resolution_x = 1000
    scene.render.resolution_y = 780
    scene.render.resolution_percentage = 100
    scene.world.use_nodes = True
    scene.world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.65, 0.73, 0.82, 1)
    scene.world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.65
    bpy.ops.object.light_add(type="AREA", location=(0, -1, 12))
    bpy.context.object.data.energy = 1800
    bpy.context.object.data.shape = "DISK"
    bpy.context.object.data.size = 9
    bpy.ops.object.camera_add(location=runtime_to_blender((8, 14, 17)))
    camera = bpy.context.object
    direction = Vector(runtime_to_blender((0, 0.65, -0.4))) - camera.location
    camera.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
    camera.data.type = "ORTHO"
    camera.data.ortho_scale = 19.5
    scene.camera = camera
    path.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output-dir", type=Path, default=Path(__file__).resolve().parents[2])
    parser.add_argument("--preview", type=Path)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    root = args.output_dir.resolve()
    for relative in (BLEND_PATH, GLB_PATH, MANIFEST_PATH, METADATA_PATH):
        (root / relative).parent.mkdir(parents=True, exist_ok=True)
    fixture = build_fixture()
    bpy.context.view_layer.update()
    for obj in bpy.context.selected_objects:
        obj.select_set(False)
    for obj in fixture.collection.objects:
        obj.select_set(True)
    bpy.context.scene.render.fps = 30
    bpy.context.scene["fixture_asset_id"] = ASSET_ID
    bpy.context.scene["runtime_units"] = "meters; +Y up after glTF export"
    # Prevent .blend1 backup files from introducing untracked binary copies.
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=str(root / BLEND_PATH), compress=True, check_existing=False)
    bpy.ops.export_scene.gltf(filepath=str(root / GLB_PATH), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_animations=False,
                              export_cameras=False, export_lights=False, export_normals=True,
                              export_texcoords=True, export_materials="EXPORT")
    objects, bounds = object_manifest(fixture)
    stats = read_glb_stats(root / GLB_PATH)
    measured_cube = next(row for row in objects if row["name"] == "scale_cube_1m")
    mannequin = [row for row in objects if row["name"].startswith("reference_mannequin_")]
    mannequin_height = max(row["bounds"]["max"][1] for row in mannequin) - min(row["bounds"]["min"][1] for row in mannequin)
    if measured_cube["size"] != [1.0, 1.0, 1.0] or abs(mannequin_height - 1.75) > 0.00001:
        raise RuntimeError("Scale verification failed")
    manifest = {
        "schema_version": 1, "asset_id": ASSET_ID, "authorship": "Original procedural geometry and materials created for this repository",
        "generator": {"script": SCRIPT_PATH, "blender_version": bpy.app.version_string,
                      "script_sha256": checksum(Path(__file__).resolve())},
        "coordinate_system": {"unit": "meter", "runtime_up": "+Y", "runtime_forward": "-Z",
                              "blender_up": "+Z", "blender_unit_scale": 1.0,
                              "runtime_from_blender": "(x, z, -y)"},
        "files": [{"path": relative, "bytes": (root / relative).stat().st_size,
                   "sha256": checksum(root / relative)} for relative in (BLEND_PATH, GLB_PATH)],
        "export_settings": {"format": "GLB", "selected_collection": "m0_scale_courtyard",
                            "y_up": True, "apply_modifiers": True, "animations": False,
                            "cameras": False, "lights": False, "materials": "EXPORT"},
        "bounds": bounds, "ground_surface_y": 0.0,
        "walkable_floor_xz": {"min": [-6.7, -6.7], "max": [6.7, 6.7]},
        "doorway": {"center": [-2.3, 1.05, -4.8], "clear_width": 0.95, "clear_height": 2.1},
        "anchors": {"spawn_reference": [0, 0.05, 4], "radio_anchor": [0, 1.12, -3],
                    "mannequin_ground_reference": [5.2, 0, 1.5]},
        "scale_verification": {"cube_dimensions_m": measured_cube["size"], "mannequin_height_m": round(mannequin_height, 6),
                               "verified_from": "evaluated source world bounds; inspect Godot import for axis/scale parity"},
        "geometry_stats": stats, "objects": objects, "colliders": fixture.colliders,
        "collision_notes": "No collision or navigation nodes are embedded in the GLB. Collider positions and sizes are Godot world meters. Convex vertices are local to each listed position. Cosmetic details have no required collision.",
    }
    runtime_metadata = {key: manifest[key] for key in (
        "schema_version", "asset_id", "coordinate_system", "bounds", "ground_surface_y",
        "walkable_floor_xz", "doorway", "anchors", "scale_verification", "colliders")}
    (root / METADATA_PATH).write_text(json.dumps(runtime_metadata, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    manifest["files"].append({"path": METADATA_PATH, "bytes": (root / METADATA_PATH).stat().st_size,
                              "sha256": checksum(root / METADATA_PATH)})
    (root / MANIFEST_PATH).write_text(json.dumps(manifest, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print("M0_FIXTURE_RESULT " + json.dumps({"blender": bpy.app.version_string, "bounds": bounds,
                                         "stats": stats, "colliders": len(fixture.colliders),
                                         "files": manifest["files"]}, sort_keys=True))
    if args.preview:
        render_preview(args.preview.resolve())


if __name__ == "__main__":
    main()
