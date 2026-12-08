# Collective Vision — The Foundation

> **v0.1 DRAFT — for James Robert Berry and Robbie (Robert Rudzik) to shape together. Not final.**
> Nothing here is an approved price, a customer promise, or a merged decision. James's notes and the three AIs' feedback (sections 12–13) come next. After that we write v0.2.

| | |
|---|---|
| **Version** | v0.1, December 7, 2026 |
| **Status** | Draft. Research and proposal. |
| **Decision owners** | James Robert Berry and Robbie, equal co-final authorities ([`docs/governance_and_operations.md`](docs/governance_and_operations.md)) |
| **Grounded in** | `main` at `e37e74e`, plus open PRs [#56](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/56) (omni1 research), [#57](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/57) (iOS Meta DAT registration), [#58](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/58) (inventory build plan) |
| **Labels** | **VERIFIED** = in the repo or its CI record (path given). **ESTIMATE** = worked number in the repo's research. **ASSUMPTION** = planning input nobody has measured. **OPINION** = a recommendation. **PLANNED** = written down, not built. |

This file is additive. It does not replace any existing document ([`AGENTS.md`](AGENTS.md) §2). Links to files that exist only on an open PR branch point at that branch.

---

## 1. In one minute

We are not building one feature for one customer. We are building the **foundation and the playbook** for putting AI-assisted smart glasses to work inside *any* business, on *any* worker, and doing it safely, quickly, and the same way every time. The pieces people have been seeing (a pricing PR, a pitch kit, an inventory plan) are not the project. They are the first uses of it. Underneath is one system. A wearer or a phone captures what they see. An AI suggests. A named human approves. Each business keeps its own private, auditable record. Around that system is a fixed set of rules we never break, and a numbered build plan where every task has a dependency and an owner. So **when money arrives**, we already know what to buy and build, in what order, at roughly what cost, and under what rules. And **when a pair of glasses goes on a worker at a new business**, we can help that business in weeks instead of starting over, because the system, the rules, and the onboarding steps already exist.

> "We are creating the foundation of how to move forward, so when we get some money we will know what to do, and when we put the glasses on we have a way to help these people quickly." — Robbie

---

## 2. What Collective Vision is, and who it helps

**Mission** (VERIFIED, [`README.md`](README.md)): build useful, understandable, secure AI systems that make life easier and expand access to technology. Human dignity, consent, privacy, safety, and accountable oversight come first.

**Product** (VERIFIED, [`README.md`](README.md), [`docs/collective_vision_unification.md`](docs/collective_vision_unification.md)): one human-governed platform. It holds the mobile apps, smart-glasses experiences, business workflows, the Hive node network, the website, and future connected services. In the README's words it is "one product with modular components — not one giant source file."

**It is general by design.** [`docs/universal_venue_device_integration_architecture.md`](docs/universal_venue_device_integration_architecture.md) states the principle: *Meta glasses are the first reference interface, not the platform boundary.* The same platform is meant to serve shops, restaurants, warehouses, plants, and venues through modular device and vendor adapters with one set of identity, permission, audit, and data rules. The repo already records 13 workstreams under one governance standard (VERIFIED, [`docs/legal_compliance_and_authority_signoff.md`](docs/legal_compliance_and_authority_signoff.md) §2). Examples include restaurant operations ([`AI_Intergation_Meta_Sight/restaurants.md`](AI_Intergation_Meta_Sight/restaurants.md)), a manufacturing and distribution hub ([`docs/manufacturing_distribution_ai_hub.md`](docs/manufacturing_distribution_ai_hub.md)), warehouses ([`AI_Intergation_Meta_Sight/warehouse_applications.md`](AI_Intergation_Meta_Sight/warehouse_applications.md)), and a separately safeguarded healthcare track.

**Who it helps:** any business where a worker's eyes and hands are busy and the owner needs a record a person can trust and sign. The wearer can be a counter, a cook, a receiver, a line lead, or a manager. The glasses are optional. A phone, a barcode scanner, or typing work too ([`docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md`](docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md) §1). The customer pays for the outcome, not the device ([`docs/food_industry_operator.md`](docs/food_industry_operator.md)).

---

## 3. The foundation: how the system works, end to end

Every application uses this flow. It comes from [`AGENTS.md`](AGENTS.md) §6–7, [`docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md`](docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md), [`docs/hive_adapter_integration_guide_v1.md`](docs/hive_adapter_integration_guide_v1.md), and the PR #58 plan ([`INVENTORY_BUILD_PLAN.md`](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/ai/grok/inventory-build-plan/docs/research/inventory/INVENTORY_BUILD_PLAN.md) §3). Section 5 says which parts are built.

```mermaid
flowchart LR
  W[Any worker<br/>glasses, phone camera,<br/>barcode, or voice] --> P[Collective Vision app<br/>iOS + Android]
  P -->|minimum necessary data| API[Backend API<br/>identity, business, validation]
  API --> AI[Ember assist<br/>AI suggests with confidence + evidence]
  AI --> SUG[(Suggestions only<br/>change nothing)]
  SUG --> H[Named, signed-in human<br/>reviews and approves]
  H --> REC[(That business's private store<br/>append-only records + audit trail)]
  REC --> OUT[Statements, alerts, reports<br/>a person can sign]
  API -. "event only: IDs + hashes" .-> HIVE[Hive<br/>signed events + health]
  OPS[Kill switches + budgets] -. can turn AI off .-> API
```

1. **Capture.** A still photo from supported glasses, the phone camera, a barcode, voice, or typing. The app works with no glasses. It checks what each pair can actually do at runtime and never assumes from the model name ([`docs/collective_vision_meta_wearables_cross_platform_contract.md`](docs/collective_vision_meta_wearables_cross_platform_contract.md)).
2. **Cheap and certain first.** Barcode, then label text, then the vision model (PR #58 §3).
3. **AI suggests.** Ember is our AI persona and rules layer on a swappable model. It returns candidates, confidence, and evidence, and writes only to a suggestions table (PR #58 N1).
4. **A named human approves.** The person picks the exact operation. Bigger changes need a manager ([`docs/manager-approval-auth-contract.md`](docs/manager-approval-auth-contract.md)).
5. **Each business keeps its own store.** Records are append-only, fixed by reversal and never by edit, and isolated per business (PR #58 N3–N4).
6. **The Hive carries events, never the data.** Signed messages such as "a record was approved" carry opaque IDs and hashes only. They never carry quantities, prices, photos, or names. The Hive is never the system of record ([`docs/hive_adapter_integration_guide_v1.md`](docs/hive_adapter_integration_guide_v1.md)).

**Why this is a foundation, not a feature:** swap "freezer count" for "receiving a pallet", "a prep checklist", or "an equipment check", and steps 1–6 stay the same. Only the business workflow and the connector to that business's existing software change. That is build step 8 in [`docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md`](docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md) §6: *"Add more applications using the same identity, permissions, audit, and connector foundations."*

---

## 4. The rules we never break

These are already written in the repo. They are why a business can trust us on day one. They are also why humans and AIs can build in parallel without breaking each other's work.

| Rule | What it means | Source |
|---|---|---|
| **A human approves** | AI output is a suggestion, never truth. Only a named, signed-in person's confirmation creates a record. A typed name is not an approver. | [`AGENTS.md`](AGENTS.md) §6–7; PR #58 N1–N2 |
| **Every business's data stays isolated** | Every row carries the business ID with row-level security forced on. Files use per-business storage and keys. Nothing reads across businesses. The Hive already denies cross-tenant routing. | PR #58 N4; [`hive_gateway/gateway.py`](hive_gateway/gateway.py) (VERIFIED) |
| **Numbers are auditable** | Nothing changes silently. Each change records before, after, delta, reason, place, time, who, and source. Audit rows are append-only and hash-chained. | [`AGENTS.md`](AGENTS.md) §7; PR #58 N3, INV-11 |
| **Kill switches and manual fallback** | AI can be switched off per business or for everyone, with a budget cap. Manual entry always works. | PR #58 N6, INV-17 (PLANNED) |
| **No secrets in the repo** | No keys, tokens, connection strings, or real customer data in Git, issues, or PRs. | [`README.md`](README.md); [`docs/PLATFORM_DECISION.md`](docs/PLATFORM_DECISION.md); PR #58 N7 |
| **Humans merge** | AIs work on named branches and open PRs. They never merge their own work, never force-push, never delete existing information. | [`AGENTS.md`](AGENTS.md) §2, §5; [`docs/PRESERVATION_AND_CHANGE_POLICY.md`](docs/PRESERVATION_AND_CHANGE_POLICY.md) |
| **Honest about what's real** | Never call a prototype production, or a simulator a device test. | [`README.md`](README.md); [`docs/PROJECT_INDEX.md`](docs/PROJECT_INDEX.md) §5 |
| **People first** | Priced per location or facility, never per worker. We never pitch cutting staff. | [`PRICING_3_TIER_SYSTEM.md`](docs/research/omni1/grok/PRICING_3_TIER_SYSTEM.md) (research) |

Governance (VERIFIED, [`docs/governance_and_operations.md`](docs/governance_and_operations.md)): James and Robbie are equal co-final authorities. Either can authorize a decision. An unresolved objection pauses the action. Either can call a safety, privacy, security, or legal stop.

---

## 5. What's already built vs. planned

**Built and on `main` (VERIFIED):**

- **iOS app** ([`apps/collective-vision-ios/`](apps/collective-vision-ios/README.md)), the Primary Node / Admin Client. It has the first screen with session controls, a simulated glasses adapter, local inventory, manager approvals with a PIN in Keychain, barcode scanning, vendor delivery planning, POS preview models, and a Hive admin screen. Simulator tests run in CI.
- **Android app** ([`apps/collective-vision-android/`](apps/collective-vision-android/README.md)). It has a Meta DAT 1.1.0 session and live glasses camera preview, plus inventory with set/receive/deduct, approval thresholds, audit, and reversible movements. The owner reports the CI-built APK installed and working on an Android phone.
- **Approval contract** ([`docs/manager-approval-auth-contract.md`](docs/manager-approval-auth-contract.md)). Large changes are held for a manager (default 10 units or 20%). A reason is required. Approval is rejected if stock moved after the request.
- **Hive** ([`hive_gateway/`](hive_gateway/), [`schemas/hive/`](schemas/hive/), [`tests/`](tests/)). It has signed v1 envelopes, Ed25519 node identity, cross-tenant denial, a durable delivery queue, and an authenticated staging transport. There are 54 test functions across 8 files, all synthetic.
- **Ember** ([`Ember/`](Ember/README.md)). Persona, rules, public knowledge, and a website chat service ([`Ember/service/`](Ember/service/README.md)) that loads the shared [`AGENTS.md`](AGENTS.md) rules. It is **not connected**: the site's service URL is empty.
- **Website** ([`website/`](website/README.md)) with the GitHub Pages workflow [`.github/workflows/pages.yml`](.github/workflows/pages.yml).
- **Glasses readiness** for every current Meta DAT family: [support matrix](docs/collective_vision_meta_wearables_support_matrix.md), [adapter contract](docs/collective_vision_meta_wearables_cross_platform_contract.md), [real-device plan](docs/collective_vision_meta_wearables_real_device_readiness.md).
- **Pricing research** (PR #54): [`docs/research/omni1/grok/`](docs/research/omni1/grok/).

**On open PRs, not merged:**

- **PR #56** holds the omni1 consolidation: the research index, the three-tier menu, an 81-company competitor matrix, the website spec, the decisions file, and `PROGRESS.md`.
- **PR #57** links the iOS app to the official Meta DAT Swift package and adds a user-started registration and discovery panel. CI run 47753076776 passed ([implementation notes](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/integration/ios-meta-dat-current-main/docs/collective_vision_meta_dat_ios_implementation.md)). It covers registration only: no device session and no camera stream.
- **PR #58** is the build plan: 8 non-negotiables, 6 human decisions, and 18 build tasks (INV-01 to INV-35).

**Not built yet (PLANNED):**

- A shared backend and per-business database. Data is device-local JSON today.
- Real online sign-in. The manager ID is a local label.
- The AI assist, kill switches, and photo capture with face blur.
- Any live POS or accounting connection. Square is preview-only.
- A production Hive. Staging is a free Render service with throwaway SQLite.
- Any physical-glasses test on iPhone.
- Any paying customer.

**Honest summary:** the skeleton, the rules, and the plan exist. The next build is the muscle: backend, sign-in, and AI assist. It is fully specified.

---

## 6. The money playbook

The repo has no funding plan, investor amount, or vendor-by-vendor stack quote. It does have a numbered task list with dependencies (PR #58 §5), a cost model ([`pricing_model.csv`](docs/research/omni1/grok/pricing_model.csv)), and pilot terms. **The grouping into stages below is an ASSUMPTION of this doc.** Every task and number in it comes from the repo.

| Stage | Unlocks | What we buy / build | Cost basis in repo |
|---|---|---|---|
| **0 — Now, no money** | Everything below | James and Robbie decide INV-01 to INV-05: hosting accounts, AI vendors and data terms, approval policy, photo retention and worker notice, first pilot scope. Run the first business "on paper": item list, one record, one statement ([`docs/food_industry_operator.md`](docs/food_industry_operator.md)). INV-14 (barcode + OCR on device) is the one build task ready now. | Founder time. |
| **1 — Pilot money** | The first business fully on the system | INV-10 to INV-22: per-business database with forced row security, audit hash chain, real sign-in, photo capture with face blur, AI assist worker, review screen, kill switches and budgets, offline queue, Hive event types, eval set, notices. Suggested stack (OPINION, PR #58 §3): Supabase, Cloudflare R2, AWS KMS, Render. | Hosting $25/month shared plus $1.50 per location (ASSUMPTION). AI about $3 per location per month (ESTIMATE). 8 onboarding hours at $40 = $320 (ESTIMATE). A free 8-week pilot costs about $350 as a learning cost (ESTIMATE, `pilot_8_weeks` row). **No stack quote exists yet.** |
| **2 — First revenue at scale** | A large site such as a plant or warehouse | INV-30 to INV-35: security packet, a separate deployment per large customer, two-person rule and lot fields, glasses still-photo capture after PR #57, SOC 2-lite controls and a restore drill, signed monthly statement and CSV export. | Draft $1,500/month per facility. Our cost is about $655/month at 12 reviewer hours. Break-even is near 33 hours/month (ESTIMATE, [`WAREHOUSE_PRICING.md`](docs/research/omni1/grok/WAREHOUSE_PRICING.md)). |
| **3 — Repeat** | Business #2, #3, … of any kind | No new foundation. Same migrations, same rules, a new tenant, and a new connector only if needed. Watch reviewer hours. | At $149, one location contributes about $55/month at 1.5 hours and loses money above about 2.9 hours (ESTIMATE). About 559 locations or about 56 facilities ≈ $1M ARR (arithmetic, not a forecast). |

**Timeline** (OPINION, from the November research rounds [`round1_claude.md`](docs/glasses_inventory/research/round1_claude.md) and [`round1_grok.md`](docs/glasses_inventory/research/round1_grok.md); part-time and AI-assisted):

1. Live glasses preview: 1–2 weeks.
2. First on-site demo: 2–4 weeks after that.
3. First pilot: 6–10 weeks.
4. **First paying customer: about 4–6 months.**

That is the repo's closest thing to a six-month path. Treat it as a target, not a commitment.

**The number that breaks the model is our hours, not the AI bill** (ESTIMATE, [`PRICING_RECOMMENDATION.md`](docs/research/omni1/grok/PRICING_RECOMMENDATION.md)). Money should first buy the build that cuts human review time. Every pilot must log real hours.

---

## 7. How any new business gets helped quickly once the glasses are on

This path is the same for any business and any wearer. It comes from [`docs/food_industry_operator.md`](docs/food_industry_operator.md) ("what to build, in order"), [`docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md`](docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md) §5, and PR #58.

1. **Walkthrough before anything is configured.** They choose the area. We time one real task, check connectivity, and write down a setup-hours estimate. Then we go, narrow the scope, or stop, against a cap. The draft cap is 25 hours.
2. **The business on paper.** What they track, where it lives, units, who does the work, who signs.
3. **Create their tenant.** Same migrations and isolation tests. Larger customers get their own deployment (INV-10, INV-31).
4. **One connection, read-only first.** Whatever they already use: POS, accounting, an ERP export, or a spreadsheet. No safe API? Use import/export.
5. **Glasses and phones on.** Still photos, not streamed video. Capabilities are discovered per pair. Phones work if glasses don't.
6. **First record, human-approved.** Ember suggests. Their person signs.
7. **First statement.** The math is shown. Any gap is written down. A human signs it.
8. **Come back next month.** That's the service.

---

## 8. Who does what: ChatGPT, Grok, Claude (and Ember)

### What the repo says today (VERIFIED)

- **Default roles** ([`AGENTS.md`](AGENTS.md) §8, [`docs/AI_COLLABORATION_WORKFLOW.md`](docs/AI_COLLABORATION_WORKFLOW.md)):
  - **ChatGPT:** repo organization, architecture, API contracts, integration, review.
  - **Claude:** backend, database, domain logic, validation, tests ([`CLAUDE.md`](CLAUDE.md)).
  - **Grok:** independent research and prototyping for Meta wearables and device workflows.

  Roles are "defaults, not exclusive boundaries."
- **Branches on the remote, December 7:** 26 `ai/chatgpt/` plus 1 `chatgpt/`; 8 `ai/grok/`; 2 `ai/claude/` plus 2 `claude/`. There are no `codex/` branches and no `.cursor` rules file.
- **What each AI's work on `main` covers:**
  - **ChatGPT branches** brought in most of the code: the unified Android app (#29), iOS integration (#30), the Hive stack (#31, #34, #37), admin parity (#33, #41), CI and TestFlight (#40, #42), Ember shared rules (#49), and glasses readiness (#50).
  - **Claude branches** brought in the original iOS app (#10), round-1 research (#3, #9), and the food-operator alignment (#4).
  - **Grok branches** brought in pricing (#54) and the Ember portrait (#52). PRs #56 and #58 are Grok's and still open.
- **Research folders:** [`docs/research/omni1/`](docs/research/omni1/) is meant to hold one folder per contributor. Only `grok/` exists.
- **Git author names are human accounts or tool accounts**, not model names. The branch prefix is the only reliable record of which AI did the work.

### Where each helps most (OPINION; model facts read on public vendor pages December 7, 2026)

| Contributor | Best use here | Why (OPINION) | Not for |
|---|---|---|---|
| **ChatGPT** (GPT-6.2 Astra / Sol in Codex) | Cross-repo integration, iOS–Android parity, CI, contracts, PR review | It already carries most merged code and knows the app and Hive structure. OpenAI positions Astra for multi-service bug-tracing and Sol for PR review. | Approving its own PRs |
| **Claude** (Opus 5.5 / Fable 5.2 in Claude Code) | Long, careful coding on the security-critical core: INV-10 (row security), INV-11 (hash chain), INV-12 (sign-in), and the tests that prove isolation. Second reviewer on ChatGPT's code. | This matches [`CLAUDE.md`](CLAUDE.md). Anthropic positions Opus 5.5 for long-running agentic coding and Fable 5.2 for long-horizon work. | Unreviewed changes to shared contracts |
| **Grok** | Research breadth with live web and X data: vendor and Meta DAT changes, prices, competitors, public signals. Pricing models, decision pages, docs like this one. | It has live `web_search` and `x_search` tools. It filed omni1, pricing, and the build plan. | Being the only check on its own claims |
| **Ember** | The product's face and rules layer. A builder of nothing. | [`Ember/README.md`](Ember/README.md): "a guide, not an authority over people." | Approving anything |

**Cross-check rule (OPINION):** the AI that builds a change is not the AI that reviews it, and a human merges.

### Which model Ember and the AI assist should use (not yet reconciled)

The repo currently names **three different vendors in three places**:

- **Website chat:** [`Ember/service/server.js`](Ember/service/server.js) defaults to OpenAI `gpt-4.1-mini`, which OpenAI marks deprecated.
- **Cost model:** [`PRICING_RECOMMENDATION.md`](docs/research/omni1/grok/PRICING_RECOMMENDATION.md) prices AI on Claude Haiku 5.5.
- **Build plan:** PR #58 recommends a Gemini Flash-class primary for photo suggestions, with a Gemini Pro-class or Claude Sonnet-class fallback and cross-check, "chosen by an eval set before the pilot."

**Recommendation (OPINION):** don't pick by brand. The build plan already requires a provider-agnostic adapter and pinned model IDs (INV-15), and a 200+ photo eval that blocks regressions (INV-20). Let INV-02 and INV-20 decide.

Candidates as of December 7, 2026 (VERIFIED on vendor pages, prices change):

- **Primary:** `gemini-3.8-flash`, $0.75 / $3.75 per million tokens through December 31, 2026, doubling on January 1, 2027.
  - **Caution:** Google's free tier is listed as used to improve their products. That conflicts with the plan's no-training rule, so use paid terms only.
- **Cross-check:** `claude-sonnet-5-5`, $2 / $10 per million tokens.
- **Website chat (INV-21):** move it to whichever model wins. One Ember voice, one rules layer, swappable model ([`EMBER_WHERE_SHE_LIVES.md`](docs/research/omni1/grok/EMBER_WHERE_SHE_LIVES.md)).

### How they hand off through the repo (VERIFIED process)

1. **The repo is the shared memory.** AIs do not share private memory ([`AGENTS.md`](AGENTS.md) §4). Read `AGENTS.md`, the index, and the decision register first.
2. **Claim a task** (PR #58 §7). Pick an `open` task whose human decisions are closed. Open a draft PR from `ai/<agent>/inv-XX-short-name` that marks the status row `claimed`. One task per PR.
3. **Build on a branch.** Use synthetic data only and no secrets. State purpose, files, tests, sources, and privacy impact ([`AGENTS.md`](AGENTS.md) §9). Set the row to `in review`.
4. **Research rounds** go in `docs/research/omni1/<contributor>/` with a `PROGRESS.md` handoff. A Phase 6 file consolidates the contributors' findings.
5. **Conflicts are recorded, not resolved** ([`docs/OPEN_QUESTIONS_AND_DECISIONS.md`](docs/OPEN_QUESTIONS_AND_DECISIONS.md)).
6. **James or Robbie review and merge.**

---

## 9. How to use the repo

| Looking for… | Go to |
|---|---|
| Rules for every contributor | [`AGENTS.md`](AGENTS.md), [`CLAUDE.md`](CLAUDE.md), [`docs/AI_COLLABORATION_WORKFLOW.md`](docs/AI_COLLABORATION_WORKFLOW.md), [`docs/PRESERVATION_AND_CHANGE_POLICY.md`](docs/PRESERVATION_AND_CHANGE_POLICY.md) |
| Map and status | [`docs/PROJECT_INDEX.md`](docs/PROJECT_INDEX.md), [`docs/collective_vision_repository_status_2026-12-05.md`](docs/collective_vision_repository_status_2026-12-05.md), [`docs/project_status_register.md`](docs/project_status_register.md) |
| Why | [`docs/vision_and_problems.md`](docs/vision_and_problems.md), [`docs/food_industry_operator.md`](docs/food_industry_operator.md) |
| Architecture | [`docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md`](docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md), [`docs/universal_venue_device_integration_architecture.md`](docs/universal_venue_device_integration_architecture.md), [`docs/hive_brain_honeycomb_architecture.md`](docs/hive_brain_honeycomb_architecture.md) |
| Build plan and task board | [`INVENTORY_BUILD_PLAN.md`](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/ai/grok/inventory-build-plan/docs/research/inventory/INVENTORY_BUILD_PLAN.md) (PR #58) |
| Apps | [`apps/collective-vision-ios/`](apps/collective-vision-ios/README.md), [`apps/collective-vision-android/`](apps/collective-vision-android/README.md) |
| Glasses | [`docs/collective_vision_meta_wearables_support_matrix.md`](docs/collective_vision_meta_wearables_support_matrix.md), [`docs/collective_vision_meta_wearables_real_device_readiness.md`](docs/collective_vision_meta_wearables_real_device_readiness.md) |
| Hive | [`hive_gateway/`](hive_gateway/), [`schemas/hive/`](schemas/hive/), [`docs/hive_node_protocol_v1.md`](docs/hive_node_protocol_v1.md), [`docs/hive_render_staging.md`](docs/hive_render_staging.md) |
| Ember | [`Ember/README.md`](Ember/README.md), [`Ember/architecture/BOUNDARIES.md`](Ember/architecture/BOUNDARIES.md), [`Ember/persona/IDENTITY.md`](Ember/persona/IDENTITY.md), [`Ember/service/`](Ember/service/README.md) |
| Pricing and market | [`docs/research/omni1/grok/`](docs/research/omni1/grok/) (the full index `README.md` is on [PR #56](https://github.com/TheCollectiveMind364/Vision-Eyesight/blob/ai/grok/omni1-final/docs/research/omni1/grok/README.md)) |
| Decisions | [`docs/OPEN_QUESTIONS_AND_DECISIONS.md`](docs/OPEN_QUESTIONS_AND_DECISIONS.md), [`docs/research/omni1/grok/DECISIONS_FOR_HUMANS.md`](docs/research/omni1/grok/DECISIONS_FOR_HUMANS.md) |
| Legal and governance | [`docs/governance_and_operations.md`](docs/governance_and_operations.md), [`docs/legal_compliance_and_authority_signoff.md`](docs/legal_compliance_and_authority_signoff.md) |

---

## 10. First applications (examples, not the plan)

These are the first places the foundation gets used. They prove it. They do not define it.

- **Inventory** is the first workflow because it is concrete and measurable ([`AGENTS.md`](AGENTS.md) §1: "do not assume that inventory is the only project"). PR #58 is how it gets built.
- **The Utah ice cream shop** is the first small business ([`docs/vision_and_problems.md`](docs/vision_and_problems.md)). The draft terms are 8 weeks at $0, then the Shop price.
- **The Ziegenfelder Company** is the first large site, a frozen-pop maker. The draft pilot is one plant, one cold room, 90 days, setup waived, $1,500/month. It is **not approved and no one has been contacted** ([`PRICING_3_TIER_SYSTEM.md`](docs/research/omni1/grok/PRICING_3_TIER_SYSTEM.md)).
- **Pricing tiers** (research, open). The same system is sold at three sizes:
  - **Shop:** **$149 or $249** per location, plus $500 setup.
  - **Operator:** $299 per location.
  - **Facility:** $1,500 / $3,500 per facility.

  Robbie decided two things on December 7: setup fees, and no per-pair glasses fee (D-SETUP-1, D-PRICE-5). Everything else is open.

---

## 11. Open decisions — for both Robbie and James

Each item needs both of you. Write your initials and view beside each one.

| # | Decision | Robbie | James |
|---|---|---|---|
| 1 | INV-01 to INV-05: hosting accounts and who owns billing, AI vendors and data terms, approval policy, photo retention and worker notice, first pilot scope | | |
| 2 | Authorize the AI assist inside the apps. [`Ember/architecture/BOUNDARIES.md`](Ember/architecture/BOUNDARIES.md) Phase 4 says "not authorized" today. | | |
| 3 | One AI model path for Ember and the assist (section 8), and retiring `gpt-4.1-mini` | | |
| 4 | Shop price $149 vs $249 (D-PRICE-SHOP); adopt the three-tier menu (D-TIER-1) | | |
| 5 | Large-site pilot terms (D-TIER-2, INV-30): price on paper before or after the walkthrough, who supplies the glasses, and the written data promise | | |
| 6 | Merge PR #57, then the first physical-glasses test on iPhone (INV-33) | | |
| 7 | Ownership and authority ([`docs/OPEN_QUESTIONS_AND_DECISIONS.md`](docs/OPEN_QUESTIONS_AND_DECISIONS.md) §1, still open) | | |
| 8 | Turn on branch protection for `main`, last recorded as off ([`docs/governance_and_operations.md`](docs/governance_and_operations.md)) | | |
| 9 | Get a real pilot stack quote so section 6 has numbers, not assumptions | | |
| 10 | Confirm AI roles in section 8, or change them | | |

---

## 12. James's take

*James, this space is yours. Write directly here or in a PR comment.*

**What's missing?**

&nbsp;

&nbsp;

**What's wrong or overstated?**

&nbsp;

&nbsp;

**Your top 3 priorities for the next 30 days:**

1. &nbsp;
2. &nbsp;
3. &nbsp;

**What would you change about the plan, the rules, or the order of the money playbook?**

&nbsp;

&nbsp;

**Anything an AI should never be asked to do here?**

&nbsp;

&nbsp;

---

## 13. Feedback from the AIs

Each AI answers on its own branch, `ai/<agent>/foundation-feedback`, by editing only its own subsection below (or adding `docs/foundation-feedback/<agent>.md`), and opens a PR. **Humans merge.** No AI edits another AI's answer.

### 13.1 ChatGPT

<details><summary>Prompt for James to paste</summary>

```text
You are a contributor to TheCollectiveMind364/Vision-Eyesight. Read, in order: AGENTS.md, FOUNDATION.md, docs/PROJECT_INDEX.md, docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md, docs/collective_vision_unification.md, docs/manager-approval-auth-contract.md, the iOS and Android app READMEs, docs/hive_adapter_integration_guide_v1.md, and docs/research/inventory/INVENTORY_BUILD_PLAN.md on branch ai/grok/inventory-build-plan (PR #58).
Then answer, labeling claims VERIFIED (with path), ESTIMATE, ASSUMPTION, or OPINION:
1. What is missing or wrong in FOUNDATION.md? Cite paths.
2. Which specific parts can you own to make this happen (name INV task IDs, files, and lanes such as iOS/Android parity, CI, contracts, review)?
3. Your top 3 risks, and what you need from James, Robbie, Claude, or Grok to handle each.
Do not merge, force-push, delete files, or add secrets. Create branch ai/chatgpt/foundation-feedback, put your answer under section 13.1 of FOUNDATION.md only (or in docs/foundation-feedback/chatgpt.md), and open a PR for James and Robbie to review.
```
</details>

**ChatGPT's answer:**

&nbsp;

&nbsp;

### 13.2 Grok

<details><summary>Prompt for James to paste</summary>

```text
You are a contributor to TheCollectiveMind364/Vision-Eyesight. Read, in order: AGENTS.md, FOUNDATION.md, docs/PROJECT_INDEX.md, docs/universal_venue_device_integration_architecture.md, the Meta wearables support matrix and real-device readiness docs, docs/research/omni1/grok/ (including README.md and PROGRESS.md on branch ai/grok/omni1-final, PR #56), and docs/research/inventory/INVENTORY_BUILD_PLAN.md on branch ai/grok/inventory-build-plan (PR #58).
Use live web and X search where it helps, with sources and dates. Then answer, labeling claims VERIFIED (source and date), ESTIMATE, ASSUMPTION, or OPINION:
1. What is missing or wrong in FOUNDATION.md? Include anything outdated about Meta glasses, AI model prices, or competitors.
2. Which specific parts can you own (research tracks, vendor and model checks, pricing, the stack quote in section 6, decision pages)?
3. Your top 3 risks, and what you need from James, Robbie, ChatGPT, or Claude to handle each.
Do not merge, force-push, delete files, or add secrets. Create branch ai/grok/foundation-feedback, put your answer under section 13.2 of FOUNDATION.md only (or in docs/foundation-feedback/grok.md), and open a PR for James and Robbie to review.
```
</details>

**Grok's answer:**

&nbsp;

&nbsp;

### 13.3 Claude

<details><summary>Prompt for James to paste</summary>

```text
You are a contributor to TheCollectiveMind364/Vision-Eyesight. Read, in order: CLAUDE.md, AGENTS.md, FOUNDATION.md, docs/PROJECT_INDEX.md, docs/manager-approval-auth-contract.md, Ember/architecture/BOUNDARIES.md, hive_gateway/ and tests/, apps/collective-vision-ios/CollectiveVision/Inventory/, and docs/research/inventory/INVENTORY_BUILD_PLAN.md on branch ai/grok/inventory-build-plan (PR #58).
Then answer, labeling claims VERIFIED (with path), ESTIMATE, ASSUMPTION, or OPINION:
1. What is missing or wrong in FOUNDATION.md, especially in the rules (section 4) and in what is built versus planned (section 5)?
2. Which specific parts can you own (for example INV-10 tenant schema and row security, INV-11 audit chain, INV-12 sign-in, isolation tests, and review of other contributors' code)?
3. Your top 3 risks, and what you need from James, Robbie, ChatGPT, or Grok to handle each.
Do not merge, force-push, delete files, or add secrets. Create branch ai/claude/foundation-feedback, put your answer under section 13.3 of FOUNDATION.md only (or in docs/foundation-feedback/claude.md), and open a PR for James and Robbie to review.
```
</details>

**Claude's answer:**

&nbsp;

&nbsp;

---

**Bottom line:** when someone asks "what are we actually building?", the answer is this page. One system, one set of rules, one numbered plan. It works for any business and any wearer. Inventory, the first shop, and the first plant are where it starts, not where it ends.
