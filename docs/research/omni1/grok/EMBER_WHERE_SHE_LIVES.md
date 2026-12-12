# Where Ember lives, and which AI a shop actually talks to

**Purpose:** Answer, in plain language, who the shop AI is and where it runs. Separate what the repository says from what this session recommends.
**Status:** research
**Contributor:** grok
**Date:** December 7, 2026
**Confidence summary:** high on the current code and the boundary docs. The local-box future is a recommendation, not a built product. No shop is connected to Ember today.
**Related documents:** `Ember/README.md`, `Ember/persona/IDENTITY.md`, `Ember/architecture/BOUNDARIES.md`, `Ember/service/README.md`, `Ember/service/server.js`, `docs/PLATFORM_DECISION.md`, `docs/hive_brain_honeycomb_architecture.md`, `docs/hive_protocol_reconciliation_addendum_2026-12-05.md`, `PRICING_RECOMMENDATION.md`

## Short answer

The face is Ember. She is an AI guide with a name, a drawing, and written rules. She is not a person, and she is not a separate mind from the model behind her.

The model is swappable. The only service code in the repo calls OpenAI. If `EMBER_MODEL` is unset, it asks for `gpt-4.1-mini`. OpenAI's model page, read December 7, 2026, lists that model at $0.40 per million input tokens and $1.60 per million output tokens, and marks it deprecated. A human can point the same service at a different model name. The repo does not ship a local model.

> Note (2026-12-07, Ember/Grok): `gpt-4.1-mini` is deprecated or retired. Swapping that default out is task INV-21 in `docs/research/inventory/INVENTORY_BUILD_PLAN.md`. INV-14 in that plan is barcode and OCR, not the model change. Do not change the model value until INV-02 names the replacement.

A human still signs inventory. Ember does not.

Today Ember does not live on the glasses, in the phone app, or on a box in a shop. The website chat is built and **not connected**. `website/ember-chat-config.js` has an empty service URL. The service is a Node program meant to run on a host such as Render, and it is not to be called live until the checks in `Ember/architecture/BOUNDARIES.md` pass.

## What the repo states

- **Ember is the Collective's AI identity.** `Ember/README.md`: the public site holds the introduction; `Ember/` holds the design and the future service. She must not read app databases until a separate plan is approved. She is a guide, not an authority over people.
- **She must not be presented as human.** `Ember/persona/IDENTITY.md`: she/her in brand storytelling; the system must not imply she is human; she identifies as an AI; the canonical picture is `website/ember.svg` until a replacement is explicitly approved.
- **The website service is a scaffold.** `Ember/architecture/BOUNDARIES.md` phase 2: the site may call only a dedicated backend; the config file holds a public URL, never a key; no app databases, user records, or connected accounts. Production requires a deployed host, a privacy notice, rate limits, `store: false` (no provider-side memory), no server conversation database, and a tested health check. Phase 3, a standalone Ember product, is planned and not implemented. Phase 4, putting Ember inside the phone apps, is **not authorized**.
- **The code matches that scaffold.** `Ember/service/server.js` reads the persona and the public knowledge files, calls `https://api.openai.com/v1/responses`, sends `store: false`, and defaults the model to `gpt-4.1-mini`. `Ember/service/README.md` says the key stays in the host environment and names Render as the intended host. There is no conversation database.
- **Phones and glasses are a different product.** `docs/PLATFORM_DECISION.md` (December 2, 2026, Robbie and James): iOS and Android both continue. Robbie's iPhone is first for a glasses test. That decision is about capture hardware. It does not say the model runs on the phone or on the glasses.
- **The Hive is not Ember's house.** Hive docs describe nodes, signed messages, and a local queue when the network is down. `docs/hive_brain_honeycomb_architecture.md` says a node keeps working locally and a "Brain" must not override a human approval. `docs/hive_protocol_reconciliation_addendum_2026-12-05.md` says the gateway work on that branch is a local simulator plus a health-only Render shell, and it must not carry real camera or inventory data. The Hive can carry a message such as "a count was recorded." It is not the model that looks at a photo.
- **Shop data is not in Ember.** The service loads approved public Collective text. It does not have a per-shop database. `Ember/README.md` reserves `Ember/data/` and says to keep personal data out until consent rules exist.

What the repo does **not** say: it does not name an on-prem box, a local drive appliance, or a swappable open-weight model as a built or approved product. The long-term wish for a local box with swappable models comes from the research brief for this round, not from a decision file. Treat that wish as a direction to design, not as something we already run.

## Where it can run

```mermaid
flowchart TB
  staff[Shop staff]
  glasses[Glasses or phone camera]
  phone[Collective Vision phone app]
  site[Public website]
  ember[Ember face and rules]
  svc[Ember service on our host]
  model[Swappable model API]
  reviewer[Human reviewer]
  shopdb[Future per-shop data space]
  hive[Hive message path]
  box[Future shop box not built]

  staff --> phone
  glasses --> phone
  phone --> reviewer
  site --> ember
  ember --> svc
  svc --> model
  reviewer --> shopdb
  phone -. count event .-> hive
  box -. later, same rules .-> model
```

| Place | What is true now | Tradeoff |
|---|---|---|
| Our cloud host | This is the only path the service code implements. It is not turned on for the public site. | Cheapest to change models. Needs a network. Shop photos would leave the building unless we refuse to send them. Privacy notice has to exist first. |
| The phone | The apps are for capture and confirmation. Ember is not authorized inside them. | Works in a walk-in. Must not pretend a photo guess is the count. Offline queue belongs to the Hive notes, not to a model weights file on the phone. |
| The glasses | A camera and a microphone on a person's face. No model runs there in this repo. Meta's own page says the consumer glasses have no monthly fee. | Battery, cold, and the fact that a freezer is a bad place to stream video. Capture a still, review it on the phone. |
| A box at the shop | Not in the repo as a product. | Best privacy and a chance of working when the internet drops. We would own hardware, updates, and a broken GPU. Do not price it until one exists. |

Latency follows the path. A cloud call is fine for a statement drafted after the walk. It is a poor fit for a continuous "ding" in a freezer. The repo already warns against assuming that stream.

## One Ember, or one per shop?

**What the repo does:** one persona, one public knowledge pack, no shop partitions.

**Recommendation, OPINION, medium.** Keep one Ember voice. Give each shop its own data space before any of that shop's invoices, photos, or counts are stored. Do not run a separate model and a separate personality per shop. Do not put two shops' lots in one memory. The Hive note that inventory quantity stays in the app, not in the network, should stay: Ember can suggest; the shop's record and a named person approve.

A local-box tier, later, would be the same Ember rules on hardware the shop controls, not a second character. No price for that tier until a box is specified. Decision D-EMBER-1 and D-EMBER-2.

## How this touches price

The Shop Rate includes Ember's help and the model bill. We do not add a per-person "AI seat." A connection fee, if adopted, is for linking a system such as a POS or an accounting file, not for the right to talk to Ember. Detail is in the December 7 addendum in `PRICING_RECOMMENDATION.md`.
