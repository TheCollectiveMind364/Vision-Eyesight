# Ember website AI service

Independent Node.js service for the public website. It does not import app code or connect to app databases.

## Shared Collective rules

At startup, Ember loads the same authoritative contributor documents used by the other Collective AI contributors:
- `AGENTS.md` — shared rules, human authority, preservation, Git discipline, architecture and safety.
- `docs/AI_COLLABORATION_WORKFLOW.md` — multi-AI and human coordination.
- `docs/PRESERVATION_AND_CHANGE_POLICY.md` — no-deletion default and approval requirements.
- `docs/PROJECT_INDEX.md` — project boundaries and maturity context.

It also loads Ember's identity, public Collective knowledge, and scientific/engineering playbook. These repository documents are passed into the model instructions at runtime; Ember is not given a separate or weaker governance policy.

## Local run

Requires Node.js 20+ and an OpenAI API key supplied through the environment.

```sh
cd Ember/service
OPENAI_API_KEY=your_key_here EMBER_ALLOWED_ORIGINS=http://localhost:8000 npm start
```

Serve the `website/` folder locally on the matching origin, then open the Ember chat control.

## Render deployment

Create a new Web Service from this repository using `Ember/service` as the root directory. Runtime: Node. Build command: `npm install`. Start command: `npm start`. Health check: `/health`.

Set these environment variables in the hosting dashboard:
- `OPENAI_API_KEY`: secret API key (never commit it).
- `EMBER_ALLOWED_ORIGINS`: exact public website origin (comma-separated if needed).
- `EMBER_MODEL`: optional; defaults to `gpt-4.1-mini`.

After deployment, set `EMBER_API_URL` in `website/ember-chat-config.js` to the service base URL, ending without a slash.

## Privacy and security

- No conversation database, analytics, or persistent chat history.
- Browser keeps only the current tab's recent context in memory.
- Provider requests set `store: false`.
- API key stays on the server.
- Request size, message length, history length, CORS origin, and per-IP request rate are bounded.
- In-memory rate limits reset on service restart and are not a substitute for an edge/WAF limit at scale.
- Only approved public knowledge and the shared Collective governance documents are loaded.
- Never add app credentials, app data, private records, or user exports.


## Public endpoint hardening note

The in-process per-source rate-limit table is swept for expired entries and capped at 10,000 keys to prevent unbounded memory growth from many distinct source addresses. Request body limits are enforced by UTF-8 byte length, not JavaScript character count. These are defense-in-depth controls only; use hosting-level rate limiting/WAF controls before substantial public traffic. The in-memory rate limiter resets on restart and is not a distributed quota.


## Render Blueprint deployment

The root-level `render.yaml` now includes this service as `ember-website-ai` on Render's **Free** plan, separate from the Hive service. Sync the existing Render Blueprint to create it; do not change the Hive service or upgrade plans.

Before enabling public chat, configure these values in the Render service dashboard (never in Git):
- `OPENAI_API_KEY`: the owner's provider API key, stored as a secret.
- `EMBER_ALLOWED_ORIGINS`: the exact public website origin, initially `https://vision-eyesight.vercel.app`. Add any separately approved production website origin as needed; do not use a wildcard.
- `EMBER_MODEL`: keep the model configured by the repository until its compatibility has been reviewed.

After Render reports the service healthy at `/health`, copy its HTTPS service URL into `website/ember-chat-config.js` as `window.EMBER_API_URL`. That public file may contain only the service URL, never the provider key. Test CORS, the no-key 503 response, rate limits, and one real chat request before enabling it for visitors. A successful health check alone does not mean AI chat is configured.


### Why the Render service uses the repository root

The service intentionally does **not** set `rootDir: Ember/service`. Its startup loads approved persona and knowledge files from sibling directories (`Ember/persona`, `Ember/knowledge`) and shared policy documents from the repository root and `docs/`. Render does not make files outside a configured root directory available at build/runtime, so the blueprint keeps the repository root as its working tree and uses `npm --prefix Ember/service` for install/start. A build filter limits redeploys to the service and its approved prompt/knowledge inputs. See [Render's monorepo root-directory guidance](https://render.com/docs/monorepo-support).


### Free-plan availability and shared usage

The Free plan is for staging/prototype use, not a reliable always-on public assistant. Render spins a Free web service down after 15 minutes without inbound traffic; its next request can take about a minute to wake it. Free web services share the workspace's 750 monthly instance hours. The existing Hive free service and this new Ember free service draw from that same allowance, so do not add keep-alive pings. If the workspace exhausts the included hours, Render suspends Free web services until the next month. Check the Render usage dashboard before syncing the second service and do not upgrade compute automatically. See [Render Free instance limits](https://render.com/docs/free).
