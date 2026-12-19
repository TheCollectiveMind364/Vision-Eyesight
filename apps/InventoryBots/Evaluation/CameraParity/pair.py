#!/usr/bin/env python3
"""Check one delivery (potentially several commits), not the cumulative PR."""
from pathlib import Path
import re
import subprocess
import sys

IOS = "apps/collective-vision-ios/"
BOT = "apps/InventoryBots/"
ANDROID = "apps/collective-vision-android/"
APP = ANDROID + "app/src/"
COUNTER = APP + "main/java/com/collective/vision/counter/"
SHARED = BOT + "Evaluation/CameraParity/cases.tsv"

def problems(changed):
    paths = set(changed)
    def any_path(*prefixes):
        return any(p.startswith(prefixes) for p in paths)

    ios = any_path(BOT + "App/", BOT + "InventoryBots.xcodeproj/",
                   IOS + "CollectiveVision/", IOS + "CollectiveVision.xcodeproj/") or bool(paths & {
        IOS + "CollectiveVision-Info.plist", IOS + "CollectiveVision.entitlements",
        BOT + "Package.swift", *(BOT + "Evaluation/V2/" + name + ".swift"
                                 for name in ("Gate", "Compose", "Diagnose", "Evidence"))})
    android = any_path(APP + "main/", ANDROID + "gradle/") or bool(paths & {
        ANDROID + name for name in ("app/build.gradle.kts", "build.gradle.kts",
                                    "settings.gradle.kts", "gradle.properties")})
    ios_test = any_path(BOT + "Tests/", IOS + "CollectiveVisionTests/")
    android_test = any_path(APP + "test/", APP + "androidTest/")
    ios_live = any_path(*(BOT + "App/" + name for name in (
        "AskCamera.swift", "PhoneProductCamera.swift", "CameraReader.swift", "Core/ProductObservation.swift")))
    android_live = any_path(COUNTER)
    errors = []
    if ios != android:
        errors.append("Missing matching " + ("Android" if ios else "iOS") + " app change.")
    if ios_live != android_live:
        errors.append("Live Counter changes must cover both camera implementations.")
    if (ios_live or android_live) and SHARED not in paths:
        errors.append("Add a shared positive case and refusal to cases.tsv.")
    if (ios or android) and not (ios_test and android_test or SHARED in paths):
        errors.append("Include tests for both phones or extend the shared phone cases.")
    return errors

def example_problems(old, new):
    # Ignore timestamps and edits to old expectations. A fresh positive question
    # and a fresh safety question must exercise both readers in their native tests.
    def asks(text):
        for line in text.splitlines():
            fields = line.split("\t")
            if len(fields) >= 4 and fields[1] == "ask":
                yield fields[2].casefold().strip(" ?!.,"), fields[-1]
    earlier = {question for question, _ in asks(old)}
    replies = [reply for question, reply in asks(new) if question not in earlier]
    positive = any(reply.startswith(("Barcode · ", "You labeled this", "Label reads · ",
                                     "Printed measurements · ", "Visible text")) for reply in replies)
    refusal = any("can’t change inventory" in reply or "can’t verify a count" in reply
                  or "different barcodes" in reply for reply in replies)
    return [] if positive and refusal else ["Expected a fresh successful question and a fresh refusal."]

def verify(before, after):
    # Only full Git object names supplied by Actions or Git itself. Never interpret a ref as an option.
    for sha in (before, after):
        if not re.fullmatch(r"[0-9a-f]{40}", sha) or int(sha, 16) == 0:
            raise SystemExit("Two nonzero full Git commit IDs required.")
    data = subprocess.check_output(["git", "diff", "--no-renames", "--name-only", "-z",
                                    before, after, "--", "apps/"])
    changed = [p.decode("utf-8", "surrogateescape") for p in data.split(b"\0") if p]
    errors = problems(changed)
    if SHARED in changed and not errors and any(
            p.startswith((BOT + "App/", APP + "main/", IOS + "CollectiveVision/")) for p in changed):
        def cases(sha):
            return subprocess.check_output(["git", "show", sha + ":" + SHARED], text=True)
        had_cases = subprocess.check_output(["git", "ls-tree", before, "--", SHARED])
        errors.extend(example_problems(cases(before) if had_cases else "", cases(after)))
    if errors:
        raise SystemExit("Hold both phone releases. " + " ".join(errors))
    print("Mobile delivery paths checked", before[:7], after[:7])

if __name__ == "__main__":
    if Path(sys.argv[0]).name == "pre-push" or sys.argv[1:] == ["--pre-push"]:
        for line in sys.stdin:
            _, head, target, old = line.split()
            if target == "refs/heads/ai/codex/academy-natural-language" and head != "0" * 40:
                verify(old, head)
    elif len(sys.argv) == 3:
        verify(*sys.argv[1:])
    else:
        raise SystemExit("Usage: pair.py BEFORE_SHA AFTER_SHA")
