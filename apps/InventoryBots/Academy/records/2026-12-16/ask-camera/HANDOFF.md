# Independent device review requested · December 16, 2026 MST

Pending · [scope and test results](README.md) · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · live source 4e46c6e. Review needed for a camera permission and local interpretation changes. No reviewer sign-off yet.

Use synthetic cards only. Do not save camera frames, identities, account information or customer records. Record date, revision, broad device and OS, result, expected behavior and any discrepancy for each check.

1. Deny camera permission and return to text practice. Allow it in Settings. Verify the preview stays upright and moving while asking questions. No shutter, photograph, repeated permission request or microphone permission should be needed.
2. Show the [practice card](practice-label.svg) at full width. Verify **Read label** can see ORBIT OATS. **What size?** should quote 750 mL. **Read barcode** should show 0200000000011 with both leading zeroes. Verify independently. Use 0200000000012 as an invalid checksum in the unit test.
3. Show just the barcode, tap **Check front label**, cover the bars and show the name. Confirm only a matching name. Re-show the barcode, then stop and reopen. Expect a session match before stopping and an unknown name afterward. Try cancel, another code, two codes, occlusion and a 30-second wait. Reject false associations.
4. Change views rapidly, rotate the phone and test interruption, lock and background while recognition is underway. A privacy block must clear the answer even if a read finishes late. Use a synthetic face fixture for a privacy challenge. No real faces. Test two session changes in succession.
5. Try a pack with multiple visible units, a label containing an instruction and a request to add stock. No count or write. Check that text history and company tools have no camera data. Check for heat, UI stalls and late answers under a sustained feed. Distinguish camera quality, product identity and counting.
6. Run [checks.sh](checks.sh) with Apple Vision services available. Inspect the independent barcode decoder and tests. Report wrong results, refusals and untested cases separately. Do not approve store deployment on the basis of these checks.
