"""
Headless Blender Python script for gd-godot-crazy-cage-football.
Run via: /Applications/Blender.app/Contents/MacOS/Blender --background --python tools/blender_gen_assets.py

Generates:
  - assets/models/floodlight_tower.glb (beveled corner floodlight rig with crossbar & 3 housings)
"""

import math
import sys
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parent.parent
_PKG_ROOT = ROOT.parents[4] / "packages" / "python" / "pypi-agentic-asset-pipeline"
if _PKG_ROOT.is_dir() and str(_PKG_ROOT) not in sys.path:
    sys.path.insert(0, str(_PKG_ROOT))

from agentic_asset_pipeline.blender import add_bevel, clear_scene, create_material, export_glb  # noqa: E402

MODELS_DIR = ROOT / "assets" / "models"
MODELS_DIR.mkdir(parents=True, exist_ok=True)


def build_floodlight_tower() -> None:
    clear_scene()
    mat_steel = create_material("Steel", (0.22, 0.25, 0.30, 1.0), metallic=0.85, roughness=0.35)
    mat_housing = create_material("Housing", (0.12, 0.14, 0.18, 1.0), metallic=0.6, roughness=0.4)
    mat_lens = create_material("Lens", (0.95, 0.98, 1.0, 1.0), metallic=0.1, roughness=0.1, emission=(0.95, 0.98, 1.0, 1.0), emission_strength=3.0)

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

    export_glb(MODELS_DIR / "floodlight_tower.glb")


if __name__ == "__main__":
    build_floodlight_tower()
    print("Blender floodlight_tower.glb export complete!")
