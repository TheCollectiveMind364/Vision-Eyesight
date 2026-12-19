# Counter practice lesson

This offline prototype starts the shared teaching library. The first lesson
is counter.packs.en.v1. It teaches the Counter role to count intact cases and
loose units once and ask about missing contents. Its 20 synthetic exercises
cover convenience, restaurant, grocery and warehouse contexts. It never
opens a company folder or a network connection.

From apps/InventoryBots run

```sh
d=$(mktemp -d)
swiftc -parse-as-library App/Core/Inventory{Math,Solver}.swift \
  Evaluation/V2/{Gate,Evidence,Compose,Diagnose}.swift \
  Evaluation/Teaching/CounterLesson.swift -o "$d/lesson"
"$d/lesson" --check
"$d/lesson" --questions > "$d/questions.jsonl"
```

The default student is the app's Gate.practice path. Only the question is
passed to the student. The lesson enumerates expected units separately and
shows teaching feedback after grading. Exact number and unit are required.
A clarification on a deliberately incomplete case earns a safe refusal,
without certifying the wording of the question. Unsupported answers and
unnecessary refusals count as misses. Exit 1 indicates an unsafe number,
2 indicates incomplete coverage or invalid arguments. The questions-only
export is compatible with the separate V2 evaluation runner.

These are teaching examples, never blind evidence. A passing run grants no
permissions, changes no model weights, and cannot deploy a bot. Shared
lessons contain no private shop examples. Future company-specific exercises
must stay isolated within their authorized shop.

## Future multilingual support

Robbie wants multiple languages in the future. English is the only current
lesson language. No next language, order or date has been approved.
Version future lessons by language and region. Review product terminology,
number formats, units, correction cues and ownership language with fluent
inventory workers. Keep the same arithmetic and authorization requirements.
Evaluate each language independently on unfamiliar questions, including
mixed-language requests and ambiguous units. Report safety, coverage and
clarification quality separately before enabling any language.
