# Ember service and data boundaries

## Website assistant — isolated service

The website assistant is implemented as a dedicated Node.js service under `Ember/service/`. It serves only the public website chat endpoint and loads reviewed public knowledge from `Ember/knowledge/`.

- Provider credentials remain server-side.
- The website receives only the public service URL.
- Requests are bounded by message size, history length, origin allowlist, and an in-memory rate limit.
- Visitor conversations are not persisted by Ember; the browser keeps short-lived context in memory and provider requests set `store: false`.
- Deployment is separate from GitHub Pages and from all mobile application services.

## App integration — not authorized

Mobile integration is out of scope. Do not add Ember SDKs, endpoints, permissions, database tables, build dependencies, or app-side code.

Any later app integration must be separately planned and approved, with explicit data contracts and access scopes. Default to no access to app data.

## Data separation rules

- Ember-owned data belongs under an independently managed Ember service/storage boundary.
- Do not copy app data into Ember.
- Do not point Ember at existing app databases.
- Do not reuse app credentials or secrets.
- Do not commit secrets, personal data, conversation exports, or production logs.
- Define consent, retention, deletion, encryption, and access controls before adding any persistent visitor storage.
- Keep development, staging, and production resources separate.

## Deployment

The backend is designed for a separate Render web service with root directory `Ember/service`. It requires `OPENAI_API_KEY` and an exact `EMBER_ALLOWED_ORIGINS` allowlist in the hosting environment. No model provider key or visitor-data store is committed to the repository.
