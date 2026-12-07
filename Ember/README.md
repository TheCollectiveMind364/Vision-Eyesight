# Ember — The Collective AI

Ember is the dedicated AI identity and future assistant build for The Collective.

## Repository boundaries

- `website/` contains the public website and its current, static Ember introduction.
- `Ember/` contains Ember's independent AI design, specifications, prompts, and future service implementation.
- Existing Android, iOS, and other application source/data remain separate and are not modified by this work.
- Ember must not read, write, import, migrate, or share application databases or user records until a separately reviewed integration plan is approved.

## Current phase

This folder contains Ember's independent foundation, behavior contract, approved public knowledge, and isolated website-service implementation. The service is not considered production-ready until deployment configuration, privacy disclosures, operational monitoring, and end-to-end tests are verified. It contains no app database connections or committed production credentials.

The website includes Ember's visual introduction and a chat interface. The chat backend is a separate service scaffold; it only becomes conversational when a service URL and server-side provider credentials are configured. Do not describe it as live until the endpoint is deployed and tested.

## Planned structure

- `persona/` — identity, voice, behavior, and system-instruction drafts.
- Current canonical visual asset: `website/ember.svg` (existing illustrated design; use consistently until a replacement is explicitly approved).
- **Update, December 7, 2026:** James merged pull request #52. The website portraits, chat launcher, and chat header now use `website/ember-3d.jpg`. The SVG line above is the earlier rule and stays. The SVG file stays. See `Ember/persona/IDENTITY.md`.
- `knowledge/` — approved public Collective information only; no private app records.
- `architecture/` — service boundaries, security, and future integration design.
- `config/` — safe example configuration; secrets must be supplied through deployment secrets, never committed.
- `data/` — reserved for future Ember-owned data only. Keep empty of personal data until retention, consent, and security rules are approved.

## Non-negotiable boundary

Ember is a guide, not an authority over people. It must be honest about uncertainty, respect privacy, avoid pretending to take actions it has not taken, and hand off high-stakes matters to qualified humans.

Any future connection to an app requires an explicit architecture review, scoped credentials, data minimization, tests, and approval before implementation.
