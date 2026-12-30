"""Worked example: an original standing brazier for the starter game's beacon.

    blender --background --python tools/blender/example_brazier.py -- build/assets

Copy this file to start a new asset. Keep the script: it is the source of the
mesh, and changing a number is faster than remodelling.
"""

import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rblx  # noqa: E402

folder = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "build/assets"

rblx.reset()
palette = rblx.Palette(
    "Harbor",
    {
        "iron": (58, 56, 68),
        "iron_light": (92, 88, 104),
        "brass": (201, 142, 72),
        "ember": (255, 122, 48),
        "coal": (48, 34, 34),
    },
)
pieces = []

foot = rblx.lathe("Foot", [(1.5, 0), (1.5, 0.25), (1.1, 0.5), (0.45, 0.8)], 10)
palette.paint(foot, "iron")
pieces.append(foot)

stem = rblx.lathe("Stem", [(0.32, 0.7), (0.26, 2.2), (0.34, 3.6)], 8)
palette.paint(stem, "iron_light")
pieces.append(stem)

ring = rblx.lathe("Ring", [(0.42, 2.0), (0.56, 2.15), (0.56, 2.35), (0.42, 2.5)], 10)
palette.paint(ring, "brass")
pieces.append(ring)

bowl = rblx.lathe("Bowl", [(0.4, 3.5), (1.2, 3.9), (1.7, 4.7), (1.85, 4.75), (1.85, 5.0), (1.6, 5.0), (1.45, 4.75)], 12)
palette.paint(bowl, "iron")
palette.paint(bowl, "brass", lambda face: face.center.z > 4.72 and face.center.xy.length > 1.5)
pieces.append(bowl)

for step in range(4):
    angle = math.pi / 4 + step * math.pi / 2
    prong = rblx.box("Prong", (0.28, 0.5, 1.5), (0, 0, 0), 0.06)
    prong.location = (math.cos(angle) * 1.78, math.sin(angle) * 1.78, 5.1)
    prong.rotation_euler = (0, math.radians(14), angle)
    palette.paint(prong, "iron_light")
    pieces.append(prong)

for step, (radius, height, size) in enumerate([(0.0, 5.05, 0.75), (0.8, 4.95, 0.55), (0.85, 4.95, 0.5), (0.8, 4.98, 0.6)]):
    angle = step * 2 * math.pi / 3 + 0.4
    coal = rblx.lathe("Coal", [(0, -size * 0.6), (size, -0.1), (size * 0.8, size * 0.5), (0, size * 0.75)], 6)
    coal.location = (math.cos(angle) * radius, math.sin(angle) * radius, height)
    coal.rotation_euler = (0.3 * step, 0.2, angle)
    palette.paint(coal, "coal")
    palette.paint(coal, "ember", lambda face: face.normal.z > 0.45)
    pieces.append(coal)

brazier = rblx.rest_on_ground(rblx.join("StandingBrazier", pieces))
report = rblx.export(brazier, folder, budget=1500)
rblx.preview(brazier, os.path.join(folder, "StandingBrazier_preview.png"))
print(f"{report['name']}: {report['triangles']} triangles, {report['size_studs']} studs, no problems")
