# Christmas fridge PoC: Mac server

The iPhone app sends a Meta glasses frame about every 2 seconds. This server asks a vision model what food and drink it sees and returns `{"items":[{"name":"Milk","count":1}]}`. Python 3 standard library only, nothing to install with pip. Frames stay in memory; nothing is saved.

1. **Test the link first (no model needed):** `python3 server.py --fake`, then on the iPhone in **Fridge** enter `http://<Mac IP>:8787` and tap **Test**.
2. **Find the Mac's IP:** `ipconfig getifaddr en0` (Wi-Fi). `http://<your-mac-name>.local:8787` usually works too. Mac and iPhone must be on the same Wi-Fi; allow incoming connections if macOS asks.
3. **Real model, free and local:** install Ollama (https://ollama.com), run `ollama pull qwen2.5vl:7b`, then `python3 server.py`. Use the **7b** model (Apache-2.0, about 6 GB). Do **not** use `qwen2.5vl:3b`: its licence is non-commercial research only.
4. **Optional free-tier cloud fallback:** `export GEMINI_API_KEY=...` then `python3 server.py --backend gemini` (default model `gemini-3.5-flash-lite`, override with `GEMINI_MODEL`). This sends frames to Google, so only use it if you choose to. Never put the key in a file in this repo.
5. **Check it:** `curl http://localhost:8787/health`. Tests: `python3 -m unittest discover -v`.

Options: `--host 0.0.0.0 --port 8787 --backend ollama|gemini|fake --timeout 60`. Environment: `OLLAMA_URL` (default `http://127.0.0.1:11434/api/chat`), `OLLAMA_MODEL` (default `qwen2.5vl:7b`), `GEMINI_API_KEY`, `GEMINI_MODEL`.

The server listens on your home network with no password. Stop it (Ctrl-C) when you're not demoing.
