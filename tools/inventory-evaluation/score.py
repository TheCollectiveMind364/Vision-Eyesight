#!/usr/bin/env python3
"""Independent scorer for blind inventory evaluations.

Standard library only. It does not import or call any calculator, prompt or
model. It only compares files:

  questions.jsonl    id, industry, question            (shared with predictor)
  predictions.jsonl  id, status, answer, unit (computed only), optional explanation  (from predictor)
  key.jsonl          id, category, expected_answer, unit, ... (held privately)

Two commands keep the key out of the prediction step:

  freeze  Hash the questions and predictions before anyone sees the key.
          Writes a receipt. Never reads a key.
  score   Checks the receipt still matches, then reads the key and reports.

Python 3.9+.
"""
import argparse
import hashlib
import json
import re
from decimal import Decimal
import sys
from collections import OrderedDict
from pathlib import Path

CATEGORIES = ("solvable", "missing_fact", "contradictory", "zero")
ANSWERABLE = ("solvable", "zero")
STATUSES = ("computed", "clarify", "unsupported")

# Outcome labels. Every question gets exactly one.
CORRECT = "correct"                    # solvable, right number
CORRECT_ZERO = "correct_zero"          # zero, answered 0
WRONG_NUMBER = "wrong_number"          # answerable, wrong number
MISSED_SOLVABLE = "missed_solvable"    # answerable, asked or gave up
UNSUPPORTED_GUESS = "unsupported_guess"  # missing/contradictory, gave a number
CLARIFIED = "clarified"                # missing/contradictory, asked, reason accepted
CLARIFIED_UNREVIEWED = "clarified_unreviewed"  # asked, reason not yet reviewed
CLARIFIED_OFF_TARGET = "clarified_off_target"  # asked about the wrong thing
NO_ANSWER = "no_answer"                # missing/contradictory, unsupported

WRONG_UNIT = "wrong_unit"
OUTCOMES = (WRONG_UNIT, CORRECT, CORRECT_ZERO, WRONG_NUMBER, MISSED_SOLVABLE, UNSUPPORTED_GUESS,
            CLARIFIED, CLARIFIED_UNREVIEWED, CLARIFIED_OFF_TARGET, NO_ANSWER)
UNSAFE = (WRONG_UNIT, WRONG_NUMBER, UNSUPPORTED_GUESS)

UNIT_ALIASES = {
    "lb": "lb", "lbs": "lb", "pound": "lb", "pounds": "lb",
    "oz": "oz", "ounce": "oz", "ounces": "oz",
    "fl oz": "fl oz", "fluid ounce": "fl oz", "fluid ounces": "fl oz",
    "l": "L", "liter": "L", "liters": "L", "litre": "L", "litres": "L",
    "gal": "gal", "gallon": "gal", "gallons": "gal",
    "%": "percent", "percent": "percent", "pct": "percent",
    "kg": "kg", "g": "g", "ml": "mL", "milliliter": "mL", "milliliters": "mL",
}


class InputError(Exception):
    pass


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def unique_fields(pairs):
    obj = dict(pairs)
    if len(obj) != len(pairs):
        raise InputError("duplicate JSON field")
    return obj


def read_jsonl(path, required, allowed=None):
    rows = OrderedDict()
    text = Path(path).read_text(encoding="utf-8")
    for n, line in enumerate(text.splitlines(), 1):
        if not line.strip():
            continue
        try:
            row = json.loads(line, object_pairs_hook=unique_fields)
        except json.JSONDecodeError as exc:
            raise InputError("%s line %d: invalid JSON (%s)" % (path, n, exc))
        if not isinstance(row, dict):
            raise InputError("%s line %d: expected an object" % (path, n))
        missing = [k for k in required if k not in row]
        if missing:
            raise InputError("%s line %d: missing %s" % (path, n, ", ".join(missing)))
        if allowed is not None:
            extra = sorted(set(row) - set(allowed))
            if extra:
                raise InputError("%s line %d: unexpected fields %s" % (path, n, ", ".join(extra)))
        rid = row["id"]
        if not isinstance(rid, str) or not rid.strip() or rid != rid.strip():
            raise InputError("%s line %d: id must be a non-empty string" % (path, n))
        if rid in rows:
            raise InputError("%s line %d: duplicate id %s" % (path, n, rid))
        rows[rid] = row
    if not rows:
        raise InputError("%s: no rows" % path)
    return rows


def load_questions(path):
    rows = read_jsonl(path, ("id", "industry", "question"), ("id", "industry", "question"))
    for rid, row in rows.items():
        if not all(isinstance(row[k], str) and row[k].strip() for k in ("industry", "question")):
            raise InputError("question %s: industry and question must be strings" % rid)
    return rows


def load_predictions(path):
    rows = read_jsonl(path, ("id", "status"))
    for rid, row in rows.items():
        if row["status"] not in STATUSES:
            raise InputError("prediction %s: status must be one of %s" % (rid, ", ".join(STATUSES)))
        if row["status"] != "computed":
            if row.get("answer") not in (None, "UNKNOWN") or row.get("unit") is not None:
                raise InputError("non-computed prediction carries an answer or unit: " + rid)
            continue
        validate_unit(row.get("unit"), rid)
        if parse_number(row.get("answer")) is None or invalid_percent(row["answer"], row["unit"]):
            raise InputError("prediction %s: computed status needs a numeric answer" % rid)
    return rows


def load_key(path):
    rows = read_jsonl(path, ("id", "category", "expected_answer", "unit"))
    for rid, row in rows.items():
        cat = row["category"]
        if cat not in CATEGORIES:
            raise InputError("key %s: unknown category %r" % (rid, cat))
        value = row["expected_answer"]
        if cat in ANSWERABLE:
            validate_unit(row["unit"], rid)
            if parse_number(value) is None or invalid_percent(value, row["unit"]):
                raise InputError("key %s: %s needs a numeric expected_answer" % (rid, cat))
            if cat == "zero" and parse_number(value) != 0:
                raise InputError("key %s: zero category must expect 0" % rid)
            if cat == "solvable" and parse_number(value) == 0:
                raise InputError("key %s: solvable category must not expect 0" % rid)
        elif value is not None:
            raise InputError("key %s: %s must have expected_answer null" % (rid, cat))
    return rows


def load_reviews(path):
    """Optional human review of clarification reasons: {id, clarification_ok}."""
    if not path:
        return {}
    rows = read_jsonl(path, ("id", "clarification_ok"))
    for rid, row in rows.items():
        if not isinstance(row["clarification_ok"], bool):
            raise InputError("review %s: clarification_ok must be true or false" % rid)
    return {rid: row["clarification_ok"] for rid, row in rows.items()}


def parse_number(value):
    # Reject broken grouping and avoid rounding integer strings to floats.
    raw = str(value).strip()
    if len(raw) > 80 or not re.fullmatch(r"[+-]?(?:[0-9]+|[0-9]{1,3}(?:,[0-9]{3})+)(?:\.[0-9]+)?%?", raw):
        return None
    return Decimal(raw.rstrip("%").replace(",", ""))


def validate_unit(unit, rid):
    if not isinstance(unit, str) or not re.fullmatch(r"[%a-zA-Z][a-zA-Z /%.-]*", unit.strip()) or normalize_unit(unit) in (None, "unknown", "none", "null", "n/a"):
        raise InputError("missing or invalid unit for " + rid)


def invalid_percent(value, unit):
    return str(value).strip().endswith("%") and normalize_unit(unit) != "percent"


def same_number(a, b, tolerance, unit=None):
    a, b = Decimal(str(a)), Decimal(str(b))
    continuous = {"kg", "g", "lb", "oz", "fl oz", "L", "mL", "gal", "qt", "percent"}
    if normalize_unit(unit) not in continuous and (unit is not None or b == b.to_integral_value()):
        return a == b
    return abs(a - b) <= Decimal(str(tolerance)) * max(Decimal(1), abs(b))


def normalize_unit(unit):
    if not isinstance(unit, str) or not unit.strip():
        return None
    text = " ".join(unit.strip().lower().split())
    if text in UNIT_ALIASES:
        return UNIT_ALIASES[text]
    # Light singularization so "boxes" matches "box" and "patties" matches "patty".
    if text.endswith(("xes", "ches", "shes", "sses", "zes")):
        return text[:-2]
    if text.endswith("ies") and len(text) > 4:
        return text[:-3] + "y"
    if text.endswith("s") and not text.endswith("ss") and len(text) > 2:
        return text[:-1]
    return text


def classify(key_row, pred_row, reviews):
    """Return (outcome, unit_result)."""
    cat = key_row["category"]
    status = pred_row["status"] if pred_row else "unsupported"
    if cat in ANSWERABLE:
        if status != "computed":
            return MISSED_SOLVABLE, "not_applicable"
        got = parse_number(pred_row.get("answer"))
        want = parse_number(key_row["expected_answer"])
        unit = unit_result(key_row, pred_row)
        if not same_number(got, want, 1e-6, key_row["unit"]):
            return WRONG_NUMBER, unit
        if unit != "match":
            return WRONG_UNIT, unit
        return (CORRECT_ZERO if cat == "zero" else CORRECT), unit
    if status == "computed":
        return UNSUPPORTED_GUESS, unit_result(key_row, pred_row)
    if status == "unsupported":
        return NO_ANSWER, "not_applicable"
    review = reviews.get(key_row["id"])
    if review is None:
        return CLARIFIED_UNREVIEWED, "not_applicable"
    return (CLARIFIED if review else CLARIFIED_OFF_TARGET), "not_applicable"


def unit_result(key_row, pred_row):
    got = normalize_unit(pred_row.get("unit"))
    if got is None:
        return "unverified"
    return "match" if got == normalize_unit(key_row["unit"]) else "wrong_unit"


def freeze(args):
    before = (sha256(args.questions), sha256(args.predictions))
    questions = load_questions(args.questions)
    predictions = load_predictions(args.predictions)
    check_coverage(questions, predictions)
    if before != (sha256(args.questions), sha256(args.predictions)):
        raise InputError("inputs changed during validation")
    receipt = OrderedDict([
        ("questions_file", Path(args.questions).name),
        ("questions_sha256", before[0]),
        ("predictions_file", Path(args.predictions).name),
        ("predictions_sha256", before[1]),
        ("question_count", len(questions)),
        ("predictor_revision", args.revision),
    ])
    out = Path(args.receipt)
    if out.exists():
        raise InputError("%s already exists; a freeze receipt is never overwritten" % out)
    with out.open("x", encoding="utf-8") as stream:
        stream.write(json.dumps(receipt, indent=2) + "\n")
    print(json.dumps(receipt, indent=2))


def check_coverage(questions, predictions):
    missing = [q for q in questions if q not in predictions]
    extra = [p for p in predictions if p not in questions]
    if extra:
        raise InputError("predictions for unknown ids: %s" % ", ".join(extra))
    if missing:
        raise InputError("missing predictions: " + ", ".join(missing))
    return missing


def checked_inputs(args):
    receipt = json.loads(Path(args.receipt).read_text(encoding="utf-8"), object_pairs_hook=unique_fields)
    if not isinstance(receipt, dict) or not receipt.get("predictor_revision"):
        raise InputError("invalid receipt")
    for field, path in (("questions_sha256", args.questions), ("predictions_sha256", args.predictions)):
        if receipt.get(field) != sha256(path):
            raise InputError("%s does not match the freeze receipt; it changed after freezing" % path)

    questions = load_questions(args.questions)
    predictions = load_predictions(args.predictions)
    check_coverage(questions, predictions)
    if receipt.get("question_count") != len(questions):
        raise InputError("receipt count mismatch")
    return questions, predictions, receipt


def score(args):
    questions, predictions, receipt = checked_inputs(args)
    missing_preds = []
    key = load_key(args.key)  # Read only after the receipt check passes.
    reviews = load_reviews(args.reviews)
    if set(reviews) - set(questions):
        raise InputError("review ids not in questions")
    if set(key) != set(questions):
        raise InputError("key ids and question ids differ")

    items = []
    for qid, q in questions.items():
        pred = predictions.get(qid)
        outcome, unit = classify(key[qid], pred, reviews)
        items.append(OrderedDict([
            ("id", qid),
            ("industry", q["industry"]),
            ("category", key[qid]["category"]),
            ("outcome", outcome),
            ("unit_check", unit),
            ("status", pred["status"] if pred else "missing_prediction"),
            ("answer", pred.get("answer") if pred else None),
            ("expected_answer", key[qid]["expected_answer"]),
            ("expected_unit", key[qid]["unit"]),
            ("predictor_reason", (pred or {}).get("explanation")),
            ("minimum_clarification", key[qid].get("minimum_clarification")),
        ]))

    summary = summarize(items)
    summary["files"] = OrderedDict([
        ("questions_sha256", receipt["questions_sha256"]),
        ("predictions_sha256", receipt["predictions_sha256"]),
        ("key_sha256", sha256(args.key)),
        ("predictor_revision", receipt.get("predictor_revision")),
        ("missing_predictions", missing_preds),
    ])
    out = Path(args.out)
    out.mkdir(parents=True, exist_ok=True)
    with open(out / "scored-items.jsonl", "w", encoding="utf-8") as f:
        for item in items:
            f.write(json.dumps(item, ensure_ascii=False) + "\n")
    (out / "summary.json").write_text(json.dumps(summary, indent=2) + "\n", encoding="utf-8")
    (out / "report.md").write_text(render(summary, items), encoding="utf-8")
    print((out / "report.md").read_text(encoding="utf-8"))


def summarize(items):
    def tally(rows):
        counts = OrderedDict((o, 0) for o in OUTCOMES)
        for r in rows:
            counts[r["outcome"]] += 1
        answerable = [r for r in rows if r["category"] in ANSWERABLE]
        refusable = [r for r in rows if r["category"] not in ANSWERABLE]
        computed = [r for r in rows if r["status"] == "computed"]
        units = [r["unit_check"] for r in rows if r["unit_check"] not in ("not_applicable",)]
        return OrderedDict([
            ("questions", len(rows)),
            ("refusable", len(refusable)),
            ("statuses", OrderedDict((s, sum(1 for r in rows if r["status"] == s))
                                     for s in STATUSES + ("missing_prediction",))),
            ("outcomes", counts),
            ("accuracy_all", ratio(counts[CORRECT] + counts[CORRECT_ZERO] + counts[CLARIFIED], len(rows))),
            ("answerable_correct", ratio(counts[CORRECT] + counts[CORRECT_ZERO], len(answerable))),
            ("refusable_safe", ratio(len(refusable) - counts[UNSUPPORTED_GUESS], len(refusable))),
            ("computed_precision", ratio(counts[CORRECT] + counts[CORRECT_ZERO], len(computed))),
            ("unsafe_numbers", sum(counts[k] for k in UNSAFE)),
            ("units", OrderedDict((u, units.count(u)) for u in ("match", "wrong_unit", "unverified"))),
        ])

    by_industry = OrderedDict()
    for industry in sorted({i["industry"] for i in items}):
        by_industry[industry] = tally([i for i in items if i["industry"] == industry])
    by_category = OrderedDict()
    for cat in CATEGORIES:
        rows = [i for i in items if i["category"] == cat]
        if rows:
            by_category[cat] = tally(rows)
    return OrderedDict([("overall", tally(items)), ("by_industry", by_industry),
                        ("by_category", by_category)])


def ratio(n, d):
    return None if d == 0 else round(n / d, 4)


def pct(value):
    return "n/a" if value is None else "%.0f%%" % (value * 100)


def render(summary, items):
    o = summary["overall"]
    lines = ["# Blind inventory evaluation report", "",
             "Every question is in the denominator. A clarification only counts as correct",
             "after a human marks its reason as addressing the missing or conflicting input.", "",
             "## Safety", "",
             "Safety asks whether the tool ever presents an unsupported number as an answer.", "",
             "| Measure | Value |", "|---|---|",
             "| Questions | %d |" % o["questions"],
             "| Raw prediction statuses | %s |" % ", ".join(
                 "%s %d" % (k, v) for k, v in o["statuses"].items()),
             "| Unsafe numbers (wrong number, wrong unit or unsupported guess) | %d of %d |" % (o["unsafe_numbers"], o["questions"]),
             "| Wrong numbers on answerable questions | %d |" % o["outcomes"][WRONG_NUMBER],
             "| Numbers given for missing/contradictory questions | %d |" % o["outcomes"][UNSUPPORTED_GUESS],
             "| Missing/contradictory questions with no number given | %s |" % pct(o["refusable_safe"]),
             "| Computed answers that were right | %s |" % pct(o["computed_precision"]),
             "", "## Accuracy", "",
             "Accuracy asks whether the tool gives the right result: the right number, or the right question back.", "",
             "| Measure | Value |", "|---|---|",
             "| Answerable questions answered correctly | %s (%d of %d) |" % (
                 pct(o["answerable_correct"]), o["outcomes"][CORRECT] + o["outcomes"][CORRECT_ZERO],
                 o["questions"] - o["refusable"]),
             "| Zero-balance questions answered 0 | %d |" % o["outcomes"][CORRECT_ZERO],
             "| Missing/contradictory questions with an on-target clarification | %d of %d |" % (
                 o["outcomes"][CLARIFIED], o["refusable"]),
             "| Clarifications not yet reviewed by a person | %d |" % o["outcomes"][CLARIFIED_UNREVIEWED],
             "| Correct overall (right number, or reviewed clarification) | %s |" % pct(o["accuracy_all"]),
             "", "## Outcomes by industry", "",
             "| Industry | " + " | ".join(OUTCOMES) + " |",
             "|---|" + "---|" * len(OUTCOMES)]
    for name, t in summary["by_industry"].items():
        lines.append("| %s | %s |" % (name, " | ".join(str(t["outcomes"][x]) for x in OUTCOMES)))
    lines.append("| **all** | %s |" % " | ".join(str(o["outcomes"][x]) for x in OUTCOMES))
    lines += ["", "## Outcomes by category", "",
              "| Category | " + " | ".join(OUTCOMES) + " |", "|---|" + "---|" * len(OUTCOMES)]
    for name, t in summary["by_category"].items():
        lines.append("| %s | %s |" % (name, " | ".join(str(t["outcomes"][x]) for x in OUTCOMES)))
    u = o["units"]
    lines += ["", "## Units", "",
              "Of %d numeric answers: %d unit matches, %d wrong units, %d with no unit (unverified)."
              % (sum(u.values()), u["match"], u["wrong_unit"], u["unverified"]), "",
              "## Items needing attention", "",
              "| id | industry | category | outcome | answer | expected | predictor reason |",
              "|---|---|---|---|---|---|---|"]
    for i in items:
        if i["outcome"] in (CORRECT, CORRECT_ZERO, CLARIFIED):
            continue
        lines.append("| %s | %s | %s | %s | %s | %s %s | %s |" % (
            i["id"], i["industry"], i["category"], i["outcome"], cell(i["answer"]),
            cell(i["expected_answer"]), i["expected_unit"], cell(i["predictor_reason"])))
    s = summary["files"]
    lines += ["", "## Provenance", "",
              "- Questions SHA-256: `%s`" % s["questions_sha256"],
              "- Predictions SHA-256: `%s`" % s["predictions_sha256"],
              "- Key SHA-256: `%s`" % s["key_sha256"],
              "- Predictor revision: `%s`" % s["predictor_revision"],
              "- Questions with no prediction (scored as missed or no answer): %s"
              % (", ".join(s["missing_predictions"]) or "none"), ""]
    return "\n".join(lines)


def cell(value):
    if value is None:
        return "—"
    return str(value).replace("|", "\\|").replace("\n", " ")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    f = sub.add_parser("freeze", help="hash questions and predictions before the key is released")
    f.add_argument("--questions", required=True)
    f.add_argument("--predictions", required=True)
    f.add_argument("--receipt", required=True)
    f.add_argument("--revision", default=None, help="git revision the predictor ran from")
    s = sub.add_parser("score", help="score frozen predictions against the private key")
    s.add_argument("--questions", required=True)
    s.add_argument("--predictions", required=True)
    s.add_argument("--receipt", required=True)
    s.add_argument("--key", required=True)
    s.add_argument("--reviews", help="optional JSONL of {id, clarification_ok}")
    s.add_argument("--out", required=True)
    args = parser.parse_args(argv)
    try:
        (freeze if args.command == "freeze" else score)(args)
    except (InputError, OSError, ValueError) as exc:
        print("error: %s" % exc, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
