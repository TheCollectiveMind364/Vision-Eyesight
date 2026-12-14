# InventoryBots | Practice build

This standalone project implements the first prototype in the [setup guide](../../docs/collective-bots-setup-guide.md). It has a separate app ID and a local SwiftData store. There is one fictional workspace. Never enter real shop or personal information. There is no connection to the inventory app, Square, or a live database.

## Run the demo

1. Run `bash verify.sh`, then `swift test` in this directory. See [environment notes](ENVIRONMENT.md).
2. Open InventoryBots.xcodeproj with Xcode 27 or newer. Select My Mac or an iOS 26+ simulator. For a physical phone use an approved development team locally. Leave signing credentials out of Git.
3. Choose Counter and Count sample. One sealed six-pack plus eight loose units gives 14. Only the deterministic count is evidence. AI replies are drafts.
4. Choose Tools → Save sample report. Decline and inspect Recent activity. Repeat and allow once, then read the saved report. New reports use unique names. A missing report produces an error.
5. Choose Routines → Enable sample count · On open. Leave the app and return. Review the added routine turn. Disable it with the same menu. Hourly runs use the same sample and skip missed duplicates. After a sample count the repeat shortcut enables this single action.
6. In Coordinator, type a fictional question containing “bot” and hand it to BotBuilder. Other drafts route to Counter. Tools → Draft a count bot shows an inert Swift template. It cannot register, execute, deploy or publish code.
7. Use Send to try local chat. When the model is unavailable, the sample tools still work. Restart and check that each bot retained its own thread.

## Boundaries and open work by guide step

- **1–3** — The app passes up to eight recent turns for the selected bot to [LanguageModelSession](https://developer.apple.com/documentation/foundationmodels/languagemodelsession). [SwiftData](https://developer.apple.com/documentation/swiftdata/modelcontainer) holds bots, turns, routines and activity locally with CloudKit disabled. No field-level encryption, retention policy or per-shop authentication yet. Reports are shared within this single practice workspace. Before real use, isolate all memory, reports, approvals and scheduled work by authenticated shop and test switching with in-flight requests.
- **4** — Manual tools have fixed inputs. The model never dispatches them. Save, calendar read, public sample fetch and reminder require a user decision per invocation. Calendar access can expose all events to the process. Only the number of today’s titles beginning with [Inventory] enters history. The public sample request uses a fixed GitHub URL on the prototype branch and rejects redirects and oversized responses. Retarget it before branch retirement. A reminder is a separate one-time action. No official write capability exists.
- **5** — [BackgroundTasks](https://developer.apple.com/documentation/backgroundtasks/bgtaskscheduler) refresh with processing fallback on iOS and [NSBackgroundActivityScheduler](https://developer.apple.com/documentation/foundation/nsbackgroundactivityscheduler) on Mac request opportunistic checks. Foreground activation also checks overdue work. No guaranteed cadence, closed-app Mac daemon, automatic notifications or general sequence recorder. Test actual wake times, interruption and cancellation on hardware.
- **6–8** — Explicit handoff, per-bot histories, activity records and a review-only bot template are starting points. Tool decisions are logged without calendar titles. Model output has no executable path. No autonomous spawning, generated code execution, camera, GitHub credentials or implicit approval. Review consent, dismissals, audit retention and authorization with the project owners before expanding.
- **9–10** — Next use a synthetic shop-scoped adapter for barcode and pack evidence. Verify background work and notification delivery on a signed phone, test after reboot and review privacy before distribution. Real POS integration, TestFlight, remote notifications and Hive networking remain outside this prototype.

## Verification record

December 14, 2026. Six Swift Testing tests passed on Mac, including four parameterized consent cases using probes, local report roundtrip, restart from disk, isolation between bot histories, routine timing, invalid actions and quantity bounds. The restricted shell emitted Core Data change-notification registration diagnostics. The disk reopen check passed. Xcode builds succeeded for Mac, iOS simulator and unsigned iPhone. On Mac, Count sample returned 14 and on-device chat answered a fictional question. A separate CPU-only smoke test with Ollama’s bundled runner and Qwen2.5 0.5B succeeded after Metal initialization failed in the restricted shell. The app does not depend on that runner.

Real calendar data, actual notification delivery, prolonged background scheduling, reboot and signed physical iPhone operation still need verification. Keep the practice store separate when rolling back. Closing the draft leaves the original app untouched.

Xcode also confirmed InventoryBots running on the iPhone 17 simulator.
