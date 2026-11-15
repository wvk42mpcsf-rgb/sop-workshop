"""Stomp Boots. Yellow boot, dark sole, orange shock rune."""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import style

YELLOW = (0.96, 0.75, 0.16)
SOLE = (0.18, 0.12, 0.08)
WHITE = (0.95, 0.95, 0.96)
ORANGE = (1.0, 0.36, 0.12)


def build():
    style.reset_scene()
    style.box("Boot", (0, -0.05, 0.38), (0.55, 1.05, 0.5), YELLOW)
    style.box("Toe", (0, -0.45, 0.22), (0.58, 0.4, 0.28), YELLOW)
    style.box("Sole", (0, -0.1, 0.08), (0.64, 1.25, 0.14), SOLE)
    style.box("Cuff", (0, 0.28, 0.62), (0.48, 0.28, 0.22), WHITE)
    style.box("Rune", (0, -0.35, 0.18), (0.22, 0.22, 0.06), ORANGE, emit=2)
    style.torus("Orbit", (0, 0, 0.95), 0.32, 0.028, ORANGE, rot=(1.0, 0.2, 0), emit=4)
    return style.publish("StompBoots", "stomp-boots")


if __name__ == "__main__":
    build()
