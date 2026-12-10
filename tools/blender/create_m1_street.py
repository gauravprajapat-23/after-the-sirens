"""Rebuild editable Blender source and three runtime GLB street packages.
Run with Blender 4.3.x or later:
  blender --background --python tools/blender/create_m1_street.py -- --output .
This is a starter street-kit source; the checked-in GLBs were first generated
by a lightweight glTF fixture writer, not by executing Blender here.
"""
import argparse
import sys
from pathlib import Path
import bpy

PALETTE = {
    "plaster": (.73,.62,.49), "cream": (.88,.81,.69), "brick": (.52,.32,.27),
    "wood": (.26,.19,.13), "teal": (.13,.38,.38), "glass": (.25,.36,.41),
    "concrete": (.44,.43,.41), "steel": (.24,.26,.28),
    "dust": (.56,.51,.45), "dark": (.19,.22,.23), "leaf": (.22,.34,.20),
}
BASE = [
    ("shop_front_left",(-4.2,1.8,-4.55),(1.4,3.6,.35),"cream"),
    ("shop_front_header",(-2.55,3.15,-4.55),(1.9,.9,.35),"cream"),
    ("shop_front_right",(-1.05,1.8,-4.55),(.7,3.6,.35),"plaster"),
    ("upper_facade",(-2.6,5.1,-4.55),(4.7,2.65,.35),"plaster"),
    ("balcony_slab",(-2.6,3.8,-4.02),(4.7,.22,1.25),"concrete"),
    ("upper_window",(-2.6,5.4,-4.33),(1.0,1.3,.08),"glass"),
    ("balcony_rail",(-2.6,4.35,-3.52),(4.25,.09,.09),"steel"),
    ("shop_awning",(-2.6,2.45,-3.95),(3.5,.14,1.25),"teal"),
    ("shop_sign",(-2.6,2.85,-4.32),(2.65,.42,.09),"wood"),
    ("shop_sign_inset",(-2.6,2.85,-4.24),(2.4,.24,.04),"cream"),
    ("shop_shelf",(-4.05,.85,-4.0),(.5,1.7,.4),"wood"),
    ("store_tile",(-2.5,-.04,-3.25),(4.55,.08,2.55),"concrete"),
    ("apartments_body",(2.25,3.1,-4.55),(3.8,6.2,.5),"brick"),
    ("apartments_ledge",(2.25,6.12,-4.25),(4.05,.18,1.1),"concrete"),
    ("lamp_post",(5.65,1.6,-2.8),(.1,3.2,.1),"steel"),
    ("lamp_arm",(5.3,3.17,-2.8),(.75,.08,.08),"steel"),
    ("lamp_head",(4.96,3.12,-2.8),(.48,.16,.28),"dark"),
    ("street_planter",(-5.35,.25,-1.1),(.85,.5,.85),"concrete"),
    ("planter_leaves",(-5.35,.85,-1.1),(.95,.75,.75),"leaf"),
]
# Authored visual kit added for the next Blender rebuild. It deliberately
# does not change the saved/collision gameplay footprint.
BASE.extend([
    ("shop_corner_trim_left",(-4.91,1.8,-4.32),(.12,3.6,.12),"wood"),
    ("shop_corner_trim_right",(-.65,1.8,-4.32),(.12,3.6,.12),"wood"),
    ("shop_door_lintel",(-2.55,2.2,-4.29),(1.65,.16,.16),"wood"),
    ("shop_doorframe_left",(-3.37,1.08,-4.29),(.12,2.16,.13),"wood"),
    ("shop_doorframe_right",(-1.73,1.08,-4.29),(.12,2.16,.13),"wood"),
    ("balcony_upper_rail",(-2.6,4.84,-3.52),(4.15,.07,.07),"steel"),
    ("balcony_lower_rail",(-2.6,4.06,-3.52),(4.15,.07,.07),"steel"),
    ("rain_gutter",(-2.6,6.42,-4.05),(5.1,.13,.18),"steel"),
    ("shop_awning_stripe",(-2.6,2.51,-3.95),(3.44,.024,.24),"cream"),
    ("apartment_pilaster_left",(.41,3.1,-4.25),(.15,6.15,.12),"cream"),
    ("apartment_pilaster_right",(4.09,3.1,-4.25),(.15,6.15,.12),"cream"),
    ("upper_shop_wall_crack_guide",(-4.1,5.7,-4.32),(.07,.75,.03),"dust"),
    ("window_sill_shop",(-2.6,4.63,-4.2),(1.25,.13,.30),"concrete"),
    ("shop_entry_step",(-2.55,.08,-3.72),(1.7,.16,.45),"concrete"),
])
for i in range(5):
    BASE.append((f"balcony_spindle_{i}",(-4.4+i*.90,4.46,-3.52),(.06,.74,.06),"steel"))
for number in range(6):
    BASE.append((f"shop_shutter_groove_{number}",(-.95,.55+number*.31,-4.32),(1.15,.025,.07),"steel"))
for number in range(4):
    x = 1.25 if number % 2 == 0 else 3.25
    y = 4.95 if number < 2 else 2.5
    BASE.append((f"apartments_window_{number}",(x,y,-4.23),(.9,1.15,.08),"glass"))
INTACT = [
    ("intact_street_sign",(4.85,2.55,-4.3),(1.3,.36,.12),"teal"),
    ("window_glass_intact",(3.25,2.5,-4.16),(.74,.95,.04),"glass"),
    ("clean_curb",(4.65,.1,-2.25),(2.5,.2,.26),"concrete"),
]
DAMAGED = [
    ("fallen_sign",(4.3,.32,-2.9),(1.65,.2,.48),"teal"),
    ("broken_window_frame",(3.12,2.24,-4.1),(.09,.75,.1),"wood"),
    ("rubble_main",(5.25,.32,-3.12),(1.55,.65,.75),"concrete"),
    ("rubble_fragment_a",(5.7,.14,-2.35),(.48,.27,.55),"brick"),
    ("rubble_fragment_b",(4.73,.13,-2.4),(.42,.26,.34),"dust"),
    ("dusty_curb",(4.65,.13,-2.25),(2.5,.26,.26),"dust"),
    ("scorched_shop_panel",(-2.6,3.16,-4.25),(.65,.30,.05),"dark"),
    ("dislodged_balcony_rail",(-1.4,3.85,-3.78),(1.45,.09,.09),"steel"),
    ("cracked_plaster_patch",(-3.9,5.12,-4.32),(.31,.85,.045),"dust"),
]

def make_material(name, rgb):
    material = bpy.data.materials.new("ats_" + name)
    material.diffuse_color = (*rgb, 1)
    material.use_nodes = True
    bsdf = material.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    bsdf.inputs["Roughness"].default_value = .9
    return material

def add_box(collection, item, materials):
    name, point, dimensions, material = item
    bpy.ops.mesh.primitive_cube_add(size=1, location=point)
    obj = bpy.context.object
    obj.name = name
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(materials[material])
    # Small edge highlights make modular street pieces read as physical objects
    # rather than harsh cuboids. Keep low-end mobile geometry bounded.
    if min(dimensions) >= 0.08:
        bevel = obj.modifiers.new("M1_subtle_worn_edge", "BEVEL")
        bevel.width = min(0.055, min(dimensions) * 0.17)
        bevel.segments = 2
        bevel.affect = "EDGES"
        normal = obj.modifiers.new("M1_weighted_normals", "WEIGHTED_NORMAL")
        normal.keep_sharp = True
    for parent in list(obj.users_collection):
        parent.objects.unlink(obj)
    collection.objects.link(obj)
    return obj

def add_rubble_chunk(collection, name, position, dimensions, material):
    # Organic-looking fallen masonry; distinct from the authored gameplay
    # collider, which intentionally retains a conservative AABB.
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0, location=position)
    obj = bpy.context.object
    obj.name = name
    obj.scale = tuple(d / 2 for d in dimensions)
    obj.rotation_euler = (0.18, 0.34, -0.23)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    for parent in list(obj.users_collection):
        parent.objects.unlink(obj)
    collection.objects.link(obj)
    obj.data.materials.append(material)
    return obj


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--output", default=".")
    opts = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    output = Path(opts.output).resolve()
    editable = output / "assets_source" / "blender"
    runtime = output / "game" / "assets" / "models"
    editable.mkdir(parents=True, exist_ok=True)
    runtime.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.context.scene.unit_settings.system = "METRIC"
    bpy.context.scene.unit_settings.scale_length = 1.0
    mats = {name:make_material(name,rgb) for name,rgb in PALETTE.items()}
    packages = {}
    for suffix, parts in [("shared",BASE),("intact",INTACT),("damaged",DAMAGED)]:
        collection = bpy.data.collections.new("M1_Neral_"+suffix)
        bpy.context.scene.collection.children.link(collection)
        packages[suffix] = collection
        for part in parts:
            if suffix == "damaged" and part[0].startswith("rubble_"):
                add_rubble_chunk(collection, part[0], part[1], part[2], mats[part[3]])
            else:
                add_box(collection, part, mats)
    # Save the editable master with named variant collections and modifiers.
    bpy.ops.wm.save_as_mainfile(filepath=str(editable / "m1_neral_street.blend"))
    for suffix, collection in packages.items():
        bpy.ops.object.select_all(action="DESELECT")
        for obj in collection.objects:
            obj.select_set(True)
        bpy.context.view_layer.objects.active = next(iter(collection.objects))
        bpy.ops.export_scene.gltf(filepath=str(runtime / ("m1_neral_street_"+suffix+".glb")), export_format="GLB", use_selection=True, export_apply=True)
        print("ATS_M1_BLENDER_EXPORTED",suffix,len(collection.objects))

if __name__ == "__main__":
    main()
