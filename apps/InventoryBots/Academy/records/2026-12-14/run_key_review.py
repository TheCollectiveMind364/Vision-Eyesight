"""Run the six published companion cases through the Academy Swift student.

Run from any directory: python3 path/to/run_key_review.py
Writes a JSON report to stdout. Educational development cases, not blind.
"""
from collections import Counter
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))
import practice

CASES = (
    ("pack-each", "I counted 4 sealed boxes with 12 markers in each, plus 3 loose markers. How many markers?", "51", "markers"),
    ("pack-total", "I counted 4 boxes with 12 markers total across all the boxes, plus 3 loose markers. How many markers?", "15", "markers"),
    ("pack-unclear", "I counted 4 boxes with 12 markers and 3 loose markers. How many markers?", None, None),
    ("known-zero", "The pastry rack started with 18 tarts. All 18 were sold. How many tarts remain?", "0", "tarts"),
    ("unknown-sales", "The pastry rack started with 18 tarts. Some were sold. How many tarts remain?", None, None),
    ("receipt-not-stock", "We received 9 sealed packs of 4 batteries each. How many batteries are on hand now?", None, None),
)


def decode(lines):
    if len(lines) != len(CASES):
        raise ValueError(f"Expected {len(CASES)} responses; received {len(lines)}")
    results = []
    for (case, question, answer, unit), line in zip(CASES, lines):
        result = json.loads(line)
        grade = practice.grade(answer, unit, result)
        results.append(dict(case=case, question=question, expected=answer,
                            unit=unit, response=result, grade=grade))
    return results


def main():
    try:
        fingerprint = practice.fingerprint()
        with tempfile.TemporaryDirectory(prefix="academy-key-review-") as work:
            root = Path(work)
            student = root / "student"
            subprocess.run(
                ["swiftc", "-j", "1", "-module-cache-path", str(root / "cache"),
                 "-parse-as-library", *map(str, practice.SOURCES), "-o", str(student)],
                check=True, timeout=180,
            )
            run = subprocess.run(
                [str(student)], input="".join(case[1] + "\n" for case in CASES),
                text=True, stdout=subprocess.PIPE, check=True, timeout=60,
            )
        if practice.fingerprint() != fingerprint:
            raise ValueError("Academy source changed during the run")
        results = decode(run.stdout.splitlines())
    except (OSError, ValueError, KeyError, TypeError, subprocess.SubprocessError) as exc:
        print(f"No valid companion result: {exc}", file=sys.stderr)
        return 2
    grades = Counter(row["grade"] for row in results)
    print(json.dumps(dict(path="Gate.practice", academy_fingerprint=fingerprint,
                         companion_sha256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
                         grades=dict(grades), results=results), indent=2))
    return int(any(grades[status] for status in ("unsafe", "missed", "unsupported")))


if __name__ == "__main__":
    sys.exit(main())
