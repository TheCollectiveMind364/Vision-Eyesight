# Review queue · 2026-12-15 MST

[James’s camera work](https://github.com/TheCollectiveMind364/Vision-Eyesight/pulls?q=is%3Apr+is%3Aopen+author%3Ajamesberry23641-ai) · [Inventory Manager](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [All open drafts](https://github.com/TheCollectiveMind364/Vision-Eyesight/pulls)

## December 16, 2026 MST · Camera consolidation

- [#179](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/179) is the current Issue 85 camera review. It supersedes the conflicting [#93](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/93). All 17 changed paths from [a2ff973](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a2ff9730297745d4d74a15b1340b75e884538d54) are present in [c66da7b](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/c66da7b34af4858877ac3fa161e258795c9fa0b7), including the phone adapters, detectors, project setup and tests. Ten files are identical. The other seven include privacy checks, rotation and camera lifecycle changes. Keep the original branch and tests available for comparison.
- Neither build is approved for release. At c66da7b the [iOS run passed](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49718702482). The [Android run](https://github.com/TheCollectiveMind364/Vision-Eyesight/actions/runs/49718702462) had one failure in 131 tests. FaceRecallHarnessTest still expects the phone camera and detector to be absent. Reconcile both expectations with FramePathCoverageTest and exercise the actual privacy path before release.
- [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) owns Counter practice on both phones. [#180](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/180) contains distinct barcode lookup and named approval work. Keep its network and approval review separate. The Android face protection baseline is on main at 29d6458.

## Active queue · December 15, 2026 · 18:36 MST

| Owner | Open review | Focus |
| --- | --- | --- |
| James | [#93](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/93) | Phone camera sources |
| James | [#121](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/121) | Android face blur |
| Codex | [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) | Inventory Manager and Academy |

The tables below preserve the earlier snapshot. #106, #132 and #148 were consolidated in #177. Robbie authorized pausing 16 additional drafts to keep this queue focused. Their reviews and tests remain outstanding.

- Camera and device work paused in #102, #104, #107, #108, #110, #111, #119, #149 and #178.
- Privacy and tenant work paused in #97, #99, #100, #101 and #103. Revisit before rollout.
- Validator and safety proposals paused in #139 and #142. The veto change still requires human review.

Codex checked GitHub’s open PR list (19 before, three after), the 16 closure responses and each retained branch SHA with git ls-remote. All 16 matched the snapshot. Main remained at ec07dfe. No merges, branch deletions or runtime changes in this step. No application tests were run for this queue update. Reviewers can check the active list against GitHub and use the recovery steps below.

## Returning to a draft

Open the numbered link to see the discussion, tests and original scope. Check the head commit and base first. Use **Reopen pull request** on the original draft when ready to resume. If a parent needs review too, start with that row first. Preserve links to any earlier findings. Recheck conflicts, privacy requirements, tests and human approvals before shipping.

| Work | Scope | Base | Snapshot |
| --- | --- | --- | --- |
| [#93](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/93) | Issue 85: add independent phone-camera sources for Android and iOS | main | [a2ff9730](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/a2ff9730297745d4d74a15b1340b75e884538d54) |
| [#121](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/121) | Draft: on-device face blur gate for Android frames | main | [d9f7ffbf](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/d9f7ffbf9e80ab580c171a78b5111a981d67e12e) |
| [#177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) | Inventory Manager · calculator, shop isolation and Academy | main | [090f0d1e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/090f0d1e883e8668453fef92918bda453e1f86e8) |

## Evaluation and pilot

| Work | Scope | Base | Snapshot |
| --- | --- | --- | --- |
| [#132](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/132) | Add independent blind-evaluation scoring harness | main | [fece63a6](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/fece63a694d1b469b88b61c88a8acc98e9a8dadb) |
| [#148](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/148) | Record exact inputs for independent inventory scores | main | [835e0444](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/835e04442265dbd0b8d443a39c960f85b7b31c69) |
| [#106](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/106) | Add a local scorecard for manual vs. iPhone shelf rehearsals | main | [39b6eaf0](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/39b6eaf0025864aa66202db9bf1ea50ed4698360) |
| [#139](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/139) | Compositional movement and ownership validators for model proposals (evaluation-only) | #138 | [70172790](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/701727907087dfad8ec20150f3e946be2b245062) |
| [#142](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/142) | PROPOSAL (needs human decision): cue-bound release of legacy vetoes for verified composed plans | #139 | [92fcf6fa](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/92fcf6fa7962df73e61b7222e3466541ca414fb5) |

Keep evaluation results independent. #148 audits #132. #139 still targets the retained #138 branch. #142 needs a human decision before changing safety vetoes.

## Privacy, tenant separation and database proposals

| Work | Scope | Base | Snapshot |
| --- | --- | --- | --- |
| [#97](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/97) | Spec for PR #94: crop-only fingerprints and local file protection | main | [8f0b9d4b](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/8f0b9d4b621624f1437abc166babf1e53d191840) |
| [#99](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/99) | Propose tenant scoping for the count_assist role | main | [fb566c1e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/fb566c1e002028fbf7f365133577e020735daee6) |
| [#100](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/100) | Add a face-blur specification and acceptance tests | main | [378e0adc](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/378e0adccd8f19c713a2ca84a07732abf94003f5) |
| [#101](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/101) | Propose search_path pins for five inventory helpers | main | [8df02d24](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/8df02d248eb6b2cf657edd443f835508c4968a8e) |
| [#103](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/103) | Plan: bind local inventory reads and writes to the selected business | main | [62f3fcc2](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/62f3fcc2cdcfcfd9bf9a04307cd107acbfac2e62) |

Keep database proposals unapplied. Revisit these checks before customer rollout.

## Camera work and device checks

| Work | Scope | Base | Snapshot |
| --- | --- | --- | --- |
| [#102](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/102) | iOS · Live counting, shop records and crop-only enrollment | #93 | [3275932e](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/3275932e2b00c649a633b20093da9501fd973f6d) |
| [#104](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/104) | Blur faces on device before preview, detection, and OCR | #93 | [b9abc762](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/b9abc7627409f0bb4ea35f4019060f46c442c2b9) |
| [#107](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/107) | Put live count on blurred frames | #104 | [3146155c](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/3146155c3627852465dad9178453c98f36c258c1) |
| [#108](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/108) | Associate iOS detector boxes to instance ids | #107 | [20df68ca](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/20df68cac6681c482fc493ed77c648f8f8eeb010) |
| [#110](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/110) | Count iOS instances only inside the session | #108 | [bd2910c9](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/bd2910c9de00e25cc5d0a7ec30b543779e4c610b) |
| [#111](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/111) | Associate Android detector boxes to instance ids | #110 | [9a9f2fd4](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/9a9f2fd4c87844ce0ff36a1a973b8be5d5e40115) |
| [#119](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/119) | INV-14: iOS ranked candidate review (PR 112 updated for current main) | main | [13a18e66](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/13a18e662c33c428e2b89847afc38a85e58ed6ca) |
| [#149](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/149) | Add a physical Android face-blur QA handoff for #121 | main | [1717bb1f](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/1717bb1fca3fdcdb5f46e29ded1710f89640c24e) |
| [#178](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/178) | Keep upright and rotated frame coverage on the face-blur branch | #104 | [100eddc3](https://github.com/TheCollectiveMind364/Vision-Eyesight/commit/100eddc3075d163e06ea50438696b620ba8c25ff) |

#149 covers device QA for #121. #178 covers the orientation tests for #104. GitHub reported #104, #107, #108, #110 and #111 as non-mergeable at inspection. Verify the chain in base order. For #107 the branch and PR metadata showed 3146155 while the Git pull ref still showed its parent 2a1275c. Check the live head before testing.

## Audit record · Codex · 2026-12-15 MST

The 17 files from #106, #132 and #148 are included unchanged in #177. All three source diffs were additions only. Compared the staged paths to each source tree with git diff --cached --exit-code. Keep independent scoring separate from prediction and keep future keys private. Those three review entries can close once the remote matches. The tables preserve the original base relationships at inspection, regardless of subsequent queue status.

Verified all 22 PR head SHAs against their named branches via GitHub metadata and git ls-remote before changing the queue. Smoke-tested the unchanged synthetic scoring tools from #132, #148 and #106 in an isolated temporary directory using Python 3.9.6. The 16 scorer, six audit and six scorecard tests passed. The scorer was repeated to capture the test count. No live data, deployments or device checks. Independent review requested before release.

Reproduce in a temporary directory with the tools from the linked commits. Run python3 -B -m unittest discover -s tests from tools/inventory-evaluation, then use the same command from the temporary root with -s tools/inventory-eval-audit and -s scripts respectively.
