"""Rebuild the two GitHub charts from the recorded benchmark counts."""
import csv
from pathlib import Path
from statistics import median

docs = Path(__file__).resolve().parents[1] / "docs"
blue = "#204cff"
# Dot-matrix numerals keep the large results identical on every platform.
digits = {
    "0": "01110 11011 11011 11011 11011 11011 01110",
    "1": "00110 01110 10110 00110 00110 00110 11111",
    "2": "01110 11011 00011 00110 01100 11000 11111",
    "3": "11110 00011 00011 01110 00011 00011 11110",
    "4": "00010 00110 01010 11010 11111 00010 00010",
    "5": "11111 11000 11000 11110 00011 11011 01110",
    "6": "01110 11000 11000 11110 11011 11011 01110",
    "7": "11111 00011 00011 00110 01100 01100 01100",
    "8": "01110 11011 11011 01110 11011 11011 01110",
    "9": "01110 11011 11011 01111 00011 00011 01110",
    ".": "00 00 00 00 00 00 11",
}


def number(x, y, value, size, color):
    parts = []
    for c in value:
        rows = digits[c].split()
        for j, row in enumerate(rows):
            for i, bit in enumerate(row):
                if bit == "1":
                    parts.append(f"M{x+i*size} {y+j*size}h{size}v{size}h-{size}z")
        x += (len(rows[0]) + 1) * size
    return f'<path fill="{color}" d="{"".join(parts)}"/>'


def text(x, y, label, size, color, weight=500, anchor="start"):
    return (f'<text x="{x}" y="{y}" fill="{color}" font-size="{size}" '
            f'font-weight="{weight}" text-anchor="{anchor}">{label}</text>')


def chart(name, title, parts, bg, fg):
    content = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="880" height="288" '
        'viewBox="0 0 880 288" font-family="Helvetica Neue,Arial,sans-serif">',
        f'<title>{title}</title>',
        '<defs><pattern id="dots" width="4" height="4" patternUnits="userSpaceOnUse">'
        f'<path fill="{fg}" d="M0 0h2v2H0zM2 2h2v2H2z"/></pattern></defs>',
        f'<path fill="{bg}" stroke="{fg}" stroke-width="2" d="M21 1H859V11H869V21H879V267'
        'H869V277H859V287H21V277H11V267H1V21H11V11H21Z"/>',
        *parts, "</svg>", ""
    ]
    (docs / "media" / (name + ".svg")).write_text("\n".join(content), encoding="utf-8")


def timings():
    with (docs / "data/multilingual.csv").open() as fp:
        rows = list(csv.DictReader(fp))
    values = {row["run"]: float(row["release_to_history_ms"]) for row in rows}
    assert len(values) == 110
    parts = [
        text(40, 56, "Time to save a note", 21, "white", 600),
        number(34, 88, str(round(median(values.values()))), 11, "white"),
        text(233, 165, "ms", 34, "white", 600),
        text(40, 216, "Median of 110 runs", 18, "white"),
        text(40, 244, "MacBook Air M5 · 16 GB", 17, "#ccc"),
        '<path fill="url(#dots)" d="M314 32h4v224h-4z"/>'
    ]
    languages = [("en", "English"), ("fr", "French"), ("es", "Spanish"), ("de", "German"), ("ru", "Russian")]
    for i, (code, language) in enumerate(languages):
        group = [values[r["run"]] for r in rows if r["clip"].startswith(code + "-") and r["clip"][-1].isdigit()]
        assert len(group) == 20
        y = 52 + i * 46
        ms = round(median(group))
        parts += [
            text(352, y + 7, language, 20, "white"),
            f'<path fill="url(#dots)" d="M453 {y-9}h{ms*2}v18H453z"/>',
            f'<rect x="{453+ms*2-8}" y="{y-9}" width="8" height="18" fill="#4876ff"/>',
            text(848, y + 7, f"{ms} ms", 19, "white", 600, "end")
        ]
    chart("benchmarks", "Median time from release to History", parts, "black", "white")


def accuracy():
    with (docs / "data/fleurs-en.csv").open() as fp:
        rows = list(csv.DictReader(fp))
    assert len(rows) == 647
    words = sum(int(r["words"]) for r in rows)
    errors = sum(int(r[k]) for r in rows for k in ("substitutions", "deletions", "insertions"))
    # Published Canto launch result for FLEURS English, cited in docs/BENCHMARKS.md.
    results = [("Pigeon", "Rumble 2 Flash", errors * 100 / words), ("Wispr Flow", "Canto", 3.6)]
    parts = [
        text(38, 48, "Word errors per 100 words", 24, "black", 700),
        text(841, 47, "English · FLEURS", 18, "black", 500, "end"),
        '<path fill="url(#dots)" d="M38 68H842V72H38zM438 92h4v166h-4z"/>'
    ]
    for i, (product, model, score) in enumerate(results):
        x = 38 + i * 432
        parts += [
            text(x, 117, product, 23, "black", 700),
            text(x+372, 116, model, 17, "#454545", 500, "end"),
            number(x, 138, f"{score:.1f}", 10, "black"),
        ]
        for n in range(round(score * 10)):
            parts.append(f'<rect x="{x+n*7}" y="232" width="5" height="24" fill="{blue if i else "black"}"/>')
    chart("wispr-flow", "English word error rates on FLEURS. Lower is better.", parts, "white", "black")


timings()
accuracy()
