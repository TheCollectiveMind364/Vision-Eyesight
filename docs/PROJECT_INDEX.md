# Project Collective — Master Information Index

**[Start here · Inventory Manager plan, active work and open tasks](../START_HERE.md)**

**Master Inventory Bot priority · December 14, 2026** — [Inventory Academy and review records](../apps/InventoryBots/Academy/README.md). Focus on unfamiliar questions, correct units, safety and useful follow-ups before expanding features.

**Purpose:** A navigational map of the repository. This index organizes existing information; it does not replace, summarize away, or authorize deletion of source documents.

**Preservation status:** Existing source files are to be retained. New organization is additive.

## 1. What this repository represents

The repository currently combines:
- The broader Project Collective vision and education direction.
- Smart-home and healthcare-support concepts.
- Restaurant and warehouse application ideas.
- AI-to-AI collaboration and connector concepts.
- A developing smart-glasses / inventory opportunity.

These are related initiatives, but they are not yet one implemented software product. Keep project boundaries clear while identifying shared platform capabilities.

## 2. Existing source documents

| Existing path | Current subject | How to use it |
|---|---|---|
| `README.md` | Mission, governance, repository map, operating principles | Repository entry point; verify governance details against source records |
| `AI_Intergation_Meta_Sight/application_smart_home_health.md` | Single-household home health and medication management concept | Preserve as an early application concept |
| `AI_Intergation_Meta_Sight/education_summary.txt` | Collective vision, education, digital-twin and consciousness-transfer discussion | Preserve as vision/education source material; distinguish hypotheses from established science |
| `AI_Intergation_Meta_Sight/restaurants.md` | Restaurant operations application concept | Future application specification |
| `AI_Intergation_Meta_Sight/warehouse_applications.md` | Warehouse/logistics applications including inventory | Starting source for inventory and warehouse requirements |
| `collective/ai_bridge/connect_plugins_and_connectors.md` | Multi-app connector and MCP concepts | Historical integration proposal; validate each technical instruction before use |
| `collective/ai_bridge/connect_the_four_ais.md` | Shared memory and multi-AI connection concept | Historical collaboration proposal; validate architecture and security before implementation |
| `collective/smart_home_healthcare/neural_care_protocol.md` | Medication, home monitoring, benefits, consent, governance, roadmap | Separate high-sensitivity healthcare initiative; requires specialist review before deployment |
| `docs/notes.txt` | Ownership note | Preserve; ownership statements conflict with other records and require human resolution |
| `robby` | Empty file at time of review | Preserve until humans decide its intended purpose |

## 3. New organizing documents

| Path | Purpose |
|---|---|
| `AGENTS.md` | Shared rules for all AI and human contributors |
| `CLAUDE.md` | Claude-specific entry instructions that defer to shared rules |
| `docs/PROJECT_INDEX.md` | This master map of the repository |
| `docs/PRESERVATION_AND_CHANGE_POLICY.md` | No-deletion rule and approval process |
| `docs/AI_COLLABORATION_WORKFLOW.md` | Shared workflow for ChatGPT, Claude, Grok, and people |
| `docs/PLATFORM_AND_CONNECTION_ARCHITECTURE.md` | Proposed modular architecture and glasses-to-business connection flow |
| `docs/INVENTORY_GLASS_WORKFLOW.md` | First practical end-to-end inventory workflow |
| `docs/OPEN_QUESTIONS_AND_DECISIONS.md` | Conflicts, assumptions, and decisions requiring human approval |
| `docs/supabase_project.md` | Supabase dashboard link, project ref, and team-access notes |

## 4. Suggested future project areas

These are proposed organizational destinations, not a request to move or delete existing files.

- `apps/inventory/` — first practical application.
- `apps/restaurants/` — restaurant workflows.
- `apps/healthcare-support/` — separate, highly safeguarded health-support application.
- `integrations/meta-wearables/` — glasses SDK research and companion app integration.
- `packages/shared/` — reusable identity, audit, permissions, and business services.
- `docs/architecture/` — approved technical designs and interface contracts.
- `docs/research/` — dated vendor and technology research.
- `collective/knowledge/` — curated, source-linked shared knowledge.

Do not move existing files into these proposed folders until a migration plan is reviewed and approved. An index or cross-link is sufficient in the meantime.

## 5. How to add new information

Every new document should state:
- Title and purpose.
- Status: idea, research, proposed, approved, prototype, tested, or deployed.
- Owner/maintainer, if confirmed.
- Date last reviewed.
- Sources and related documents.
- Open questions and dependencies.

Do not label an idea as implemented. Do not label a prototype as production-ready.

## 6. Current maturity snapshot

Based on the repository reviewed on 2026-11-29:
- Vision and concept notes: present.
- Application concept documents: present.
- Multi-AI connection proposals: present but technically unvalidated.
- Inventory product specification: not yet complete.
- Application source code: not identified in the reviewed tree.
- Backend/database implementation: not identified.
- Mobile companion app: not identified.
- Meta glasses integration: not yet verified in this repository.
- Automated test suite and deployment pipeline: not identified.

This snapshot should be updated after future repository reviews.

## December 15, 2026 · Inventory architecture research

[One Inventory Manager with private company workspaces](../apps/InventoryBots/Academy/records/2026-12-15/architecture/README.md) compares deployment choices and records a failed synthetic worker isolation check. Proposed for review only.

## 7. Addendum — December 7, 2026 — pricing research

This addendum does not replace the snapshot above. A separate branch, `ai/grok/omni1-pricing`, holds a partial Track 2 and Track 7 pricing study. It is research, not an approved price, and it is not on the website.

| Path | Purpose |
|---|---|
| `docs/research/omni1/grok/PRICING_RECOMMENDATION.md` | Recommended Shop Rate and Operator Rate, pilot, and draft pricing-page copy. |
| `docs/research/omni1/grok/pricing_model.csv` | Inputs and scenarios for contribution, margin, and the path to $1M and $10M ARR. |
| `docs/research/omni1/grok/02_market_and_money.md` | Partial Track 2: prices, time, waste, location counts. |
| `docs/research/omni1/grok/07_business_model_and_gtm.md` | Partial Track 7: offer, pilot, objections. |

Pull request #53, on `ai/grok/omni1-research`, is the Track 9 website study. It is a different branch. This addendum does not merge the two.

## 7b. Addendum — December 7, 2026 (Track 9 website research)

This addendum does not replace the November 29, 2026 snapshot above. Later work added `website/`, `apps/`, Ember materials, and GitHub Actions workflows. Those paths are indexed by their own documents.

| Path | Purpose |
|---|---|
| `docs/research/omni1/grok/` | Grok omni1 Track 9 research: website teardown, Ember portrait evaluation, and the site spec. Research status. Not a decision. |
| `docs/collective_si_website_plan.md` | Website requirements, including the required homepage sentence. |
| `website/` | Public static site. As of the merge of pull request #52, the two homepage portraits use `website/ember-3d.jpg`. `website/ember.svg` remains in the repository. |
| Pull request #52 | Merged by James on December 7, 2026 (`f81d1f7`). The evaluation in `docs/research/omni1/grok/09_website_teardown_and_spec.md` is kept. The "open, not merged" sentence above in this same addendum is the state when that row was first written. |

## 7. Addendum — 2026-12-07, Grok, omni1 Track 3

Added, not a replacement for any section above:

| Path | What it is |
|---|---|
| `docs/research/omni1/grok/03_competitive_teardown.md` | Pricing-focused competitive teardown. Research, not an approved price. |
| `docs/research/omni1/grok/competitors.csv` | Matrix of 81 competitors and adjacent products. |
| `docs/research/omni1/grok/SOURCES_competitors.md` | Source log for that matrix. |
| `docs/research/omni1/grok/00_README.md` | How to read the Grok omni1 folder. |

The 2026-11-29 maturity snapshot in section 6 is unchanged. Later documents in `docs/` describe Collective Vision app work. This addendum does not rewrite that snapshot.

## 8. Addendum — 2026-12-14, Android face blur

This addendum does not replace any section above.

| Path | Purpose |
|---|---|
| `apps/collective-vision-android/FACE_BLUR.md` | What the Android face-blur gate covers, what it does not, and which measurements are still missing. Prototype status. Not a device result. |
