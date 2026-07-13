#!/usr/bin/env python3
"""Map .font(.system(size: N * scaleVar, ...)) to .gameFont(.style, scale: scaleVar)."""

import re
import sys
from pathlib import Path

# raw pt -> (style, allowed weights); weight None = any
SIZE_STYLE = {
    10: [
        ("micro", {".semibold"}),
        ("microBold", {".bold"}),
        ("microHeavy", {".heavy"}),
    ],
    11: [
        ("caption", {".semibold"}),
        ("captionBold", {".bold"}),
        ("captionHeavy", {".heavy"}),
    ],
    12: [
        ("hint", {".semibold"}),
        ("statLabel", {".semibold"}),
        ("chip", {".bold", ".heavy"}),
        ("chipBold", {".bold"}),
    ],
    13: [
        ("body", {".semibold"}),
        ("bodyBold", {".bold"}),
        ("progressLabel", {".bold"}),
        ("captionHeavy", {".heavy"}),
    ],
    14: [
        ("chip", {".semibold", ".bold", ".heavy"}),
        ("chipBold", {".bold"}),
        ("link", {".bold"}),
    ],
    15: [("rowTitle", {".heavy", ".bold", ".black"})],
    16: [("subtitle", {".bold", ".semibold", ".heavy"})],
    17: [("section", {".bold", ".semibold", ".heavy"})],  # normalize to 18 section pt
    18: [("section", {".heavy", ".bold", ".black"})],
    20: [("statValue", {".black", ".bold", ".heavy"}), ("rankName", {".heavy"})],
    21: [("rankName", {".heavy", ".bold"})],
    22: [("rankName", {".bold", ".heavy", ".medium"})],
    24: [("hero", {".black", ".heavy", ".bold"})],
    26: [("heroLarge", {".black", ".heavy"})],
    28: [("heroLarge", {".heavy", ".black"})],
}

# normalize odd sizes to canonical before lookup
NORMALIZE = {17: 18, 21: 20, 22: 20}

PATTERN = re.compile(
    r"\.font\(\.system\(size:\s*"
    r"(?P<size>\d+(?:\.\d+)?)\s*\*\s*(?P<scale>\w+)"
    r"(?:,\s*weight:\s*(?P<weight>\.\w+))?"
    r"(?:,\s*design:\s*\.rounded)?"
    r"\)\)"
)


def pick_style(size, weight):
    raw = int(round(size))
    raw = NORMALIZE.get(raw, raw)
    options = SIZE_STYLE.get(raw)
    if not options:
        return None
    w = weight or ".semibold"
    for style, allowed in options:
        if allowed is None or w in allowed:
            return style
    return options[0][0]


def migrate_text(text: str) -> tuple[str, int]:
    count = 0

    def repl(m: re.Match) -> str:
        nonlocal count
        size = float(m.group("size"))
        scale = m.group("scale")
        weight = m.group("weight")
        style = pick_style(size, weight)
        if style is None:
            return m.group(0)
        count += 1
        return f".gameFont(.{style}, scale: {scale})"

    return PATTERN.sub(repl, text), count


def main() -> None:
    base = Path(__file__).resolve().parents[1] / "mylifeos" / "mylifeos"
    skip = {"HonorHallPageLayout.swift", "BasePageLayout.swift"}
    roots = [base / "Views", base / "Components"]
    total = 0
    for root in roots:
        for path in sorted(root.glob("*.swift")):
            if path.name in skip:
                continue
            text = path.read_text(encoding="utf-8")
            new_text, n = migrate_text(text)
            if n:
                path.write_text(new_text, encoding="utf-8")
                print(f"{path.relative_to(base)}: {n} replacements")
                total += n
    print(f"total: {total}")


if __name__ == "__main__":
    main()
