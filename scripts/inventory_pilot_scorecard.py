#!/usr/bin/env python3
"""Score a paired, offline shelf rehearsal. Never reads from the app or POS."""

import argparse
import json
import re
import sys
from pathlib import Path


CODE = re.compile(r"[A-Z][A-Z0-9_-]{0,31}\Z")
TRIAL_KEYS = {"trial_id", "run_type", "stock_stable", "manual_seconds",
              "assisted_seconds", "manual_setup_seconds", "assisted_setup_seconds",
              "shop_isolation_verified", "locked_identity_verified", "items"}
ITEM_KEYS = {"item_id", "truth", "manual_final", "assisted_suggested", "assisted_final"}


def require_keys(value, keys, where):
    if not isinstance(value, dict) or value.keys() != keys:
        raise ValueError(f"{where}: expected exactly {', '.join(sorted(keys))}")


def integer(value, where, minimum=0):
    if type(value) is not int or value < minimum:
        raise ValueError(f"{where}: expected an integer >= {minimum}")
    return value


def code(value, where):
    if not isinstance(value, str) or not CODE.fullmatch(value):
        raise ValueError(f"{where}: use an anonymous code like TEST-A")


def flag(value, where, optional=False):
    if type(value) is not bool and not (optional and value is None):
        raise ValueError(f"{where}: expected true/false" + (" or null" if optional else ""))


def aggregate(rows, field):
    scored = [r for r in rows if r[field] is not None]
    mismatches = [r for r in scored if r[field] != r["truth"]]
    return {
        "exact_items": len(scored) - len(mismatches),
        "scored_items": len(scored),
        "absolute_unit_error": sum(abs(r[field] - r["truth"]) for r in scored) if scored else None,
        "mismatch_item_ids": [r["item_id"] for r in mismatches],
    }


def score(trial):
    require_keys(trial, TRIAL_KEYS, "trial")
    code(trial["trial_id"], "trial_id")
    if trial["run_type"] not in ("first", "repeat"):
        raise ValueError("run_type: expected first or repeat")
    flag(trial["stock_stable"], "stock_stable")
    if not trial["stock_stable"]:
        raise ValueError("the two methods and ground truth must use the same frozen shelf stock")
    for field in ("shop_isolation_verified", "locked_identity_verified"):
        flag(trial[field], field, optional=True)
    manual = integer(trial["manual_seconds"], "manual_seconds", minimum=1)
    assisted = integer(trial["assisted_seconds"], "assisted_seconds", minimum=1)
    for field in ("manual_setup_seconds", "assisted_setup_seconds"):
        integer(trial[field], field)

    rows = trial["items"]
    if not isinstance(rows, list) or not rows:
        raise ValueError("items: expected at least one ground-truth item")
    seen = set()
    for index, row in enumerate(rows, start=1):
        where = f"item {index}"
        require_keys(row, ITEM_KEYS, where)
        code(row["item_id"], f"{where} item_id")
        if row["item_id"] in seen:
            raise ValueError(f"{where}: duplicate item_id")
        seen.add(row["item_id"])
        for field in ("truth", "manual_final", "assisted_suggested", "assisted_final"):
            if field != "assisted_suggested" or row[field] is not None:
                integer(row[field], f"{where} {field}")

    baseline = aggregate(rows, "manual_final")
    predicted = aggregate(rows, "assisted_suggested")
    final = aggregate(rows, "assisted_final")
    speed_met = assisted * 4 <= manual * 3
    accuracy_met = (final["absolute_unit_error"] <= baseline["absolute_unit_error"]
                    and final["exact_items"] >= baseline["exact_items"])
    gates = {field: trial[field] for field in ("shop_isolation_verified", "locked_identity_verified")}
    if False in gates.values():
        result = "stop_safety_check_failed"
    elif not all(gate is True for gate in gates.values()):
        result = "safety_checks_unverified"
    elif trial["run_type"] != "repeat":
        result = "first_run_only"
    else:
        result = "repeat_targets_met" if speed_met and accuracy_met else "repeat_targets_not_met"
    return {
        "trial_id": trial["trial_id"],
        "run_type": trial["run_type"],
        "item_count": len(rows),
        "manual_final": baseline,
        "assisted_suggested": predicted,
        "assisted_final": final,
        "manual_seconds": manual,
        "assisted_seconds": assisted,
        "manual_setup_seconds": trial["manual_setup_seconds"],
        "assisted_setup_seconds": trial["assisted_setup_seconds"],
        "time_savings_percent": round((manual - assisted) * 100 / manual, 2),
        "speed_target_met": speed_met,
        "accuracy_target_met": accuracy_met,
        "safety_checks": gates,
        "rehearsal_result": result,
        "field_signoff": False,
    }


def unique_object(pairs):
    result = {}
    for key, value in pairs:
        if key in result:
            raise ValueError("duplicate JSON key")
        result[key] = value
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trial", type=Path, help="local JSON trial; use anonymous item codes only")
    options = parser.parse_args()
    try:
        with options.trial.open(encoding="utf-8") as handle:
            result = score(json.load(handle, object_pairs_hook=unique_object))
    except (OSError, ValueError, OverflowError, RecursionError) as exc:
        print(f"Invalid trial: {exc}", file=sys.stderr)
        return 2
    print(json.dumps(result, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
