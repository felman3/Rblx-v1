"""Tests for rblx.py:  blender --background --python tools/blender/selftest.py"""

import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rblx  # noqa: E402  (imports bpy, so it comes before the next two)

import bmesh  # noqa: E402
import bpy  # noqa: E402

failures = 0


def check(name, condition):
    global failures
    if not condition:
        failures += 1
        print(f"FAIL  {name}")


def fresh(name="Crate"):
    rblx.reset()
    palette = rblx.Palette("Test", {"red": (200, 40, 40), "blue": (40, 60, 200), "white": (240, 240, 240)})
    obj = rblx.box(name, (2, 4, 6), (5, 5, 5), 0.2)
    palette.paint(obj, "red")
    return palette, rblx.rest_on_ground(obj)


def problems(obj, **options):
    return " | ".join(rblx.inspect(obj, **options)["problems"])


def edit(obj, change):
    build = bmesh.new()
    build.from_mesh(obj.data)
    build.faces.ensure_lookup_table()
    change(build)
    build.to_mesh(obj.data)
    build.free()


palette, crate = fresh()
check("a sound mesh has no problems", problems(crate) == "")
check("the origin is at the bottom centre", abs(min(v.co.z for v in crate.data.vertices)) < 1e-6)
check("size is in studs", [round(v, 3) for v in crate.dimensions] == [2, 4, 6])

palette.paint(crate, "blue", lambda face: face.normal.z > 0.9)
top = next(face for face in crate.data.polygons if face.normal.z > 0.9)
uv = crate.data.uv_layers.active.data[top.loop_indices[0]].uv
x, y = int(uv[0] * palette.size), int(uv[1] * palette.size)
at = (y * palette.size + x) * 4
pixel = [round(channel * 255) for channel in palette.image.pixels[at : at + 3]]
check(f"a painted face samples its own colour, got {pixel}", pixel == [40, 60, 200])

_, holed = fresh()
edit(holed, lambda build: bmesh.ops.delete(build, geom=[build.faces[0]], context="FACES_ONLY"))
check("a hole is caught", "holes" in problems(holed))

_, inverted = fresh()
edit(inverted, lambda build: bmesh.ops.reverse_faces(build, faces=build.faces))
check("an inside-out mesh is caught", "inside out" in problems(inverted))

_, twisted = fresh()
edit(twisted, lambda build: bmesh.ops.reverse_faces(build, faces=[build.faces[0]]))
check("one flipped face is caught", "opposite ways" in problems(twisted))

_, heavy = fresh()
check("a triangle budget is enforced", "over the budget" in problems(heavy, budget=10))

_, scaled = fresh()
scaled.scale = (2, 2, 2)
check("unapplied scale is caught", "not applied" in problems(scaled))

_, misnamed = fresh("Crate 01")
check("an awkward name is caught", "name" in problems(misnamed))

rblx.reset()
bare = rblx.box("Bare", (1, 1, 1))
check("missing UVs and material are caught", "no UV map" in problems(bare) and "materials" in problems(bare))

try:
    rblx.export(bare, tempfile.gettempdir())
    check("export refuses a mesh with problems", False)
except SystemExit:
    pass

# What comes back from the exported files is what went in.
palette, crate = fresh()
texture_size = palette.size
with tempfile.TemporaryDirectory() as folder:
    triangles = rblx.export(crate, folder)["triangles"]
    for extension, load in (("fbx", bpy.ops.import_scene.fbx), ("glb", bpy.ops.import_scene.gltf)):
        rblx.reset()
        load(filepath=os.path.join(folder, f"Crate.{extension}"))
        meshes = [obj for obj in bpy.data.objects if obj.type == "MESH"]
        check(f"{extension}: one mesh returns", len(meshes) == 1)
        returned = meshes[0]
        returned.data.calc_loop_triangles()
        bpy.context.view_layer.update()
        corners = [returned.matrix_world @ vertex.co for vertex in returned.data.vertices]
        size = [round(max(c[i] for c in corners) - min(c[i] for c in corners), 2) for i in range(3)]
        check(f"{extension}: same triangle count", len(returned.data.loop_triangles) == triangles)
        check(f"{extension}: same size, got {size}", size == [2, 4, 6])
        images = [image for image in bpy.data.images if image.size[0] == texture_size]
        check(f"{extension}: the palette travels with it", len(images) >= 1)

print("blender helpers: all checks passed" if failures == 0 else f"blender helpers: {failures} failed")
sys.exit(1 if failures else 0)
