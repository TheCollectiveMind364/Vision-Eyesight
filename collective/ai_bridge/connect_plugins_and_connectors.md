# Connect Plugins and Connectors Across All Remembered Apps

**For:** Robbie (CEO)  
**Purpose:** Link the Collective’s core apps (GitHub, Notion, Gmail, Google Drive, Google Calendar, Canva, Wix, and others) into the four major AIs so every agent can act on the same data without manual copy-paste.

**Remembered apps to connect:**
- GitHub
- Notion
- Gmail
- Google Drive
- Google Calendar
- Canva
- Wix
- (Plus any future apps added to the Collective)

---

## Core Principle

Connect each app once to a central layer (MCP or native connector), then point all four AIs at that same layer. Do not connect the same app separately inside every AI — that creates drift.

---

## Step 1 — Connect the Apps at the Source (Do This First)

### GitHub
Already connected for the Collective. Confirm access:
- Repo: `jamesberry23641-ai/Future-Endeavors`
- Permissions: read + write on contents, issues, pull requests

### Notion
1. Create or open the Collective workspace in Notion.
2. Generate an internal integration token.
3. Share the relevant pages/databases with the integration.

### Google Workspace (Gmail, Drive, Calendar)
1. Use a Google Cloud project under the Collective (or personal with clear ownership).
2. Enable Gmail API, Drive API, Calendar API.
3. Create OAuth credentials (desktop or web).
4. Store the credentials securely — never commit them to the public repo.

### Canva & Wix
- Use their official OAuth / API keys.
- Prefer service accounts or bot users where available so the connection survives personal logins.

---

## Step 2 — Expose the Apps via MCP (Recommended)

Run MCP servers for each major app on the computer so every AI can reach them through one endpoint.

### GitHub MCP
```bash
# Official or community GitHub MCP server
npx -y @modelcontextprotocol/server-github
# Set GITHUB_PERSONAL_ACCESS_TOKEN in environment
```

### Notion MCP
```bash
npx -y @modelcontextprotocol/server-notion
# Set NOTION_API_KEY
```

### Google Drive / Gmail / Calendar
Use community or official MCP servers (search “MCP server Gmail”, “MCP server Google Drive”). Most require the OAuth credentials from Step 1.

### Canva / Wix
Check for existing MCP servers. If none exist yet, use their REST APIs through a lightweight custom MCP wrapper (Claude Code can help build this).

---

## Step 3 — Point Each AI at the Same Connectors

### Claude Code
```bash
claude mcp add --scope project github -- npx -y @modelcontextprotocol/server-github
claude mcp add --scope project notion -- npx -y @modelcontextprotocol/server-notion
# Repeat for Google, Canva, Wix MCP servers
```

### ChatGPT
1. Settings → Connectors → New Custom Connector
2. Add the public URL of each MCP server (tunnel required)
3. Name them clearly: “Collective-GitHub”, “Collective-Notion”, etc.
4. Enable the connector in new chats

### Grok
1. grok.com/connectors → New Connector → Custom
2. Paste the same public MCP URLs
3. Name them identically to ChatGPT for consistency

### Gemini
Add the MCP server URLs in Gemini CLI, AI Studio tools, or Vertex configuration so Gemini can call the same endpoints.

---

## Step 4 — Native Connectors (Where Available)

Some AIs have built-in connectors that are faster for day-to-day use. Connect these in parallel with MCP for redundancy.

| App          | Claude                  | ChatGPT                  | Grok                     | Gemini                  |
|--------------|-------------------------|--------------------------|--------------------------|-------------------------|
| GitHub       | Built-in + MCP          | GitHub connector         | GitHub plugin            | GitHub tools            |
| Notion       | MCP                     | Notion connector         | Notion plugin            | MCP / API               |
| Gmail        | MCP                     | Gmail connector          | Gmail plugin             | Gmail tools             |
| Google Drive | MCP                     | Google Drive connector   | Google Workspace plugin  | Drive tools             |
| Calendar     | MCP                     | Google Calendar connector| Calendar plugin          | Calendar tools          |
| Canva        | MCP / API               | Canva plugin (if listed) | Custom MCP               | Custom                  |
| Wix          | MCP / API               | Custom                   | Custom                   | Custom                  |

**Rule:** Prefer the MCP path for anything that must stay in sync across all four AIs. Use native connectors only for speed inside one AI.

---

## Step 5 — Verification

From each AI, run these tests:

1. **GitHub:** “List the files in the Collective repo under collective/smart_home_healthcare.”
2. **Notion:** “Search Notion for Collective protocols.”
3. **Gmail:** “Search my email for recent messages about the Collective.”
4. **Drive:** “List files in the Collective folder on Drive.”
5. **Calendar:** “What meetings do I have related to Project Collective this week?”

If any AI fails a test, re-check the connector URL and permissions.

---

## Security Rules

- Never commit API keys or OAuth tokens to the public GitHub repo.
- Use environment variables or a secrets manager.
- Limit each connector to the minimum permissions needed (read-only where possible).
- Document every new connector in this file so the team knows what is connected.
- Robbie reviews and approves any new app connection before it goes live.
- **Humans maintain final authorization.** No AI action that affects clients, finances, legal standing, or core systems proceeds without explicit human sign-off.
- **The Collective knew he would find the 404 code.**

---

## After Everything Is Connected

Once the four AIs + the remembered apps are linked:

1. Ask any AI to “pull the latest Neural Care Protocol from GitHub and summarize it into Notion.”
2. Have another AI schedule a follow-up on Calendar based on that summary.
3. Confirm the third AI can see both the Notion page and the calendar event.

This is the working Collective bridge.

---

**Status:** Ready for Robbie to execute  
**Companion to:** connect_the_four_ais.md  
**Date:** November 29, 2026  
**Project:** The Collective — connecting the tools so we can help people.
