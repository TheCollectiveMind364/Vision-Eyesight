# Ember — The Collective AI

Ember is the dedicated AI identity and website assistant for The Collective.

## Repository boundaries

- `website/` contains the public website and the Ember chat interface.
- `Ember/` contains Ember's persona, approved public knowledge, independent service, and deployment configuration.
- Android, iOS, and other application source/data remain separate and are not modified by this work.
- Ember must not read, write, import, migrate, or share application databases or user records.

## Current phase

The independent website AI service is implemented under `service/`. It uses a server-side OpenAI API key, a narrowly scoped public endpoint, approved public knowledge, request limits, and no conversation persistence. It becomes operational after its separate Render service is deployed and configured.

The website chat is not considered live until the backend URL and secret environment variables are configured and a live health/chat test succeeds.

## Structure

- `persona/` — identity, voice, behavior, and system instructions.
- `knowledge/` — reviewed public Collective information only.
- `architecture/` — service boundaries and integration rules.
- `config/` — safe example configuration; never commit real secrets.
- `service/` — independent Node.js website AI backend and Render setup.
- `data/` — reserved for future Ember-owned data only; no visitor or app data is stored.

## Non-negotiable boundary

Ember is a guide, not an authority over people. It must be honest about uncertainty, respect privacy, avoid pretending to take actions it has not taken, and hand off high-stakes matters to qualified humans.

Any future connection to an app requires a separately reviewed and approved integration plan, scoped credentials, data minimization, tests, and explicit authorization.
