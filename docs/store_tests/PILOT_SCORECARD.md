# Offline pilot scorecard

**Status:** Rehearsal tool. The included data is invented, not evidence of an app or store test.

The [iOS inventory handoff in #94](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/94) calls for comparing the iPhone workflow with a manual count, including time spent correcting and reconciling. This scores one paired shelf trial without changing the app, touching a store system, or uploading anything. The earlier [Smith’s recognition test](2026-12-13_smiths_recognition_test.md) measured recognition only; do not reuse it as count evidence.

## Run at home before a store pilot

1. Use one shelf of ordinary items and anonymous codes (such as `ITEM-A`). Have two people count independently and reconcile differences to establish ground truth. Freeze the shelf while both methods run. For fewer order effects, alternate which method goes first on comparable shelves; repeat on another day.
2. Time the manual and phone-assisted runs separately, from the start of counting through corrections and reconciliation. Keep setup time separate. If the same stock cannot be guaranteed, do not score that trial.
3. Copy the [synthetic example](pilot_scorecard_synthetic.json) to a local file outside the repository. Record each ground-truth item once. Use a literal zero for a verified zero count; use `null` only for an app suggestion that was not made. Enter verified checks as `true` only after checking the same barcode in two fake shops and confirming that no locked identity can be silently changed. Use `null` for untested; a failed check means stop. Do not put shop names, prices, real stock, PINs, photos, or customer data in the repo or share results without permission.
4. Score the file (Python 3, standard library only):

       python3 scripts/inventory_pilot_scorecard.py docs/store_tests/pilot_scorecard_synthetic.json

Use your local path in place of the example path for an actual rehearsal.

## Read the output

- The example has suggestions for **2 of 3** items. One is two units high, one two low: **4 absolute unit errors**, not zero. Both reviewed methods finish with **3 of 3 exact**; the assisted run takes **90 versus 120 seconds**. The rehearsal still reports unverified safety checks.
- The proposed repeat target is at least **25% less elapsed time**, with neither fewer exact items nor more absolute unit error after review than manual. Setup does not count toward the timing target but is reported. An unidentified suggestion is not an exact match; coverage is shown separately.
- One paired shelf is not proof of general accuracy or privacy. This score does not clear technical gates such as face blur or server tenancy, and it does not approve real-store use.

Tests: `python3 -m unittest discover -s scripts -p 'test_inventory_pilot_scorecard.py'`.
