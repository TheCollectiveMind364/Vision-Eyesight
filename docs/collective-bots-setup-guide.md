## Goal

Enable Robbie to start building our own persistent, autonomous bots that match (and exceed) current Grok Bots capabilities, then build a meta-bot that can create and manage new bots. Aligns with Collective Vision / Hive Mind goals: ethical, privacy-first, human-governed agents that help fund and advance the SI while remaining 100% legal and inventory-focused where relevant.

**Grok Bots baseline (from public descriptions as of Dec 2026):**
- Persistent shared cloud computer (browser, filesystem, terminal) per user account
- Named agents with cross-session memory (preferences, files, logins)
- Connectors to apps (Gmail, Calendar, Drive, Slack, Notion, etc.) + computer-use for non-API sites
- Routines: learn by watching once, then schedule or event-triggered execution while user is away
- Multi-bot coordination / parallel work / group threads
- Always-on: work continues after client closed
- Desktop (Mac/Windows) + mobile (iOS) messaging interface

We want native iOS + Mac versions that do all of the above **and then some** (on-device privacy, deeper Vision-Eyesight / Square inventory integration, ethical safeguards, eventual crowd-sourced Hive elements).

## Required Applications & Tools for Robbie

### Core Development Environment (Mac required)
1. **Xcode 27+** (Apple Silicon Mac on recent macOS, e.g. Tahoe 26.x+)
   - Free from developer.apple.com / Mac App Store
   - Agentic coding mode, Device Hub for simulator interaction, MCP bridge, Agent Client Protocol (ACP) for external agents, Foundation Models support
   - Essential for building, testing, and validating Swift bots
2. **Physical test devices**
   - Recent iPhone (for background tasks, notifications, App Intents, real battery/network behavior)
   - Mac for persistent agent host
3. **Apple Developer Program** membership (for device deployment, TestFlight, eventual App Store if distributing)

### AI Coding Accelerators (optional but highly recommended)
4. **Claude Code**, **Cursor**, **OpenAI Codex**, or similar
   - Connect to Xcode via MCP / ACP (Settings → Intelligence → Allow external agents)
   - Use for rapid scaffolding of agent loops, tool definitions, memory layers
5. **Local model runners** (privacy-aligned with Collective goals)
   - **Ollama** or **MLX** (Apple Silicon optimized) on Mac
   - Test on-device / hybrid inference without sending data to third parties
   - Foundation Models framework (on-device, free) as primary for many tasks

### Automation, Persistence & Background
6. **Shortcuts** app (built-in iOS/Mac) + App Intents
   - User-facing entry points and simple routines
7. Background execution knowledge / tools
   - `BackgroundTasks` framework (BGAppRefreshTask, BGProcessingTask, BGContinuedProcessingTask on iOS 26+)
   - On Mac: `launchd`, `NSBackgroundActivityScheduler`, login items / agents
   - Consider open-source helpers like DurableAgents (event-sourced, crash-safe agents in Swift with routines, Secure Enclave, MCP)
8. **Argent** or similar agent-control MCP servers
   - Lets coding agents (and later our bots) drive the iOS Simulator / real apps for testing computer-use style flows

### Data, Connectors & Supporting Apps
9. Built-in frameworks (no extra app install):
   - SwiftData / Core Data for memory & state
   - EventKit (Calendar), Contacts, MessageUI / Mail, UserNotifications
   - Foundation Models + Vision (OCR/barcode if tying into inventory)
10. Optional third-party:
    - Database browser (e.g. DB Browser for SQLite) for inspecting agent memory
    - Browser automation options if full computer-use is needed (Playwright bindings or Accessibility APIs on Mac)

### Recommended Open-Source Starting Points
- DurableAgents (crash-safe Swift agents, routines, MCP, Foundation Models)
- Swift Agent Skills collections (twostraws/Swift-Agent-Skills, Techopolis/awesome-ios-ai)
- Background Execution agent skills for correct BGTask usage
- XcodeBuildMCP / MobileBuildMCP for agent-driven builds

## Suggested Architecture for Collective Bots

**Phase 1 – Core parity with Grok Bots**
- Mac app as primary persistent host (full filesystem, terminal-like execution, browser control via WKWebView or external)
- iOS companion app for messaging, notifications, light routines, and approvals
- Shared memory store (SwiftData + optional encrypted sync)
- Tool system: native APIs + MCP servers for extensibility
- Routine engine: schedule (BG tasks / launchd) + event triggers (notifications, calendar, file changes)
- Multi-agent coordination: shared context threads, hand-offs with human approval gates
- Ethical / privacy layer: face blur where cameras used, data minimization to inventory only, human approval before consequential writes (align with Privacy Guardian agent rules)

**Phase 2 – “Then some” enhancements**
- Deep Square POS + Vision-Eyesight inventory integration (accurate counts, no predictive guessing)
- On-device first with Foundation Models; cloud only when needed and consented
- Crowd-sourced / Hive node elements (signed messages, routing) when ready
- Meta glasses hooks if useful for real-world inventory actions

**Phase 3 – Meta-bot that builds its own bots**
- Specialized agent with code-generation tools (via Xcode MCP or local Swift templates)
- Can propose new agent definitions, generate Swift packages / tool implementations, register routines, and open PRs or create issues for human (James / Robbie) approval
- Safety: all new bots start sandboxed; consequential actions require explicit human sign-off; preserve audit trail
- Goal: accelerate the Collective Hive Mind while remaining fully human-governed and legal

## Step-by-Step Instructions

### Step 1: Environment Setup (Mac)
1. Install or update to the latest macOS compatible with Xcode 27 (Apple Silicon required).
2. Download and install Xcode 27+ from developer.apple.com or the Mac App Store.
3. Open Xcode, accept licenses, install additional components if prompted.
4. Sign in with your Apple ID in Xcode → Settings → Accounts.
5. Create a free or paid Apple Developer account if not already done.
6. (Optional but recommended) Install Claude Code, Cursor, or Codex CLI. In Xcode → Settings → Intelligence, enable external agents and connect via MCP/ACP.
7. Install Ollama or MLX for local models: download from their sites, pull a suitable model (e.g. a small Llama or Apple-optimized model).
8. Install Argent if desired: follow their npx init instructions for MCP control of Simulator.
9. Clone the Vision-Eyesight repo and open the relevant iOS/Mac targets in Xcode.

### Step 2: Create the Basic Bot Project
1. In Xcode, create a new multiplatform (iOS + macOS) app using SwiftUI, or add a new target to the existing Collective Vision iOS project.
2. Name it something boring and clear like “InventoryBots” or “CollectiveAgents” (avoid surveillance-sounding names).
3. Enable Background Modes in the target’s Signing & Capabilities (Background fetch, Background processing, Remote notifications as needed).
4. Add SwiftData model container for persistent memory.
5. Set up a simple messaging UI (chat-like list of conversations with named bots).
6. Integrate Foundation Models: create a LanguageModelSession for on-device inference.
7. Build and run on Simulator and a physical device to confirm basic launch.

### Step 3: Add Memory and Persistence
1. Define SwiftData models for Bot (name, description, system prompt), MemoryEntry, Routine, and ConversationTurn.
2. Implement a MemoryManager that loads/saves context for each bot across launches.
3. Add encryption for sensitive fields using Secure Enclave where appropriate.
4. Test that a conversation survives app restart and device reboot.

### Step 4: Implement Tools and Connectors
1. Create a Tool protocol with name, description, and execute method (for MCP compatibility).
2. Implement initial tools:
   - Local file read/write (sandboxed).
   - Calendar read via EventKit (request permissions).
   - Simple web search or URL fetch.
   - Notification scheduling.
3. Register tools with the Foundation Models session or a custom agent loop.
4. Add human-approval gates for any tool that writes data or sends messages.
5. Test each tool in isolation from the messaging UI.

### Step 5: Build the Routine Engine
1. Define Routine model: trigger type (schedule, event), schedule (time interval or calendar), action prompt, enabled flag.
2. On iOS: Register BGAppRefreshTask and BGProcessingTask identifiers in Info.plist and AppDelegate/Scene.
3. Schedule routines using BGTaskScheduler; handle them by loading the bot, running the prompt with tools, and posting a notification or updating UI on next launch.
4. On Mac: Use NSBackgroundActivityScheduler or a launchd plist for more reliable always-on behavior.
5. Add a “Teach this routine” flow: user performs steps once, bot records the sequence, then converts it into a reusable routine.
6. Test scheduled execution while the app is backgrounded or closed (note iOS limits; Mac is more reliable for true always-on).

### Step 6: Multi-Bot Coordination
1. Allow multiple named bots to share a context thread or message each other via an internal queue.
2. Implement a simple hand-off: one bot can spawn or message another with a task.
3. Add a coordinator bot that routes requests based on descriptions (similar to Hive Coordinator).
4. Enforce that all consequential actions still require explicit human (James or Robbie) approval.

### Step 7: Privacy and Ethical Safeguards
1. Integrate face-blur pipeline if any camera/vision features are added (reuse Vision-Eyesight code).
2. Restrict data access strictly to inventory-related scopes; no broad surveillance.
3. Log all tool calls and decisions for audit.
4. Add Privacy Guardian-style checks before any write that affects official records.
5. Document consent and data-minimization rules in the bot system prompts.

### Step 8: Build the Meta-Bot (Bot that Builds Bots)
1. Create a special “BotBuilder” agent with tools for:
   - Reading existing bot templates.
   - Generating new Swift code for tools or agent configs (using local model or Xcode MCP).
   - Creating new Routine definitions.
   - Opening a draft PR or GitHub issue for review (via GitHub API or MCP).
2. Sandbox the generated code: it cannot self-deploy without human approval.
3. Test by asking the meta-bot to propose a simple new inventory-count bot and review the output.
4. Iterate until it reliably produces reviewable, compliant agents.

### Step 9: Integration and Testing
1. Wire the bots into the existing Vision-Eyesight inventory flows (Square sync, barcode/OCR where applicable).
2. Test end-to-end: schedule a routine that checks inventory status and notifies.
3. Verify background execution on device.
4. Run privacy and ethics review with the Privacy Guardian agent or human review.
5. Document setup and usage in the repo (update FOUNDATION.md or a new BOTS.md).

### Step 10: Deployment and Iteration
1. Use TestFlight for internal testing with James and Robbie.
2. Collect feedback on reliability of routines and approval flows.
3. Expand tools and connectors based on real needs (always with human gate).
4. Plan the next phase for Hive node networking once core bots are stable.

## Next Steps for Robbie
1. Complete Step 1 environment setup this week.
2. Deliver a minimal prototype (Steps 2–5) for review.
3. Coordinate with Hive Coordinator / Privacy Guardian agents for compliance checks before any merge.
4. Comment on this issue with progress, blockers, or questions.

**References (public as of Dec 2026):**
- Xcode 27 agentic coding + MCP/ACP (Apple WWDC 2026 materials)
- Foundation Models framework (on-device + vision)
- BackgroundTasks + BGContinuedProcessingTask docs
- Grok Bot public descriptions (persistent cloud computer, routines, multi-agent)
- DurableAgents, Argent, Swift Agent Skills repos

This document contains everything needed to begin. James and Robbie remain co-final authorities; no autonomous merges without approval.

Move as one. For the people.