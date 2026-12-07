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
