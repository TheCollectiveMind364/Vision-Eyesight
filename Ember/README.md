# Ember — The Collective AI

Ember is the dedicated AI identity and future assistant build for The Collective.

## Repository boundaries

- `website/` contains the public website and its current, static Ember introduction.
- `Ember/` contains Ember's independent AI design, specifications, prompts, and future service implementation.
- Existing Android, iOS, and other application source/data remain separate and are not modified by this work.
- Ember must not read, write, import, migrate, or share application databases or user records until a separately reviewed integration plan is approved.

## Current phase

This folder establishes the independent foundation and design contract. It is not yet a running AI service and does not contain production credentials, user data, or app database connections.

The website only displays Ember's identity and introduction. It does not send visitor messages to an AI provider.

## Planned structure

- `persona/` — identity, voice, behavior, and system-instruction drafts.
- `knowledge/` — approved public Collective information only; no private app records.
- `architecture/` — service boundaries, security, and future integration design.
- `config/` — safe example configuration; secrets must be supplied through deployment secrets, never committed.
- `data/` — reserved for future Ember-owned data only. Keep empty of personal data until retention, consent, and security rules are approved.

## Non-negotiable boundary

Ember is a guide, not an authority over people. It must be honest about uncertainty, respect privacy, avoid pretending to take actions it has not taken, and hand off high-stakes matters to qualified humans.

Any future connection to an app requires an explicit architecture review, scoped credentials, data minimization, tests, and approval before implementation.
