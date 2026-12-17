# Paired iOS and Android updates · December 16, 2026

**December 16, 2026 · [Phone and glasses product matching](../../Academy/records/2026-12-16/phone-matching/README.md)** · Stay in the selected camera mode. A hard-to-read code never opens the other camera. [466 paired events and catalog checks](../../Academy/records/2026-12-16/phone-matching/CHECKS.md) · [Independent review pending](../../Academy/records/2026-12-16/phone-matching/HANDOFF.md). Voice, handoff and physical glasses tests remain open.

**December 16, 2026 · [Barcode lookup from the phone and glasses](../../Academy/records/2026-12-16/turning-labels/barcode-study/README.md)** · Research only. [413 paired events](../../Academy/records/2026-12-16/turning-labels/CHECKS.md) passed, but a physical label still produced a bad name. [Device gap](../../Academy/records/2026-12-16/turning-labels/README.md) · [Review pending](../../Academy/records/2026-12-16/turning-labels/HANDOFF.md).

**December 16, 2026 · [Stable, editable name choices on both phones](../../Academy/records/2026-12-16/label-review/README.md)** · [258 paired events and native reader checks](../../Academy/records/2026-12-16/label-review/CHECKS.md) · [Device review pending](../../Academy/records/2026-12-16/label-review/HANDOFF.md).

**December 16, 2026 · [Profile update](../../Academy/records/2026-12-16/practice-profiles/README.md)** · The current minimum is 152 events, including real writes and reloads under disposable test directories. The previous 93 events remain intact. [Current review](../../Academy/records/2026-12-16/practice-profiles/HANDOFF.md).

[Policy](../../../../AGENTS.md#12-paired-phone-releases--december-16-2026) · [Latest evidence](../../Academy/records/2026-12-16/android-counter/README.md) · [Device review](../../Academy/records/2026-12-16/android-counter/HANDOFF.md)

Deliver both implementations in the same active PR. Test the **same source revision** on each platform. Withhold the pair if either build, native test, package check or required device check fails. Record the working build links and each outstanding hardware or distribution gap. This includes permission handling, activation, behavior, clearing stale information and responses to errors. Apple and Google distribution and the decision to install an update remain separate.

## Before pushing a mobile change

Run from the repository root. Use the last pushed commit as BEFORE, not the start of a long-lived PR. Use Python 3, Swift 6, Kotlin 2.2 and JDK 17 or newer.

```sh
suite=apps/InventoryBots/Evaluation/CameraParity
python3 -B "$suite/test_pair.py"
python3 -B "$suite/pair.py" "$BEFORE" "$(git rev-parse HEAD)"
bash "$suite/check.sh"
```

[The delivery check](pair.py) compares tracked paths across the two commits, including deletions and renames. It covers the InventoryBots app, the Collective Vision iOS app, their listed project files and the Android app. A production change requires both sides and paired tests. A live Counter update must change both implementations and add a new successful question and a new refusal to [cases.tsv](cases.tsv). Use the actual new wording, expected cue and complete reply. Encode a line break in a reply with a literal `\n`. Only synthetic inputs belong here. If an app adds a new source root, extend the path checks and [their tests](test_pair.py). These checks catch omissions. They cannot tell whether two changes implement the same feature. Reviewers should reject placeholder edits.

[Swift Testing](../../Tests/CameraParityTests.swift) and [Android JUnit](../../../collective-vision-android/app/src/test/java/com/collective/vision/counter/CounterPrivacyTest.kt) each verify every complete expected result. The shell test compiles the real session logic, compares the two **actual** transcripts and requires at least 93 events. A and B are two synthetic retail codes, F is front lettering, X is a conflict. Printed measurements cannot authorize a stock count. Each step uses simulated milliseconds, so a pass says nothing about measured camera speed. Account, glasses, general bot and store-release parity require their own evidence.

## Enforcement

The local pre-push check in this development clone runs only for the current inventory branch. For another clone of the same branch, check existing Git hooks first. To opt in, use the following from the repository root. Refresh the copy after reviewing future changes to pair.py. Leave an existing hook intact.

```sh
test -z "$(git config --get core.hooksPath)" &&
hook="$(git rev-parse --git-path hooks/pre-push)" &&
test ! -e "$hook" && test ! -L "$hook" &&
cp -n apps/InventoryBots/Evaluation/CameraParity/pair.py "$hook" &&
chmod u+x "$hook"
```

The hook checks changed paths and test coverage. Run the compilers and native device checks too. To undo the hook, first verify its contents still match the reviewed copy, then move only that copy outside the hooks directory. No global configuration or other branch changes are required. The [GitHub job](../../../../.github/workflows/counter-parity.yml) runs the guard and the compilers in PRs with the specified mobile paths on this branch. [First green run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49942915519). The [example](counter-parity.yml.example) is a reference copy. Repository-wide adoption and required branch checks are separate owner decisions. See [the dated record](../../Academy/records/2026-12-16/android-counter/CHECKS.md) for status.
