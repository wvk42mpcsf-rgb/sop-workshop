#!/usr/bin/env python3
"""Stick-figure preview of every keyframe in out/*.rbxmx (schematic R15 proportions, not the real rig).
Run from the repo root: python3 animations/roblox-dev/preview.py  ->  animations/roblox-dev/preview/*.png
Side view: character faces left (-Z). Front view: as seen from in front."""
import glob, os, xml.etree.ElementTree as ET
import numpy as np
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

HERE = os.path.dirname(os.path.abspath(__file__))
# joint pivot offsets in the parent's frame, and the bone tip for drawing
CHILD_OFFSET = {
    "LowerTorso": (0, 0, 0), "UpperTorso": (0, 0.2, 0), "Head": (0, 1.0, 0),
    "LeftUpperArm": (-1.0, 0.8, 0), "RightUpperArm": (1.0, 0.8, 0),
    "LeftLowerArm": (0, -1.0, 0), "RightLowerArm": (0, -1.0, 0),
    "LeftHand": (0, -0.9, 0), "RightHand": (0, -0.9, 0),
    "LeftUpperLeg": (-0.5, -0.2, 0), "RightUpperLeg": (0.5, -0.2, 0),
    "LeftLowerLeg": (0, -1.1, 0), "RightLowerLeg": (0, -1.1, 0),
    "LeftFoot": (0, -1.1, 0), "RightFoot": (0, -1.1, 0),
}
TIP = {"Head": (0, 0.9, 0), "LeftHand": (0, -0.35, 0), "RightHand": (0, -0.35, 0),
       "LeftFoot": (0, -0.1, -0.5), "RightFoot": (0, -0.1, -0.5), "UpperTorso": (0, 0.8, 0)}

def cframe(el):
    v = {c.tag: float(c.text) for c in el}
    R = np.array([[v["R00"], v["R01"], v["R02"]], [v["R10"], v["R11"], v["R12"]], [v["R20"], v["R21"], v["R22"]]])
    return np.array([v["X"], v["Y"], v["Z"]]), R

def walk(item, pos, rot, segs):
    for child in item.findall("Item"):
        if child.get("class") != "Pose":
            continue
        props = child.find("Properties")
        name = props.find("string[@name='Name']").text
        p, R = cframe(props.find("CoordinateFrame[@name='CFrame']"))
        jpos = pos + rot @ np.array(CHILD_OFFSET.get(name, (0, 0, 0)), float)
        crot = rot @ R
        jpos = jpos + crot @ p
        segs.append((pos if name not in ("LowerTorso",) else jpos, jpos, name))
        if name in TIP:
            segs.append((jpos, jpos + crot @ np.array(TIP[name], float), name))
        walk(child, jpos, crot, segs)

def frames(path):
    root = ET.parse(path).getroot().find("Item")
    out = []
    for kf in root.findall("Item"):
        props = kf.find("Properties")
        t = float(props.find("float[@name='Time']").text)
        marks = [m.find("Properties/string[@name='Name']").text for m in kf.findall("Item") if m.get("class") == "KeyframeMarker"]
        hrp = [i for i in kf.findall("Item") if i.get("class") == "Pose"]
        segs = []
        if hrp:
            walk(hrp[0], np.array([0, 2.5, 0.0]), np.eye(3), segs)
        out.append((t, marks, segs))
    return sorted(out, key=lambda f: f[0])

os.makedirs(os.path.join(HERE, "preview"), exist_ok=True)
for path in sorted(glob.glob(os.path.join(HERE, "out", "*.rbxmx"))):
    fr = [f for f in frames(path) if f[2]]
    fig, axes = plt.subplots(2, len(fr), figsize=(2.0 * len(fr), 4.6))
    for i, (t, marks, segs) in enumerate(fr):
        for row, (a, b) in enumerate(((2, 1), (0, 1))):
            ax = axes[row][i]
            for s, e, n in segs:
                col = "tab:red" if n.startswith("Right") else "tab:blue" if n.startswith("Left") else "k"
                ax.plot([s[a], e[a]], [s[b], e[b]], color=col, lw=2)
            ax.axhline(0, color="0.7", lw=0.8)
            ax.set_xlim(-3, 3); ax.set_ylim(-0.5, 5.2); ax.set_aspect("equal"); ax.axis("off")
            if row == 0:
                ax.set_title(f"{t:.3f}s ({round(t*60)}F)\n" + ",".join(m for m in marks), fontsize=7)
    fig.suptitle(os.path.basename(path) + "   top: side view (faces left)  bottom: front view   red = right side", fontsize=8)
    out = os.path.join(HERE, "preview", os.path.basename(path).replace(".rbxmx", ".png"))
    fig.savefig(out, dpi=80, bbox_inches="tight"); plt.close(fig)
    print("wrote", out)
