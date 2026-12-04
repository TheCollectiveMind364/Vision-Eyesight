# Preservation and Change Approval Policy

**Status:** Proposed operating policy for human confirmation.

## 1. Non-negotiable default

No information is to be deleted, discarded, silently overwritten, or destructively reorganized. This includes files that appear old, duplicated, contradictory, speculative, incomplete, or technically incorrect.

The purpose of organization is to make information easier to find and use—not to erase the history of how the project developed.

## 2. Allowed without deletion approval

Subject to normal branch and review rules, contributors may:
- Add indexes, tables of contents, maps, glossaries, and cross-links.
- Add new documents and dated research.
- Add clearly labeled corrections or addenda while preserving original wording.
- Create successor documents that explicitly link to the source they supersede.
- Add status labels such as unverified, historical proposal, or needs review.
- Propose a folder structure without moving existing files.
- Create backups or archival copies when useful and safe.

## 3. Requires explicit human approval

Do not proceed without approval for:
- Deleting any file, paragraph, record, or project idea.
- Replacing a document in a way that loses original information.
- Merging documents and removing their separate histories.
- Moving or renaming existing source files if references may break.
- Redacting ownership, consent, legal, health, or other sensitive statements.
- Changing ownership, authority, governance, or contributor roles.
- Disabling integrations, accounts, or data sources.
- Any irreversible external action.

## 4. Required change proposal

For each proposed destructive or materially altering change, provide:

1. **Target:** exact path and section or record.
2. **Current content:** what exists today.
3. **Reason:** specific problem the change solves.
4. **Benefit:** what improves.
5. **Risk/loss:** what could be lost, misinterpreted, or broken.
6. **Alternative:** additive option that preserves the original.
7. **Recovery:** backup, version, and rollback plan.
8. **Decision:** approved / rejected / deferred, recorded by the human decision-maker and date.

No approval means no destructive action.

## 5. Conflict handling

Conflicting source documents are evidence of an unresolved decision, not permission for an AI to pick a winner.

Keep both statements, record their source paths, and request clarification. Once humans decide, add a dated decision record and preserve the earlier statements as history.

## 6. Git safety

- Work on feature branches.
- Use pull requests for review.
- Never force-push or rewrite shared history.
- Do not merge your own PR.
- Keep changes auditable and small.
- A Git revert is preferable to history rewriting, but it still requires review if it changes shared project behavior.

## 7. Approval authority

The repository currently contains conflicting statements about legal ownership. Therefore, this policy does not assign final approval authority to a named individual. Human owners must confirm who can approve changes and whether approval requires one person or more than one.

Until clarified, ask the project’s designated human administrators for approval before any destructive or governance-sensitive action.
