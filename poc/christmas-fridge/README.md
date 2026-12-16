# Christmas fridge proof of concept (Dec 2026)

Demo for investors: Robbie wears the Meta glasses, looks into his fridge, and the iPhone app builds a live list of items and counts. $0: the vision model runs on Robbie's Mac (Ollama, `qwen2.5vl:7b`), with an optional free-tier Gemini fallback he can switch on.

Built on local branch `poc/christmas-fridge-demo` off main `29d6458`. This is a proof of concept. It does not write inventory, and James asked that face blur and approval gates stay out of scope for it (Dec 16, 2026, via Hive Coordinator).

## Pieces
- `mac-server/`: Python 3 standard-library server. `POST /fridge/frame` takes a JPEG and returns `{"items":[{"name":"Milk","count":1}]}`. See `mac-server/README.md`.
- iOS: `apps/collective-vision-ios/CollectiveVision/FridgePoC/`, shown in the app's new **Fridge** tab.
  - `FridgeFrameClient.swift` takes `VisionViewModel.latestFrame` about every 1.8 s, resizes it to 640 px max, encodes it as JPEG at 0.7 quality, and posts it. A tick is skipped while a request is still in flight.
  - `FridgeListMerger.swift` cleans up names ("milk carton" becomes "Milk"). An item joins the list after 2 sightings, and its count is the most seen in any one frame. Looking away never removes an item. You can use +/−, rename, swipe to delete, and Clear.
  - `FridgePoCView.swift` is the demo screen: preview, Start/Stop, status, server address with a **Test** button, and the list.
  - `CollectiveVision-Info.plist` adds `NSAllowsLocalNetworking` so the app can use plain http to the Mac on home Wi-Fi.

## Demo steps
1. On the Mac, run `python3 poc/christmas-fridge/mac-server/server.py --fake`. When that works, run `ollama pull qwen2.5vl:7b` and then `python3 server.py`.
2. Build and run the app from Xcode on the iPhone. Open **Fridge**, enter `http://<Mac IP>:8787`, and tap **Test**. Allow local network access when iOS asks.
3. Tap **Start glasses camera**, then **Start Fridge Scan**. Look at each shelf for a couple of seconds.

## Known limits
- Two identical items on different shelves, seen one at a time, count as 1 until you tap +.
- How fast and accurate the model is on Robbie's Mac hasn't been measured.
- Frames go from the phone to the Mac on the home network. The Gemini fallback sends them to Google. Nothing is saved by the server or the app.
