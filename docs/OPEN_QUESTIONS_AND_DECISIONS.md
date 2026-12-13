# Open Questions and Decision Register

**Purpose:** Keep unresolved conflicts visible. Entries are not resolved by AI inference.

## Status legend

- **Open:** requires information or human decision.
- **Proposed:** recommendation available, not approved.
- **Approved:** explicitly approved by authorized human(s), with date.
- **Deferred:** intentionally postponed.
- **Rejected:** human decision not to proceed; preserve the record.

## 1. Ownership and authority conflict

**Status:** Open — human clarification required.

Sources reviewed:
- `README.md` identifies James Robert Berry as owner and operator.
- `docs/notes.txt` says Robbie holds sole legal ownership and James Berry is a collaborator only.
- `collective/smart_home_healthcare/neural_care_protocol.md` says Robbie is sole legal owner and describes a collaborator role.

These statements may refer to different people, naming conventions, or different scopes, but the repository does not establish that. Do not choose one, rewrite the others, or infer legal ownership.

Questions:
- Who is the legal owner of the organization and repository?
- Who is Robbie in relation to James Robert Berry?
- Who has final approval authority for repository, product, financial, legal, and deployment decisions?
- Are there multiple human administrators whose approval is required for sensitive changes?

## 2. First pilot application

**Status:** Proposed.

Recommendation: start with inventory as the first working application while preserving the other Collective initiatives in the roadmap.

Questions:
- Which business will pilot it?
- Is the first environment a warehouse, retail stockroom, restaurant, or other?
- What measurable outcome defines success (time per count, accuracy, fewer adjustments, etc.)?

## 3. Meta glasses target

**Status:** Open.

Questions:
- Exact Ray-Ban Meta model/generation?
- iPhone/iOS or Android phone?
- Who has developer access and test hardware?
- Which supported capture and audio capabilities are required?
- Is the official Meta Wearables Device Access Toolkit approved for use?

No capability should be considered confirmed until documented against current official Meta materials and tested on target hardware.

## 4. Existing business software

**Status:** Open.

Questions:
- What POS, ERP, inventory, accounting, supplier, or e-commerce systems are in use?
- Which system is the source of truth for product and stock data?
- Which API credentials and sandbox environments are available?
- Are imports/exports sufficient for the first pilot?

## 5. Shared AI and connector infrastructure

**Status:** Open.

The existing `collective/ai_bridge/` documents propose a shared MCP/memory approach. They are preserved as source proposals, not yet approved implementation instructions.

Questions:
- Which AI products and accounts are actually in use?
- Which repository and external app permissions should each agent receive?
- Should shared knowledge be served directly from GitHub, through a controlled MCP service, or through a separate indexed knowledge service?
- Who hosts and secures remote connector endpoints?
- What data must never be exposed to external model providers?

## 6. Technical platform choices

**Status:** Open.

- Mobile framework and supported OS.
- Web frontend framework.
- Backend language/framework.
- Database and hosting.
- Authentication and business tenancy.
- AI model/provider strategy.
- Observability, backups, and deployment.
- Offline and sync behavior.

Do not add major infrastructure dependencies before requirements and cost/maintenance tradeoffs are reviewed.

## 7. Healthcare project boundary

**Status:** Open — separate high-sensitivity track.

Healthcare and home-monitoring documents remain preserved. They should not be mixed into the first inventory deployment. Any healthcare pilot requires dedicated privacy, consent, security, clinical, and legal review.

## 8. Preservation decisions

**Status:** Standing proposed rule.

No existing information is to be deleted or silently overwritten. If a contributor recommends retirement, deletion, redaction, merge, or replacement, they must submit a change proposal and wait for explicit human approval.

## 9. Decision log template

For each decision, add:
- Date.
- Decision ID.
- Question.
- Options considered.
- Decision and rationale.
- Approving human(s).
- Affected paths/interfaces.
- Follow-up owner.
- Whether earlier documents remain historically preserved.

No decision is marked approved without an explicit human decision.

## Pricing addendum — December 7, 2026

**Status:** Open. Nothing here is approved. Detail is in `docs/research/omni1/grok/DECISIONS_FOR_HUMANS.md` under D-PRICE-1 through D-PRICE-4.

- **D-PRICE-1.** Whether to adopt a Shop Rate of $149 per location per month and an Operator Rate of $299, month to month, with no setup fee and no savings share. Recommendation: yes, and keep it off the website until you will say the cancel terms with the price.
- **D-PRICE-2.** Whether the first shop pays $149 after eight free weeks, pays $99 if sales are clearly under about $200,000, or pays nothing.
- **D-PRICE-3.** No annual prepay in the first year, unless you choose a version with no penalty for leaving.
- **D-PRICE-4.** Do not absorb a partner or marketplace cut inside the shop's price until that cut is known.
- **D-TIER-1 and D-TIER-2.** A later note the same day puts Shop, Operator, and Facility into one menu and drafts a Ziegenfelder pilot. Those decisions are open in `docs/research/omni1/grok/DECISIONS_FOR_HUMANS.md`. The three-tier file supersedes the offer. It does not approve a price.

D-WEB items from the Track 9 branch are not repeated here. D-WEB-7 on that branch still says not to publish a price until you are ready. This addendum does not override that.

## 10. Addendum — December 7, 2026 — website and Ember portrait

**Status:** Open. Nothing in this section is approved.

Source of the research: `docs/research/omni1/grok/DECISIONS_FOR_HUMANS.md` and `docs/research/omni1/grok/09_website_teardown_and_spec.md`.

Robbie stated, for this Track 9 work, that James Robert Berry and Robbie both sign off on Ember's visual identity. That statement sets who must sign. It does not approve a portrait, and it does not resolve the ownership conflict in section 1.

Open items from that research:

- **D-WEB-1. Ember portrait.** Pull request #52 (`website/ember-3d.jpg`, branch `ai/grok/ember-hyperrealistic-3d`) is open and unmerged. `Ember/persona/IDENTITY.md` still names `website/ember.svg` as the canonical asset until a replacement is explicitly approved. Recommendation in the research file: keep the SVG. Both signatures are required before any other image is treated as official.
- **D-WEB-2. Public lead name.** The Collective, Collective SI, and Collective Vision are all used. The required homepage sentence uses Collective SI.
- **D-WEB-3. Homepage job.** Movement page with a shop path, versus a food-business sales page.
- **D-WEB-4. When chat may send a message,** and which legal pages must exist first. Not legal advice. The service URL is empty.
- **D-WEB-5. Whether the pilot shop may be named** on the public site. No publicity consent was found.
- **D-WEB-6. Analytics.** None added. A tool with an account needs a human signup and a privacy update.
- **D-WEB-7. Public price.** None until an offer exists.
- **D-WEB-8. Custom domain.** Not configured. Canonical on the research branch points at the existing GitHub Pages URL.

Earlier sections of this register stay as they were.

## Consolidation note — December 7, 2026

James merged pull request #52 (`f81d1f7`). The two homepage portraits use `website/ember-3d.jpg`. D-WEB-1 in the research file is decided for those two images. Chat launcher and header still needed a follow-up, recorded in the consolidated decisions file. Pricing from pull request #54 is already on main. This note does not close $149 versus $249.

## 10. Addendum — 2026-12-07, Grok, omni1 pricing (proposed, not approved)

**Status:** Proposed. Research only. James Robert Berry and Robbie decide. Nothing here changes ownership, a contract, or a customer price.

Source: `docs/research/omni1/grok/03_competitive_teardown.md` and `competitors.csv`.

Questions:

- Tier 1 (one shop): publish $249 per location per month, month-to-month, with $500 setup and an annual option at $225 per month, or choose a different number? The research recommendation is $249 because MarketMan and WISK already print $249. It is OPINION.
- Tier 2 (multi-site): publish $249 for the first three locations and $199 from the fourth, with $250 setup per added site? OPINION.
- Tier 3 (one plant or distribution center): publish $1,500 per facility per month as an inventory-statement service beside the existing ERP, not as a replacement ERP? A second facility at $1,000? OPINION. Do not treat food-ERP blog ranges as a quote.
- Should prices be printed on the website for Tier 1 and Tier 2? The shop-tier competitors that a single operator can buy without a call are the ones that print a number.
- What does the Utah pilot shop already pay for POS, accounting, and bookkeeping? Not in the repository. That fact moves Tier 1 more than another competitor page does.
- Is a wrong inventory number our liability? Not answered here. Needs human and legal review. Do not invent a guarantee.

No option above is marked approved.


## Inventory approval policy decision — December 9, 2026

**Decision ID:** D-INV-03  
**Status:** Approved for the initial Collective Vision inventory policy.  
**Approval:** Explicit approval from a project co-authority in the December 9, 2026 conversation, under `docs/governance_and_operations.md`, Rules 1 and 7.  
**Decision record:** `docs/decisions/2026-12-09-inventory-approval-policy.md`

The initial policy is approved as follows:

1. Any authenticated staff member may submit routine inventory changes.
2. Every AI-generated count requires confirmation by a named, authenticated human, regardless of size. AI output alone never changes official stock.
3. A change at or above either threshold — 10 units or 20% variance from the current on-hand quantity — requires manager approval. Meeting either threshold is sufficient.
4. Only managers or owners may reverse a recorded inventory movement. A reversal creates a new, auditable opposite movement; it does not erase history.
5. When a business enables the two-person rule, the person who submitted a significant change cannot approve that same change.

**Scope and implementation caveat:** This approves the policy, not a claim that the online identity service, tenant backend, or cross-device approval queue is deployed. The current mobile local-PIN flow is not proof of an organization-assigned role. Online approvals must use server-verified identity and tenant roles. Offline PIN decisions remain explicitly marked `offlinePIN` and require online review before becoming authoritative server records. Hosting/identity decisions and the deployment gate remain tracked separately.

The December 7, 2026 proposal text and earlier open-state records are preserved as historical context; this dated entry records the human decision and does not imply that implementation or testing is complete.


## Inventory platform decision — December 11, 2026 (D-INV-01A)

**Status:** Architecture approved; Supabase project provisioning and initial setup confirmed complete by the project owner on December 11, 2026.

Supabase Auth is approved for online inventory identity, Supabase Postgres for authoritative inventory data, and Render remains the Hive gateway. The project dashboard and reference are recorded in `docs/supabase_project.md` (PR #72).

Resolved: provider selection and Supabase project provisioning/configuration. Remaining implementation work: verify that the required inventory migrations and exposed `inventory` schema are applied, configure the public mobile client settings through secure build configuration, establish tenant memberships/manager roles, and implement/test cross-platform sign-in and tenant-scoped access. Offline reconciliation remains a separate decision. Issue #70 tracks mobile sign-in and tenant integration.

## Face blur — 2026-12-13

**Status:** Open for the human decisions below. The implementation contract in `docs/privacy/FACE_BLUR_SPEC.md` does not close them.

`docs/inventory/PHYSICAL_OBJECT_OBSERVATION_CONTRACT.md` already requires local face blur before preview. `docs/research/inventory/INVENTORY_BUILD_PLAN.md` item INV-04 still asks James / Robbie to decide photo retention and the employee notice.

Questions:

- How long may a blurred frame be kept, if it may be kept at all?
- What employee notice is required before a camera is used in the shop?
- May a blurred frame ever be uploaded? The face-blur spec forbids network use for detection and blur. It does not approve a later upload.
- Which licensed synthetic or public-domain face image, if any, may be used later to measure detector recall? Employee, customer, and scraped photos are not approved here.
