#!/usr/bin/env python3
"""
Generate Launchpad's Icon Composer Liquid Glass AppIcon.icon bundle
faithfully recreating Apple's official 3x3 colorful Launchpad tiles
with authentic macOS 26/27 Liquid Glass depth, specular highlights,
translucency, and Light/Dark/Clear/Tinted appearance support.
"""
import json, os, math

from pathlib import Path
OUT_DIR = str(Path(__file__).resolve().parents[3] / "Launchpad" / "Launchpad" / "Resources" / "AppIcon.icon")
ASSETS_DIR = os.path.join(OUT_DIR, "Assets")
os.makedirs(ASSETS_DIR, exist_ok=True)

# Exact 3x3 tile layout in 1024x1024 full-bleed Icon Composer canvas
# (scaled proportionally from official Launchpad AppIcon.icns 824px inner squircle -> 1024px)
TILE_SIZE = 184.0
ORIGINS = [172.0, 420.0, 668.0]  # 172 + 184 + 64 = 420, 420 + 184 + 64 = 668, 668 + 184 + 172 = 1024
CORNER_R = 44.0

# Exact sampled vertical linear gradients (top -> bottom) from official Launchpad AppIcon.icns
TILES = [
    # Row 0
    (0, 0, "Green",  "#86F674", "#00DB2F"),
    (0, 1, "Yellow", "#FFE038", "#FFB800"),
    (0, 2, "Orange", "#FCB108", "#F27918"),
    # Row 1
    (1, 0, "Red",    "#FF523B", "#CC1D02"),
    (1, 1, "Silver", "#DAE8ED", "#8F9497"),
    (1, 2, "Pink",   "#FF3F6A", "#FF6879"),
    # Row 2
    (2, 0, "Purple", "#CE7DF0", "#9144C7"),
    (2, 1, "Blue",   "#00E1FF", "#1E78F3"),
    (2, 2, "Teal",   "#68ECE5", "#00C892"),
]

def squircle_path(x, y, s, r):
    """Smooth Apple continuous-curvature rounded square (superellipse-approximated cubic Bezier)."""
    # Apple's continuous corner uses k ≈ 1.28 * r tangent offset for G2 smoothness
    c = r * 1.22
    k = r * 0.44
    x0, y0, x1, y1 = x, y, x + s, y + s
    return (
        f"M {x0+c:.2f},{y0:.2f} "
        f"L {x1-c:.2f},{y0:.2f} "
        f"C {x1-k:.2f},{y0:.2f} {x1:.2f},{y0+k:.2f} {x1:.2f},{y0+c:.2f} "
        f"L {x1:.2f},{y1-c:.2f} "
        f"C {x1:.2f},{y1-k:.2f} {x1-k:.2f},{y1:.2f} {x1-c:.2f},{y1:.2f} "
        f"L {x0+c:.2f},{y1:.2f} "
        f"C {x0+k:.2f},{y1:.2f} {x0:.2f},{y1-k:.2f} {x0:.2f},{y1-c:.2f} "
        f"L {x0:.2f},{y0+c:.2f} "
        f"C {x0:.2f},{y0+k:.2f} {x0+k:.2f},{y0:.2f} {x0+c:.2f},{y0:.2f} Z"
    )

layers = []
for ri, ci, name, c_top, c_bot in TILES:
    x = ORIGINS[ci]
    y = ORIGINS[ri]
    fname = f"tile-{ri}-{ci}.svg"
    d = squircle_path(x, y, TILE_SIZE, CORNER_R)
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="1024" height="1024" viewBox="0 0 1024 1024">
  <defs>
    <linearGradient id="g_{ri}_{ci}" x1="0" y1="{y:.1f}" x2="0" y2="{y+TILE_SIZE:.1f}" gradientUnits="userSpaceOnUse">
      <stop offset="0%" stop-color="{c_top}"/>
      <stop offset="100%" stop-color="{c_bot}"/>
    </linearGradient>
  </defs>
  <path d="{d}" fill="url(#g_{ri}_{ci})"/>
</svg>
'''
    with open(os.path.join(ASSETS_DIR, fname), "w", encoding="utf-8") as f:
        f.write(svg)
    layers.append({
        "glass": True,
        "image-name": fname,
        "name": f"Tile {name}",
    })

icon_json = {
    "features": [
        "specular-location"
    ],
    "fill-specializations": [
        {
            "value": "system-light"
        },
        {
            "appearance": "dark",
            "value": "system-dark"
        }
    ],
    "groups": [
        {
            "blur-material": 0.2,
            "layers": layers,
            "refractivity": {
                "depth": 0,
                "enabled": False,
                "strength": 0.5
            },
            "shadow": {
                "kind": "neutral",
                "opacity": 0.45
            },
            "specular": "inside",
            "translucency": {
                "enabled": True,
                "value": 0.18
            }
        }
    ],
    "supported-platforms": {
        "squares": "shared"
    }
}

with open(os.path.join(OUT_DIR, "icon.json"), "w", encoding="utf-8") as f:
    json.dump(icon_json, f, indent=2)
    f.write("\n")

print(f"Generated Liquid Glass AppIcon.icon with {len(layers)} tile SVGs at {OUT_DIR}")
