# Shelf Video Test

Open the test in iPhone Safari to record a short sweep of one shelf row, see a model estimate of visible packages, and compare it with an independently counted reference. This prototype keeps its records in Safari and does not send results to Collective Vision inventory.

## Run on a Mac

With Node.js 22+ and Ollama 0.12.7 or newer installed, start Ollama. The default [Qwen3-VL model](https://ollama.com/library/qwen3-vl:4b) is a 3.3 GB download. In a terminal, run:

```sh
ollama pull qwen3-vl:4b
SHELF_HOST=0.0.0.0 node apps/shelf-video-test/server.mjs
```

Open the Mac’s printed Wi-Fi URL in Safari on an iPhone on the same trusted network. The default bind address without the environment variable is loopback. The LAN server uses local HTTP without authentication. Use staged footage on a private network and stop the server after testing. `SHELF_MODEL` can select another installed Ollama vision model that supports structured output.

1. Tap the video input and record a slow 5–15 second sweep. The maximum length is 30 seconds. If Safari opens the picker, select a clip recorded with the Camera app.
2. Count the visible packages independently and write down the reference before revealing the estimate. Tap **Estimate visible packages**. The model receives up to eight time-ordered samples and is asked to count each physical package once.
3. Enter the reference and tap **Compare and save**. An unclear clip can be analyzed again and its earlier estimate stays in the trial record. Use **Download result** to keep the report.

The video and test records are stored in browser storage for the same URL. Reopening that URL restores the latest trial. Export results before clearing browser data. Result downloads contain JSON only. Use the Camera app or an approved separate archive if the original clip needs longer retention. The Mac receives only sampled JPEG frames for inference and the server writes no media files.

A reported estimate is a model output. Compare it against the reference, including zero-count and abstention cases. Use the same physical row and count unit across phone and glasses trials.
