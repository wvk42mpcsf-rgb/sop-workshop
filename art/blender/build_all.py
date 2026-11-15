"""Build, render and export every roster item. Run with Blender 4.x:

    blender --background --python art/blender/build_all.py

Each item script is also runnable on its own.
"""
import importlib
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

STEMS = [
    "bonk_hammer",
    "boom_blaster",
    "punch_glove",
    "thunder_staff",
    "stomp_boots",
    "rocket_dash",
    "grapple_hook",
    "bounce_pad",
    "blink_crystal",
    "banana_peel",
    "snap_trap",
    "spring_mine",
    "fake_box",
    "giant_potion",
    "bubble_shield",
    "speed_soda",
    "angel_wings",
    "ice_wall",
    "meteor_strike",
    "tornado_fan",
]


def main():
    counts = []
    for stem in STEMS:
        mod = importlib.import_module(f"items.{stem}")
        counts.append((stem, mod.build()))
    print("--- tri counts ---")
    for stem, count in counts:
        print(f"{stem}\t{count}")


if __name__ == "__main__":
    main()
