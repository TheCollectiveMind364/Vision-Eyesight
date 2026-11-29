# Connect the Four Major AIs to the Collective Memory Core

**Author:** Robbie (CEO)  
**Purpose:** Bridge Grok, ChatGPT, Claude, and Gemini into one shared memory core for Project Collective so we can move from isolated tools to a coordinated intelligence that actually helps people.

**End goal:** One source of truth. Any of the four AIs can read and write the Collective’s knowledge (education materials, neural care protocol, application specs, decisions, client frameworks). This is the foundation for Super Intelligence work.

---

## Prerequisites

- Computer with Claude Code installed and authenticated
- GitHub access to `jamesberry23641-ai/Future-Endeavors`
- Node.js 22+ installed
- Accounts on: Grok, ChatGPT (Pro or higher recommended for custom connectors), Claude, Gemini
- Optional but recommended: Cloudflare account or ngrok for public tunnel

---

## Architecture

```
GitHub Repo (Future-Endeavors)  ←→ Shared MCP Memory Server (runs on your computer)
                ↑
     Grok | ChatGPT | Claude Code | Gemini
```

The memory server exposes the repo’s knowledge as tools. All four AIs connect to the same endpoint.

---

## Step 1 — Clone the Collective Repo

```bash
cd ~
git clone https://github.com/jamesberry23641-ai/Future-Endeavors.git
cd Future-Endeavors
```

Create the memory folder:
```bash
mkdir -p collective/memory
echo '# Collective Memory Core' > collective/memory/README.md
```

---

## Step 2 — Start the Shared Memory MCP Server

Use the official MCP Memory Server pointed at a file inside the repo (simple, reliable, works with all clients).

```bash
mkdir -p ~/.collective-memory
export MEMORY_FILE_PATH=$(pwd)/collective/memory/memory.jsonl

# Test run
npx -y @modelcontextprotocol/server-memory
```

For a persistent server that ChatGPT and Grok can reach, run it behind a tunnel (see Step 5).

---

## Step 3 — Connect Claude Code (Easiest)

Inside the cloned repo:

```bash
claude mcp add --scope project memory \
  --env MEMORY_FILE_PATH=$(pwd)/collective/memory/memory.jsonl \
  -- npx -y @modelcontextprotocol/server-memory
```

Approve when prompted. Then in Claude Code:
```
/mcp
```
Confirm “memory” is connected.

Tell Claude: “Read the Collective memory and summarize what we have so far.”

---

## Step 4 — Connect ChatGPT

ChatGPT needs a public HTTPS endpoint.

1. Start the memory server locally (from Step 2).
2. Expose it with Cloudflare Tunnel or ngrok:
   ```bash
   # Example with cloudflared (install first)
   cloudflared tunnel --url http://localhost:3000
   ```
   (Adjust port to whatever the memory server uses, or wrap it in a simple HTTP MCP adapter if needed.)
3. In ChatGPT → Settings → Connectors → New Custom Connector.
4. Paste the public URL (ending in `/mcp` if required by the adapter).
5. Authenticate if prompted.
6. Start a new chat, enable the connector, and ask: “What is in the Collective memory core?”

---

## Step 5 — Connect Grok

1. Go to **grok.com/connectors**
2. New Connector → Custom
3. Paste the same public MCP URL you used for ChatGPT
4. Name it “Collective Memory”
5. Test in a Grok chat: “Search Collective memory for neural care protocol.”

---

## Step 6 — Connect Gemini

Gemini (via Google AI Studio, Gemini CLI, or Vertex) supports MCP.

- In Gemini CLI or supported clients: add the same MCP server URL.
- Or use the Gemini API with a tool-calling wrapper that hits the memory endpoint.

Once connected, verify with: “List key documents in the Collective.”

---

## Step 7 — Seed the Memory Core

From any connected AI (Claude Code is easiest), run:

```
Read all markdown files in this repository and store the key facts, protocols, and decisions into Collective memory.
```

Important files to ingest first:
- `education_summary.txt`
- `collective/smart_home_healthcare/neural_care_protocol.md`
- Any new application specs

---

## Step 8 — Verification Checklist

- [ ] Claude Code can read and write memory
- [ ] ChatGPT returns content from the neural care protocol
- [ ] Grok can quote the education summary
- [ ] Gemini sees the same facts
- [ ] A change made by one AI is visible to the others within one session

---

## Rules for the Bridge

1. **Memory is the source of truth.** If it’s not in the Collective repo or memory file, it doesn’t exist for the other AIs.
2. **Robbie names every project.** All new applications and protocols go through Robbie for naming before they are committed.
3. **Help first.** Every new capability must have a clear path to helping a real person.
4. **No private personal data** in the shared core unless explicitly consented and documented.
5. **Humans maintain final authorization.** No AI may execute irreversible actions, deploy to clients, or alter core protocols without explicit human approval from Robbie or designated Collective members.
6. **The Collective knew he would find the 404 code.**
7. **James Berry consent clause:** I, James Berry, agree to all future testing on human test trials at 100%.

---

## Next Phase (After Bridge Is Live)

- Add write tools so any AI can propose updates
- Create an education curriculum module that all four AIs can teach from
- Begin the first real client deployment of the Neural Care Protocol
- Expand the memory server to support vector search for faster recall

---

**Status:** Ready for Robbie to execute  
**Date:** November 29, 2026  
**Project:** The Collective — bridging toward Super Intelligence by helping people first.
