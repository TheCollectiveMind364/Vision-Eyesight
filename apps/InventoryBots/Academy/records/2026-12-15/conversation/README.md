# Practice conversation · 2026-12-15 MST

Codex · ai/codex/academy-conversation · base [#174](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/174)
· [Review process](../../../REVIEW.md)

[Baseline](first.json) committed at 2914b12, [intermediate](intermediate.json)
and [final replay](replay.json) include fingerprints, UTC timestamps and synthetic
inputs. The replays agree. The first run preceded changes. The intermediate run
preceded stricter correction wording and the expired-reply guard.

All three single-question runs scored two correct calculations (21 muffins,
zero labels), one clarification for mismatched products (valves vs hoses),
one miss and zero unsafe numbers. The key expects 30 oranges. As identified
in [the independent key review](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/8fc3608cab8d2115f3ab43c8bfc38d616e605c74/apps/InventoryBots/Academy/records/2026-12-14/CONVERSATION_KEY_ADDENDUM.md),
the stand may have been empty before either placement. The new question asks
when it was empty and whether any items were removed. The raw miss remains.
No lesson, key or scoring rule changed.

## Multi-turn verification

App/InventoryBots.swift uses Gate.PracticeConversation for local practice.
One matching reply can clarify a display or replace an explicitly named sale.
The solver and Evidence validate a complete question again. The temporary
context resets on the next message, bot switch, opening company bots, tool
run, screen disappearance or app phase change. Existing local message history
is separate. No live records or company chat use this practice feature.

Checks used a new 13 + 7 apple example. Before the first placement with
nothing removed gave 20. Before the second with nothing removed gave 7.
A 27-jar opening and five sales gave 22, then corrected sales of 8, 0 or 27
gave 19, 27 or 0 respectively. Reused replies, incomplete timing, seven
invalid corrections, intervening chat, reset and another bot all withheld
numbers. After tightening the late-reply check, the final tests require
clarification for the tested expired replies. These tests exercise code
directly, without a UI session or live model.

## Reproduce from apps/InventoryBots

Apple Silicon macOS, Swift 6.4.2, Python 3.9.6 and zsh. Local caches reused.

```sh
python3 Academy/practice.py --subject conversation
d=$(mktemp -d)
export CLANG_MODULE_CACHE_PATH="$d/cache"
swiftc -j 1 -parse-as-library App/Core/Inventory{Math,Solver}.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose,Checks}.swift -o "$d/check"
"$d/check"
swiftc -swift-version 6 -Xfrontend -disable-sandbox -typecheck -parse-as-library App/*.swift App/Core/*.swift Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift
python3 Academy/test_practice.py
swift test -j 1 --disable-sandbox --scratch-path "$d/build"
shasum -a 256 Academy/records/2026-12-15/conversation/*.json
```

Validator checks and macOS app type-check passed before and after the late
reply change. Six scorer and 60 package tests passed on the unchanged scorer
and core before the final Gate edit. No phone, model training or cloud data.

- First `d87775d09f4a636c81494444a5fb1f48e17808053e9c78f887cbd4ddb5e6c9b0`
- Intermediate `4c74caef19dcbb1eafded40875246e7ab275242c8608cde9e2b3898bd3b7c779`
- Final `f856d589bc2d41d8cf440b44c2ae2a2bcb12ec4796bd6c06a339f00caf793e2d`

Independent implementation review pending. Try fresh multi-turn wording,
bot switching and unanswered prompts. Record revision, date and evidence.
Leave unmerged to retain the previous chat. Next priority is unseen scenarios.
