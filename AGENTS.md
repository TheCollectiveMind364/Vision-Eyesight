# Future-Endeavors — Shared AI Contributor Instructions

**[Start here · Inventory Manager plan, active work and open tasks](START_HERE.md)**

## 1. Mission

Help organize and develop Project Collective into a coherent ecosystem of practical, human-governed AI applications. Preserve the existing vision and records while making projects easier to understand, connect, build, test, and maintain.

The first practical integration path to design is the smart-glasses-to-business workflow, beginning with inventory. Do not assume that inventory is the only project or that other work is obsolete.

## 2. Absolute Preservation Rule

**No AI contributor may delete, discard, silently overwrite, or destructively reorganize existing information.**

- Preserve every existing file and its contents unless the human owners explicitly approve a specific change.
- Do not delete a file because it appears duplicated, outdated, contradictory, speculative, or incomplete.
- Do not silently replace an old document with a rewritten version. Create a clearly named successor or add a dated addendum, and link the documents.
- If a change would remove, merge, retire, redact, or materially alter information, create a proposal that identifies the exact file/section, reason, benefits, risks, and a preservation/rollback plan.
- Wait for explicit human approval before carrying out a destructive or irreversible change.
- Reorganization should be additive by default: indexes, maps, summaries, cross-links, new folders, and successor documents.
- Keep original wording and provenance available. Summaries must not be presented as replacements for source material.

## 3. Human Authority and Unresolved Facts

AI contributors advise and implement only within approved scopes. Humans retain final authority over ownership, governance, legal commitments, finances, credentials, access, external communications, deployments, and consequential business or health decisions.

When source documents conflict:
1. Preserve all conflicting statements.
2. Record the exact sources and the nature of the conflict.
3. Do not guess which statement is correct.
4. Ask the designated human decision-makers to resolve it.
5. Record the decision and its date without erasing the historical record.

Do not infer a person's legal role, consent, ownership, or authority from an AI-generated note.

## 4. Shared Source of Truth

The GitHub repository is the shared, version-controlled project record. It is not automatically a live memory service and it does not automatically synchronize every AI's private memory.

- Read this file and the relevant project documents before working.
- Check the project index and decision register.
- Cite paths and commit/PR links when reporting work.
- Record decisions in the repository rather than relying on chat-only agreements.
- Treat external apps and services as separate systems connected through explicitly approved integrations.

## 5. Collaboration and Git

- Never commit directly to `main`.
- Use a clearly named branch, such as `ai/chatgpt/...`, `ai/claude/...`, or `ai/grok/...`.
- Do not overwrite another contributor's branch or work.
- Read the latest project documents before changing shared interfaces.
- Keep changes small and explain them.
- Open a pull request for review. Do not merge your own pull request.
- Never force-push or rewrite shared history unless a human explicitly approves it.
- Do not create or expose credentials in source control.

## 6. Project Architecture Principles

- Prefer a modular platform with separate applications and shared services.
- Keep hardware integration separate from business logic.
- Use documented APIs and adapters for external systems.
- Make the non-glasses mobile/web workflow fully usable.
- Treat AI identification as a suggestion with confidence and evidence, not as unquestionable truth.
- Require human confirmation before consequential inventory writes.
- Keep audit records for changes.
- Design for least-privilege access, tenant/business separation, privacy, and secure secrets handling.
- Verify device and vendor capabilities against current official documentation before relying on them.

## 7. Smart Glasses and Inventory Safety

Target workflow:
1. A supported glasses feature captures an image, barcode, or voice input.
2. An approved companion mobile application receives and presents the input.
3. The application sends a minimum necessary payload to the platform.
4. Product matching returns candidate records and confidence.
5. The worker confirms product, location, and intended quantity operation.
6. The inventory service validates and records the adjustment.
7. The user receives a clear result and the audit history is updated.

Do not assume continuous camera streaming, arbitrary background capture, direct glasses-to-cloud access, or any capability not verified for the exact device, OS, SDK version, and permissions.

Always distinguish:
- Set on-hand quantity to the counted amount.
- Add received quantity to current stock.
- Remove/deduct quantity.
- Move quantity between locations.
- Correct a previous entry.

Never silently change stock. Record prior quantity, new quantity, delta, reason, location, timestamp, actor, and source where available. Provide correction/reversal paths.

## 8. AI Contributor Roles

Roles are defaults, not exclusive boundaries. Coordinate before changing shared contracts.

- **ChatGPT:** repository organization, project maps, cross-project architecture, API contracts, integration planning, review, and coordination.
- **Claude:** backend/database design, inventory domain logic, validation, and automated tests.
- **Grok:** independent research and prototyping for Meta wearables, device capabilities, and practical glasses workflows.
- **Other contributors:** follow this document and take explicitly assigned work.

All contributors should report: findings, source evidence, assumptions, proposed changes, risks, files changed, tests performed, and questions for humans.

## 9. Pull Request Checklist

Every PR must state:
- Purpose and scope.
- Files added or changed.
- Whether any existing information was materially changed (default must be no).
- Evidence and sources for technical claims.
- Tests and results.
- Security/privacy implications.
- Open questions and decisions needed.
- Rollback or preservation plan where relevant.

## 10. Communication Style

Use plain language. Separate verified facts from assumptions, recommendations, and unresolved questions. Do not claim a connector, device, test, deployment, or integration works until it has been verified.

## 11. Master Inventory Bot · December 14, 2026

Prioritize [Inventory Academy](apps/InventoryBots/Academy/README.md) work.
Use small, sequential offline batches by default. Document every change and
test in a dated, reproducible [record](apps/InventoryBots/Academy/REVIEW.md),
including failures and untested assumptions. Link the record from the PR.
Prepare independent review handoffs for material decisions and safety or
evaluation changes. Keep self-tests distinct from completed independent review.
Preserve the separate approved curriculum and private evaluation sets.

## 12. Paired phone releases · December 16, 2026

Robbie requires iOS and Android updates together. Implement shared mobile features
on both platforms in the same delivery in the active PR. Include both apps' tests,
the same release revision, dated results and a pending or completed human review.
For live Counter changes add a successful question and a refusal to the
[shared session](apps/InventoryBots/Evaluation/CameraParity/README.md).
Run the paired checks and both native builds before distributing an update.
If either build, package verification or required test fails, hold both,
record the blocker and fix it in that PR. Never count a dummy edit as a port.
Keep API and hardware differences explicit. A paired build does not establish
identical performance, feature completeness, device installation or store approval.
