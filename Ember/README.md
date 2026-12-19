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


## Canonical visual identity — December 16, 2026

The owner has designated the saved full-body reference **Ember** as the one immutable appearance for every Collective website and application (Android, iOS, and future apps). Do not change her face, hair, eyes, outfit, body proportions, colors, pose details, or overall style. Do not generate a substitute or a variant. Only proportional crops/resizing for UI slots are allowed.

The approved original is saved in the user's reference-image library as **Ember** (reference ID `AccountUserId_7ebe781f696c819184ffdd1be7a8b304~refimage_a1377c2d08508191b3d07347cc111257`; source library file ID `libfile_e1664a2618888191b095a41cf8cc8d18`). The planned shared repository master path is `assets/brand/ember/ember-master.jpg`. The original binary still needs to be committed there before all platform UI can be switched. Older SVG and 3D portrait files are legacy assets, not alternate canonical identities.
