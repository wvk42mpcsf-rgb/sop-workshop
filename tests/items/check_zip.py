#!/usr/bin/env python3
"""Confirm the licensed reference ZIP has no executable hooks or installers."""
import sys
import zipfile

PATH = "1-SOP-DROPTOP-LICENSED-REFERENCE-SOURCES.zip"
BAD_SUFFIX = (".sh", ".ps1", ".cmd", ".bat", ".command", ".exe", ".dll")


def main() -> int:
    z = zipfile.ZipFile(PATH)
    names = z.namelist()
    errors = []
    if "README-LICENSED-ZIP.txt" not in names:
        errors.append("missing README-LICENSED-ZIP.txt")
    else:
        text = z.read("README-LICENSED-ZIP.txt").decode("utf-8", "replace").lower()
        if "do not run" not in text or "hook" not in text:
            errors.append("README does not warn against running hooks")
    for info in z.infolist():
        name = info.filename
        if name.endswith("/"):
            continue
        low = name.lower()
        for suf in BAD_SUFFIX:
            if low.endswith(suf):
                errors.append(f"executable name: {name}")
                break
        if low.endswith("/.claude/settings.json") or low.endswith(".claude/settings.json"):
            errors.append(f"auto-discovered hook settings: {name}")
        if "/.claude/hooks/" in low and not low.endswith(".txt"):
            errors.append(f"hook path not renamed to text: {name}")
        mode = (info.external_attr >> 16) & 0o777
        if mode & 0o111:
            errors.append(f"exec bit {mode:04o} on {name}")
    if errors:
        print("\n".join(errors))
        return 1
    print(f"zip ok ({len(names)} entries, no executable hooks or installers)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
