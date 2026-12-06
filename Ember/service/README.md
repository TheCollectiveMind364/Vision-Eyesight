# Ember website AI service

Independent Node.js service for the public website. It does not import app code or connect to app databases.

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
- `EMBER_ALLOWED_ORIGINS`: exact public website origin, e.g. `https://your-site.example` (comma-separated if needed).
- `EMBER_MODEL`: optional; defaults to `gpt-4.1-mini`.

After deployment, set `EMBER_API_URL` in `website/ember-chat-config.js` to the service base URL, ending without a slash.

## Privacy and security

- No conversation database, analytics, or persistent chat history.
- Browser keeps only the current tab's recent context in memory.
- Provider requests set `store: false`.
- API key stays on the server.
- Request size, message length, history length, CORS origin, and per-IP request rate are bounded.
- In-memory rate limits reset on service restart and are not a substitute for an edge/WAF limit at scale.
- Only approved public knowledge is loaded from `Ember/knowledge/COLLECTIVE_PUBLIC.md`.
- Never add app credentials, app data, private records, or user exports.
