"""
Headless Blender Python script for gd-godot-crazy-cage-football.
Run via: /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_gen_assets.py

Generates:
  - assets/models/floodlight_tower.glb (beveled corner floodlight rig with crossbar & 3 housings)
"""

import math
from pathlib import Path
import bpy

MODELS_DIR = Path(__file__).resolve().parent.parent / "assets" / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def create_material(name: str, color: tuple, metallic: float = 0.7, roughness: float = 0.3, emission: tuple = None):
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = color
        bsdf.inputs["Metallic"].default_value = metallic
        bsdf.inputs["Roughness"].default_value = roughness
        if emission is not None:
            if "Emission Color" in bsdf.inputs:
                bsdf.inputs["Emission Color"].default_value = emission
                bsdf.inputs["Emission Strength"].default_value = 3.0
    return mat


def add_bevel(obj, width: float = 0.02, segments: int = 2) -> None:
    mod = obj.modifiers.new(name="Bevel", type="BEVEL")
    mod.width = width
    mod.segments = segments
    mod.limit_method = "ANGLE"


def build_floodlight_tower() -> None:
    clear_scene()
    mat_steel = create_material("Steel", (0.22, 0.25, 0.30, 1.0), metallic=0.85, roughness=0.35)
    mat_housing = create_material("Housing", (0.12, 0.14, 0.18, 1.0), metallic=0.6, roughness=0.4)
    mat_lens = create_material("Lens", (0.95, 0.98, 1.0, 1.0), metallic=0.1, roughness=0.1, emission=(0.95, 0.98, 1.0, 1.0))

    # Vertical Mast
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.12, depth=3.2, location=(0, 0, 1.6))
    mast = bpy.context.active_object
    mast.data.materials.append(mat_steel)

    # Crossbar
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 3.2))
    bar = bpy.context.active_object
    bar.scale = (1.35, 0.14, 0.14)
    bpy.ops.object.transform_apply(scale=True)
    bar.data.materials.append(mat_steel)
    add_bevel(bar, 0.02, 2)

    # 3 Angled Floodlight Housings + Emissive Lenses
    for lx in (-0.48, 0.0, 0.48):
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(lx, 0.12, 3.35), rotation=(math.radians(32), 0, 0))
        box = bpy.context.active_object
        box.scale = (0.34, 0.22, 0.24)
        bpy.ops.object.transform_apply(scale=True)
        box.data.materials.append(mat_housing)
        add_bevel(box, 0.015, 1)

        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(lx, 0.22, 3.29), rotation=(math.radians(32), 0, 0))
        lens = bpy.context.active_object
        lens.scale = (0.28, 0.04, 0.18)
        bpy.ops.object.transform_apply(scale=True)
        lens.data.materials.append(mat_lens)

    bpy.ops.export_scene.gltf(
        filepath=str(MODELS_DIR / "floodlight_tower.glb"),
        export_format="GLB",
        export_apply=True,
    )


if __name__ == "__main__":
    build_floodlight_tower()
    print("Blender floodlight_tower.glb export complete!")
