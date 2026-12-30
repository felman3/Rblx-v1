"""Helpers for making Roblox-ready meshes in Blender with Python.

Run a script that uses them with Blender itself:

    blender --background --python my_asset.py -- out_folder

or with the `bpy` package (pip install bpy). One Blender unit becomes one stud
when Studio's importer has Scale Unit set to Stud.

The approach is one mesh and one tiny palette texture per asset. Every asset
that shares a palette also shares a texture, which keeps a scene cheap and its
colours consistent.
"""

import json
import math
import os
import re

import bpy  # First: with the bpy package, this is what makes the next two importable.

import bmesh
from mathutils import Vector

MAX_TRIANGLES = 20_000  # Roblox refuses more than this per mesh.
MAX_TEXTURE = 4096
SWATCH = 8  # Pixels per colour. Wide swatches do not bleed when mipmapped.


def reset():
    """Empties the scene, so each asset starts from the same place."""
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "NONE"


# Palette --------------------------------------------------------------------


class Palette:
    """Named sRGB colours packed into one small square texture."""

    def __init__(self, name, colors):
        self.name = name
        self.colors = colors
        self.order = list(colors)
        self.grid = max(1, math.ceil(math.sqrt(len(colors))))
        size = 2 ** math.ceil(math.log2(self.grid * SWATCH))
        self.cell = size / self.grid
        self.size = size
        self.image = bpy.data.images.new(f"{name}_palette", size, size)
        pixels = [1.0] * (size * size * 4)
        for y in range(size):
            for x in range(size):
                index = int(y / self.cell) * self.grid + int(x / self.cell)
                rgb = colors[self.order[min(index, len(self.order) - 1)]]
                at = (y * size + x) * 4
                pixels[at : at + 3] = [channel / 255 for channel in rgb]
        self.image.pixels = pixels
        self.material = self._material()

    def _material(self):
        material = bpy.data.materials.new(self.name)
        if hasattr(material, "use_nodes"):
            material.use_nodes = True
        nodes, links = material.node_tree.nodes, material.node_tree.links
        shader = next(node for node in nodes if node.type == "BSDF_PRINCIPLED")
        shader.inputs["Roughness"].default_value = 0.85
        texture = nodes.new("ShaderNodeTexImage")
        texture.image = self.image
        texture.interpolation = "Closest"
        links.new(texture.outputs["Color"], shader.inputs["Base Color"])
        return material

    def uv(self, color):
        index = self.order.index(color)
        column, row = index % self.grid, index // self.grid
        return ((column + 0.5) / self.grid, (row + 0.5) / self.grid)

    def paint(self, obj, color, faces=None):
        """Points faces at a swatch. `faces` is a test on a polygon, or None for all."""
        mesh = obj.data
        if not mesh.uv_layers:
            mesh.uv_layers.new(name="UVMap")
        if not mesh.materials:
            mesh.materials.append(self.material)
        layer, target = mesh.uv_layers.active.data, self.uv(color)
        for polygon in mesh.polygons:
            if faces is None or faces(polygon):
                for loop in polygon.loop_indices:
                    layer[loop].uv = target


# Shapes ---------------------------------------------------------------------


def lathe(name, profile, sides=12):
    """A closed solid of revolution around Z. `profile` lists (radius, height)
    from bottom to top; the first and last radius may be 0 to make a point."""
    mesh = bpy.data.meshes.new(name)
    build = bmesh.new()
    rings = []
    for radius, height in profile:
        if radius <= 1e-6:
            rings.append([build.verts.new((0, 0, height))])
        else:
            rings.append(
                [
                    build.verts.new(
                        (
                            radius * math.cos(2 * math.pi * step / sides),
                            radius * math.sin(2 * math.pi * step / sides),
                            height,
                        )
                    )
                    for step in range(sides)
                ]
            )
    for lower, upper in zip(rings, rings[1:]):
        for step in range(sides):
            after = (step + 1) % sides
            corners = []
            for vertex in (
                lower[step % len(lower)],
                lower[after % len(lower)],
                upper[after % len(upper)],
                upper[step % len(upper)],
            ):
                if vertex not in corners:
                    corners.append(vertex)
            if len(corners) >= 3:
                build.faces.new(corners)
    for ring, flip in ((rings[0], True), (rings[-1], False)):
        if len(ring) > 1:
            _cap(build, ring, flip)
    bmesh.ops.recalc_face_normals(build, faces=build.faces)
    build.to_mesh(mesh)
    build.free()
    return _link(name, mesh)


def _cap(build, ring, flip):
    # A fan around a centre point: no n-gons, which Roblox asks to avoid.
    centre = build.verts.new(sum((vertex.co for vertex in ring), Vector()) / len(ring))
    for step, vertex in enumerate(ring):
        after = ring[(step + 1) % len(ring)]
        build.faces.new((after, vertex, centre) if flip else (vertex, after, centre))


def box(name, size, center=(0, 0, 0), bevel=0.0):
    """A box, optionally with softened edges that catch the light."""
    mesh = bpy.data.meshes.new(name)
    build = bmesh.new()
    bmesh.ops.create_cube(build, size=1)
    bmesh.ops.scale(build, verts=build.verts, vec=size)
    if bevel > 0:
        bmesh.ops.bevel(build, geom=list(build.edges), offset=bevel, segments=1, affect="EDGES")
    bmesh.ops.translate(build, verts=build.verts, vec=center)
    build.to_mesh(mesh)
    build.free()
    return _link(name, mesh)


def _link(name, mesh):
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def join(name, objects):
    """Merges painted pieces into one mesh, so the asset is one draw call."""
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.context.view_layer.objects.active = objects[0]
    if len(objects) > 1:
        bpy.ops.object.join()
    result = bpy.context.view_layer.objects.active
    result.name = result.data.name = name
    return result


def rest_on_ground(obj):
    """Applies transforms and puts the origin at the bottom centre."""
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    points = [vertex.co for vertex in obj.data.vertices]
    middle_x = (min(p.x for p in points) + max(p.x for p in points)) / 2
    middle_y = (min(p.y for p in points) + max(p.y for p in points)) / 2
    offset = Vector((middle_x, middle_y, min(p.z for p in points)))
    for vertex in obj.data.vertices:
        vertex.co -= offset
    return obj


# Checks ---------------------------------------------------------------------


def inspect(obj, budget=MAX_TRIANGLES):
    """Measures a mesh against Roblox's published limits. Returns a report whose
    `problems` list is empty when the mesh is ready."""
    mesh, problems = obj.data, []
    mesh.calc_loop_triangles()
    triangles = len(mesh.loop_triangles)
    if triangles == 0:
        problems.append("the mesh is empty")
    if triangles > min(budget, MAX_TRIANGLES):
        problems.append(f"{triangles} triangles, over the budget of {min(budget, MAX_TRIANGLES)}")

    build = bmesh.new()
    build.from_mesh(mesh)
    open_edges = sum(1 for edge in build.edges if len(edge.link_faces) < 2)
    shared_edges = sum(1 for edge in build.edges if len(edge.link_faces) > 2)
    inside_out = sum(1 for edge in build.edges if len(edge.link_faces) == 2 and not edge.is_contiguous)
    flat_faces = sum(1 for face in build.faces if face.calc_area() < 1e-8)
    loose = sum(1 for vertex in build.verts if not vertex.link_faces)
    ngons = sum(1 for face in build.faces if len(face.verts) > 4)
    volume = build.calc_volume(signed=True) if triangles else 0
    build.free()

    for count, meaning in (
        (open_edges, "open edges: the mesh has holes"),
        (shared_edges, "edges shared by more than two faces"),
        (inside_out, "edges where neighbouring faces point opposite ways"),
        (flat_faces, "faces with no area"),
        (loose, "loose vertices"),
        (ngons, "faces with more than four corners"),
    ):
        if count:
            problems.append(f"{count} {meaning}")
    if triangles and volume <= 0:
        problems.append("the mesh is inside out or has no volume")
    if not mesh.uv_layers:
        problems.append("no UV map")
    if len(mesh.materials) != 1:
        problems.append(f"{len(mesh.materials)} materials: a Roblox mesh uses one")
    if any(abs(value - 1) > 1e-4 for value in obj.scale) or any(abs(value) > 1e-4 for value in obj.rotation_euler):
        problems.append("rotation or scale is not applied")
    if not re.fullmatch(r"[A-Za-z][A-Za-z0-9_]*", obj.name):
        problems.append("the name should use only letters, digits and underscores")

    influences = max((len(vertex.groups) for vertex in mesh.vertices), default=0)
    if influences > 4:
        problems.append(f"a vertex follows {influences} bones; Roblox allows 4")

    textures = []
    for material in filter(None, mesh.materials):
        for node in material.node_tree.nodes if material.node_tree else []:
            if node.type == "TEX_IMAGE" and node.image:
                width, height = node.image.size
                textures.append([node.image.name, width, height])
                if max(width, height) > MAX_TEXTURE:
                    problems.append(f"texture {node.image.name} is over {MAX_TEXTURE} pixels")

    return {
        "name": obj.name,
        "triangles": triangles,
        "size_studs": [round(value, 3) for value in obj.dimensions],
        "volume": round(volume, 3),
        "textures": textures,
        "problems": problems,
    }


# Output ---------------------------------------------------------------------


def export(obj, folder, budget=MAX_TRIANGLES):
    """Writes <name>.fbx, .glb and a report, but only if the mesh passes."""
    os.makedirs(folder, exist_ok=True)
    report = inspect(obj, budget)
    if report["problems"]:
        raise SystemExit(f"{obj.name} is not ready:\n  " + "\n  ".join(report["problems"]))

    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    for image in {node.image for m in obj.data.materials for node in m.node_tree.nodes if node.type == "TEX_IMAGE"}:
        # FBX can only embed an image that exists as a file.
        path = os.path.join(os.path.abspath(folder), f"{image.name}.png")
        image.filepath_raw, image.file_format = path, "PNG"
        image.save()

    base = os.path.join(folder, obj.name)
    # The settings Roblox documents for Blender: art/modeling/export-requirements.
    bpy.ops.export_scene.fbx(
        filepath=base + ".fbx",
        use_selection=True,
        apply_scale_options="FBX_SCALE_UNITS",
        path_mode="COPY",
        embed_textures=True,
        add_leaf_bones=False,
        bake_anim=False,
        mesh_smooth_type="FACE",
    )
    bpy.ops.export_scene.gltf(filepath=base + ".glb", use_selection=True, export_format="GLB")
    with open(base + ".json", "w", encoding="utf-8") as file:
        json.dump(report, file, indent=2)
        file.write("\n")
    return report


def preview(obj, path, size=512, samples=24):
    """Renders the asset from three-quarter view, with a 5-stud player-sized
    block beside it for scale."""
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = False
    scene.render.resolution_x = scene.render.resolution_y = size
    scene.view_settings.view_transform = "Standard"

    world = bpy.data.worlds.new("Preview")
    scene.world = world
    if hasattr(world, "use_nodes"):
        world.use_nodes = True
    background = next(node for node in world.node_tree.nodes if node.type == "BACKGROUND")
    background.inputs["Color"].default_value = (0.55, 0.62, 0.72, 1)
    background.inputs["Strength"].default_value = 0.7

    temporary = []
    reach = max(obj.dimensions)
    player = box("ScaleReference", (2, 1, 5), (obj.dimensions.x / 2 + 2.2, 0, 2.5), 0.1)
    ground = box("Ground", (reach * 40, reach * 40, 0.1), (0, 0, -0.05))
    for helper, shade in ((player, 0.5), (ground, 0.3)):
        material = bpy.data.materials.new(helper.name)
        if hasattr(material, "use_nodes"):
            material.use_nodes = True
        shader = next(node for node in material.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
        shader.inputs["Base Color"].default_value = (shade, shade, shade, 1)
        helper.data.materials.append(material)
        temporary.append(helper)

    sun_data = bpy.data.lights.new("Sun", "SUN")
    sun_data.energy, sun_data.angle = 3.2, 0.1
    sun = bpy.data.objects.new("Sun", sun_data)
    sun.rotation_euler = (math.radians(48), 0, math.radians(35))

    camera_data = bpy.data.cameras.new("Camera")
    camera = bpy.data.objects.new("Camera", camera_data)
    right = obj.dimensions.x / 2 + 3.4
    target = Vector(((right - obj.dimensions.x / 2) / 2, 0, max(obj.dimensions.z, 5) * 0.48))
    distance = max(obj.dimensions.z, 5, right + obj.dimensions.x / 2) * 1.9
    camera.location = target + Vector((-0.45, -1, 0.42)).normalized() * distance
    camera.rotation_euler = (target - camera.location).to_track_quat("-Z", "Y").to_euler()
    for extra in (sun, camera):
        scene.collection.objects.link(extra)
        temporary.append(extra)
    scene.camera = camera

    scene.render.filepath = os.path.abspath(path)
    bpy.ops.render.render(write_still=True)
    for extra in temporary:
        bpy.data.objects.remove(extra, do_unlink=True)
