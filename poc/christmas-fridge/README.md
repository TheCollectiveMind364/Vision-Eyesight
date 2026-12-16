# Christmas fridge proof of concept (Dec 2026)

Demo for investors: Robbie wears the Meta glasses, looks into his fridge, and the iPhone app builds a live list of items and counts. $0.

Built on local branch `poc/christmas-fridge-demo` off main `29d6458`. This is a proof of concept. It does not write inventory, and James asked that face blur and approval gates stay out of scope for it (Dec 16, 2026, via Hive Coordinator).

Robbie won't have access to his parents' fridge until Christmas Day, and on Dec 25 he must not depend on a Mac on the same Wi-Fi (James, Dec 16, 1:42 PM PT, via Hive Coordinator). So the default is now the phone-only cloud mode.

## Option 1 (default): Direct Free Cloud (No Mac)

The phone sends each glasses frame straight to Google's Gemini API over HTTPS. It works on cellular or any Wi-Fi, including at his parents' house.

1. Get a free Google AI Studio API key at https://aistudio.google.com (free tier).
2. Build and run the app from Xcode on the iPhone. Open the **Fridge** tab. The mode picker starts on **Direct Free Cloud (No Mac)**.
3. Under the settings row, paste the key into **Paste Google AI Studio key** and tap **Save Key**. The key is kept in this phone's Keychain. **Clear Key** removes it. If the Keychain is empty, the app can also read an optional `GEMINI_API_KEY` from a local, untracked build setting. Never commit a key or add one to `CollectiveVision-Info.plist`.
4. Tap **Test**. It looks up the model with the key (no image is sent) and shows **Connected · Gemini …** or a clear error.
5. Tap **Start glasses camera**, then **Start Fridge Scan**. Look at each shelf for a few seconds.

Details:
- Model: `gemini-3.5-flash-lite` by default, changeable in the model field.
- The key is sent only in the `x-goog-api-key` header, never in the URL, never logged, and removed from error messages.
- Frames are resized to 640 px, JPEG quality 0.7, and sent about every **3.5 s** by default (adjustable in the app). If Gemini answers HTTP 429 (free-tier limit), the app pauses about 20 s and shows a notice, then continues.
- Same prompt and same list rules as the Mac server: an item joins the list after 2 sightings, its count is the most seen in any one frame, and looking away never removes it. +/−, rename, swipe to delete and Clear work the same.
- Frames go from the phone to Google. Nothing is saved by the app.

## Option 2: Local Mac Server

Pick **Local Mac Server** in the mode picker. The phone sends frames to `server.py` on Robbie's Mac on the same Wi-Fi, about every **1.8 s** by default. The Mac runs Ollama `qwen2.5vl:7b` (Apache-2.0; do not use `qwen2.5vl:3b`, which is non-commercial research only), or `--fake` for canned answers. Setup: `mac-server/README.md`.

## Code

- `mac-server/`: Python 3 standard-library server.
- iOS: `apps/collective-vision-ios/CollectiveVision/FridgePoC/`
  - `FridgeGeminiClient.swift`: modes, Gemini request building, response parsing, error sanitising (pure Foundation, tested on Linux).
  - `FridgeGeminiKeyStore.swift`: Keychain storage and the optional Info.plist fallback.
  - `FridgeFrameClient.swift`: JPEG resizing, Mac client, scan controller for both modes.
  - `FridgeListMerger.swift`: list rules. `FridgePoCView.swift`: the demo screen.
  - Tests: `CollectiveVisionTests/FridgeListMergerTests.swift`, `CollectiveVisionTests/FridgeDirectGeminiTests.swift`.

## Pre-Christmas Rehearsal

Robbie can rehearse **before Dec 25** without his parents' fridge. The vision model is general-purpose, so any fridge, pantry shelf, or items on a countertop work.

1. Reinstall the app from Xcode if needed, pair the glasses, and open **Fridge**.
2. Direct Free Cloud mode: paste the key, tap **Test**, and check that it says Connected.
3. Put a few known items where the glasses can see them: milk, eggs, juice, butter, yogurt, a jar, leftovers. Include one or two without labels.
4. Start the glasses camera and the scan. Look at the items for about 5 seconds each, look away, then look back.
5. Write down: which items appeared, which were missed or misnamed, whether counts were right, how long each answer took (shown in the status pill), and whether any 429 pauses happened.
6. Fix names with tap-to-rename and counts with +/−. Try Clear.
7. Repeat with the phone on cellular only, to match the parents' house if Wi-Fi is unknown.
8. Optionally repeat in Local Mac Server mode at home.

## Before Christmas

**Reinstall the app from Xcode on Dec 22 or Dec 23.** Robbie's free Apple ID personal-team install expires after 7 days, so a reinstall on those days keeps the app working through Christmas Day (Dec 25). Reinstalling on Dec 18 or earlier would expire before Dec 25.

## Known limits

- Two identical items on different shelves, seen one at a time, count as 1 until you tap +.
- Gemini free-tier speed, limits and accuracy on real fridge frames haven't been measured yet.
- The iOS build, Keychain save, and Gemini calls haven't been run in Xcode or on a phone yet.
