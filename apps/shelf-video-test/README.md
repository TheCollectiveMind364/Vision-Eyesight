# Shelf Video Test

Open the test in iPhone Safari to record one shelf row, see an estimate of visible packages, and compare it with an independently counted reference. This prototype keeps its records in Safari and does not send results to Collective Vision inventory.

## Run on a Mac

Use Node.js 22+ to serve the page. A clear, steady row of spaced boxes can be counted without Ollama.

```sh
SHELF_HOST=0.0.0.0 node apps/shelf-video-test/server.mjs
```

Open the Mac’s printed Wi-Fi URL in Safari on an iPhone on the same trusted network. The default bind address without the environment variable is loopback. The LAN server uses local HTTP without authentication. Use staged footage on a private network and stop the server after testing. `SHELF_MODEL` can select another installed Ollama vision model that supports structured output.

For the optional fallback, start Ollama 0.12.7 or newer on the Mac and run `ollama pull qwen3-vl:4b`. The default [Qwen3-VL model](https://ollama.com/library/qwen3-vl:4b) is a 3.3 GB download.

1. Tap the video input and record a 5–15 second clip. Hold the whole row in view with a clear margin at both ends. For a wider row, pan slowly and use the Mac fallback. The maximum length is 30 seconds. If Safari opens the picker, select a clip recorded with the Camera app.
2. Count the visible packages independently and write down the reference before revealing the estimate. Tap **Estimate visible packages**. Check any numbered outlines against the first sampled frame.
3. Enter the reference and tap **Compare and save**. An unclear clip can be analyzed again and its earlier estimate stays in the trial record. Use **Download result** to keep the report.

The video, latest marked preview and test records are stored in browser storage for the same URL. Reopening that URL restores the latest trial. Export results before clearing browser data. Result downloads contain JSON only, including outline coordinates in sampled pixels when available. Use the Camera app or an approved separate archive if the original clip needs longer retention.

## How the estimate works

The browser samples eight frames. It looks for high-contrast connected shapes against a plain background, using both margins as a reference. When two or more similarly sized, separated shapes line up and stay in nearly the same positions across all samples, the estimate is the number of outlines in a single frame. This avoids adding repeat views. It cannot identify products or see hidden stock. Touching packages, reflections, labels, low contrast and repeating patterns can still lead to mistakes.

If there is no stable row, the browser sends eight ordered JPEGs to the Mac. The model is asked to count each package once or decline. The server writes no media files. If the Mac is unavailable on the first attempt, the trial still accepts the actual count and records a null estimate. A failed retry preserves an earlier result.

Compare every estimate against the reference, including zero-count and abstention cases. Use the same physical row and count unit across phone and glasses trials. Run the synthetic regression tests from the repository root with `node --test apps/shelf-video-test/row-counter.test.mjs`.

## Reviewing a difficult row

The second version of the local counter checks for faint edges, possible joins, split packages and blur. When lids touch across a row, it can count visibly separated bodies below them if two contrast thresholds agree and the outlines stay consistent across all eight samples. A shared lid alone gives no count.

When the local check declines, **Review in this video** groups neighboring samples with the same warning. Tap a time to pause the original video at the first flagged sample. The times are sampling points. They cannot identify everything that happened between samples. A change in framing can be an intentional pan.

The review markers stay visible even if the Mac returns a number. **Stop waiting and enter my count** cancels the pending request and allows a manual comparison with no estimate. The browser may already have sent the eight JPEGs. The exported attempt keeps the review reason and the first and last sample times in milliseconds. Reopening the latest trial restores its markers.

These checks are conservative. A row of identical touching boxes can still look like one object, and a pattern printed on a package can look like a gap. A review request is not a count of zero. The staged tests use synthetic shapes and do not establish accuracy on shop footage.

## Touching boxes

The third version can number individual cartons within one connected row. It uses aligned light labels to locate possible boundaries. Each boundary needs a visible color change or dark crease extending toward both the top and bottom of the packages. The same joins and similarly sized fronts must appear across all eight samples. The estimate counts the fronts once. It runs on the device and has no access to the actual count.

Check the numbered outlines against the video. A printed divider could resemble a seam, and a box can carry multiple labels. When a join cannot be verified, the usual review and Mac fallback still apply. The exported boxes use `joined` for members of a touching group and `touchesLeft` for each shared boundary with the previous box. Older trials retain their original results and model version.
