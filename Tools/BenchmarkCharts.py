"""Regenerate the two README charts with Python 3 from the repository root."""
import csv
import math
from pathlib import Path
from statistics import median

docs = Path(__file__).resolve().parents[1] / "docs"
with (docs / "data/multilingual.csv").open(encoding="utf-8") as stream:
    rows = list(csv.DictReader(stream))

ink, paper, muted = "#1b1a1e", "#faf7ef", "#c3bec8"
purple, orange, grid = "#d5bdfb", "#ffb45f", "#3a383e"
languages = {"en": "English", "fr": "French", "es": "Spanish", "de": "German", "ru": "Russian"}


def times(group):
    return sorted(float(row["release_to_history_ms"]) for row in group)


def p95(values):
    return values[math.ceil(len(values) * .95) - 1]


def text(x, y, label, size=16, color=paper, weight=500, anchor="start"):
    return (f'<text x="{x}" y="{y}" fill="{color}" font-size="{size}" '
            f'font-weight="{weight}" text-anchor="{anchor}">{label}</text>')


def rect(x, y, w, h, color, radius=0):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{radius}" fill="{color}"/>'


def dot(x, y, radius, color):
    return f'<circle cx="{x}" cy="{y}" r="{radius}" fill="{color}"/>'


def chart(name, title, height, elements):
    content = [
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 880 {height}" '
        f'width="880" height="{height}" font-family="system-ui, sans-serif">',
        f'<title>{title}</title>', rect(0, 0, 880, height, ink, 24),
        *elements, "</svg>", ""
    ]
    (docs / "media" / (name + ".svg")).write_text("\n".join(content), encoding="utf-8")


def language_chart():
    parts = [
        text(34, 47, "From key release to History", 26, paper, 650),
        text(34, 76, "MacBook Air M5   /   16 GB   /   20 runs per language", 15, muted),
        rect(579, 38, 28, 8, purple, 4), text(617, 47, "Median", 15),
        dot(706, 42, 5, orange), text(719, 47, "95th percentile", 15)
    ]
    for t in range(0, 201, 50):
        x = 149 + 2 * t
        parts += [text(x, 119, str(t), 14, muted, anchor="middle"), rect(x, 132, 1, 223, grid)]
    for x, label in [(657, "Median"), (746, "P95"), (845, "Matches")]:
        parts.append(text(x, 119, label, 14, muted, anchor="end"))
    for i, (code, language) in enumerate(languages.items()):
        group = [r for r in rows if r["clip"].startswith(code + "-") and r["clip"][-1].isdigit()]
        values = times(group)
        assert len(values) == 20 and p95(values) <= 200
        hits = sum(int(r["normalized_match"]) for r in group)
        y = 150 + 47 * i
        mid, tail = median(values), p95(values)
        parts += [
            text(34, y+6, language, 17), rect(149, y-1, 400, 2, grid),
            rect(149, y-6, round(mid*2), 12, purple, 6), dot(149+round(tail*2), y, 6, orange),
            text(657, y+6, f"{mid:.0f} ms", 16, purple, 600, "end"),
            text(746, y+6, f"{tail:.0f} ms", 16, orange, 600, "end"),
            text(845, y+6, f"{hits} / 20", 16, anchor="end")
        ]
    parts += [rect(34, 374, 812, 1, grid),
              text(34, 406, "Four short clips per language, each played five times. Matches ignore case and punctuation.", 15, muted)]
    chart("benchmarks", "Time to save a transcript, in milliseconds", 432, parts)


def comparison_chart():
    values = times(rows)
    assert len(values) == 110
    parts = [
        rect(439, 32, 1, 276, grid),
        text(32, 50, "Pigeon", 25, purple, 650),
        text(32, 79, "Simulated release → saved transcript", 16, muted),
        text(32, 143, f"{median(values):.0f} ms", 45, paper, 650),
        text(220, 141, "observed median", 16, muted),
        text(32, 177, f"110 local runs   /   P95 of {p95(values):.0f} ms", 16),
        text(470, 50, "Wispr Flow", 25, orange, 650),
        text(470, 79, "End of speech → visible text", 16, muted),
        text(470, 143, "&lt;700 ms", 45, paper, 650),
        text(712, 141, "latency budget", 16, muted),
        text(470, 177, "54% fewer slow dictations on desktop", 16),
    ]
    # Histogram at left, one bin per 25 ms. Wispr's change is relative
    # to its own pre-Canto baseline (https://wisprflow.ai/canto-1-results).
    bins = [sum(t <= v < t + 25 for v in values) for t in range(0, 250, 25)]
    bins.append(sum(v >= 250 for v in values))
    for i, count in enumerate(bins):
        h = round(66 * count / max(bins))
        x = 32 + i * 33
        parts.append(rect(x, 281-h, 29, h or 1, purple if count else grid, 3))
        if count:
            parts.append(text(x+14, 274-h, count, 14, purple, 600, "middle"))
    for x, label in [(32, "0"), (164, "100"), (296, "200"), (398, "250+ ms")]:
        anchor = "start" if x == 32 else "end" if x == 398 else "middle"
        parts.append(text(x, 304, label, 14, muted, anchor=anchor))
    for y, label, index in [(222, "Before", 100), (260, "Canto 1", 46)]:
        parts += [text(470, y+5, label, 15), rect(545, y-7, round(2.5*index), 14, orange, 7),
                  text(556+round(2.5*index), y+5, index, 15, orange, 600)]
    parts += [text(470, 304, "Over 1 second   /   baseline indexed to 100", 15, muted),
              rect(32, 328, 816, 1, grid),
              text(440, 362, "Different endpoints. A direct speed comparison would require timing both apps through paste.", 15, muted, anchor="middle")]
    chart("wispr-flow", "Pigeon measurements and Wispr Flow’s published goals and results", 389, parts)


language_chart()
comparison_chart()
