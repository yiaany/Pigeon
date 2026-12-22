"""Score Pigeon's English FLEURS transcripts. See docs/BENCHMARKS.md."""
import csv
from pathlib import Path
from jiwer import process_words
from whisper_normalizer.english import EnglishTextNormalizer

root = Path(__file__).resolve().parents[1]
folder = root / ".build/fleurs"
references = {}
for row in (folder / "test.tsv").read_text(encoding="utf-8").splitlines():
    _, name, _, reference, *_ = row.split("\t")
    references[name] = reference

predictions = (folder / "pred.tsv").read_text(encoding="utf-8").splitlines()
decoded = dict(line.split("\t", 1) for line in predictions)
if len(predictions) != len(references) or decoded.keys() != references.keys() or len(decoded) != 647:
    raise ValueError("Expected one prediction for every clip in the English test split")

normalizer = EnglishTextNormalizer()


def normalize(text):
    # FLEURS speakers read parenthetical words aloud. Keep those words on both sides.
    return normalizer(text.replace("(", " ").replace(")", " "))


counts = []
for name, text in references.items():
    expected = normalize(text)
    result = process_words(expected, normalize(decoded[name]))
    counts.append((name, len(expected.split()), result.substitutions, result.deletions, result.insertions))

with (root / "docs/data/fleurs-en.csv").open("w", encoding="utf-8", newline="") as stream:
    writer = csv.writer(stream, lineterminator="\n")
    writer.writerow(["clip", "words", "substitutions", "deletions", "insertions"])
    writer.writerows(counts)
words, subs, deletions, insertions = [sum(col) for col in list(zip(*counts))[1:]]
print(f"{words} words, {subs} substitutions, {deletions} deletions, {insertions} insertions")
print(f"WER {(subs + deletions + insertions) / words:.4%}")
