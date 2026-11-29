# The Collective — Governance and Operating Rules

**Effective record date:** November 29, 2026  
**Project:** The Collective / Collective SI  
**Owner and Operator:** James Robert Berry

## Purpose

These rules govern how human and AI contributors collaborate on The Collective and maintain this repository. They are intended to reduce errors, preserve accountability, and keep the human owner in control.

## Rule 1 — Human Owner Has Final Authority

James Robert Berry is the owner and operator identified by the project owner. The human owner retains final authority over project direction, governance, legal and financial commitments, access permissions, external communications, public releases, production deployments, and consequential actions.

AI contributors may research, analyze, draft, test, coordinate, and recommend within approved scopes. They do not independently acquire legal authority, ownership, or permission to make binding commitments.

## Rule 2 — Cross-Verification of Repository Changes

Every material repository update must be checked against the existing source material and independently cross-verified by another authorized contributor or an appropriate test/review process before it is treated as verified.

Required controls:
1. Identify the source, date, and status of each new claim or decision.
2. Check the proposed change against existing repository files to detect conflicts, duplication, and outdated information.
3. Have a second contributor or independent verification process review the change where feasible.
4. Run relevant formatting, link, schema, build, or application tests.
5. Record the evidence, reviewer, unresolved issues, and approval status.
6. Do not describe a change as fully verified if the evidence is incomplete.

**Quality target:** At least 99% confidence for reviewed updates. This is a target, not a mathematical guarantee. No process can honestly promise zero errors or 100% success. High-impact changes require stronger evidence and human review.

## Rule 3 — Daily System Operator Check-In

A daily check-in is required from every active contributor, including AI contributors where the platform supports a reliable reporting mechanism. The system operator consolidates the reports and identifies missing submissions.

Each report must include:
- Accomplishments since the previous check-in.
- Current work and status.
- Assignments, owners, and deadlines.
- Blockers, failures, risks, and dependencies.
- Recommendations and proposed next steps.
- Decisions or approvals needed from the owner.
- Missing information, unavailable contributors, or work that could not be verified.

A contributor must clearly say when no work was performed or no update is available. Do not fabricate activity.

## Rule 4 — Weekly Manual One-on-One Check-In

In addition to daily reporting, the owner requires a separate manual one-on-one check-in with each contributor at least once per week. The owner may conduct these individually. Record the date, contributor, summary, commitments, unresolved issues, and follow-up owner. A daily group report does not replace this weekly individual review.

## Rule 5 — Source of Truth and Change Management

- The canonical project repository is `TheCollectiveMind364/Future-Endeavors`, branch `main`.
- Existing records must be inspected before editing.
- Update the appropriate existing file when one exists; create a new document only for a distinct subject or a missing project area.
- Preserve decision history. Mark superseded information rather than silently presenting it as current.
- Do not represent an idea, draft, prototype, test, integration, or deployment as completed without evidence.
- Record meaningful repository changes with clear commit messages.
- Avoid unrelated edits and never overwrite work without checking the current version.

## Rule 6 — Security, Privacy, and Consent

- Never commit passwords, access tokens, private keys, OAuth secrets, or other credentials.
- Use least-privilege access and revoke unused permissions.
- Collect and share only the data required for a defined purpose.
- Obtain informed, specific, revocable consent for human testing and monitoring. No blanket advance consent for all future human trials is valid project policy.
- Provide data retention, access, deletion, incident response, and offline fallback procedures appropriate to each deployment.
- Health, financial, child-related, biometric, and other sensitive information requires heightened protection and applicable legal review.

## Rule 7 — Human Approval Gates

Explicit owner approval is required before:
- Publicly publishing or sending material on behalf of The Collective.
- Deploying software or AI workflows into production or to clients.
- Changing repository, account, or system permissions.
- Making purchases, trades, transfers, or financial commitments.
- Entering contracts or making legal representations.
- Collecting sensitive data or starting human testing.
- Changing ownership, governance, contributor authority, or core protocols.

## Rule 8 — Contributor Accountability

Every assignment must have a named human or AI contributor, a defined deliverable, a status, and a due date when applicable. Contributors must disclose uncertainty, failed tests, unavailable tools, and conflicts of interest. AI-generated content is a proposal until reviewed according to these rules.

## Daily Operator Checklist

- [ ] Collect contributor check-ins.
- [ ] Identify missing reports and unavailable contributors.
- [ ] Review accomplishments against assigned work.
- [ ] Check blockers, deadlines, and approval requests.
- [ ] Cross-check proposed repository updates.
- [ ] Confirm tests and evidence are recorded.
- [ ] Escalate high-risk issues to the owner.
- [ ] Publish a concise daily status record.

## Weekly One-on-One Checklist

- [ ] Meet each contributor individually.
- [ ] Review commitments from the prior week.
- [ ] Confirm current responsibilities and authority boundaries.
- [ ] Review quality, blockers, and needed resources.
- [ ] Agree on next actions and deadlines.
- [ ] Record follow-up items.

**Status:** Adopted as the project's operating policy by owner direction recorded November 29, 2026. Implementation and contributor compliance must be tracked; this document alone does not prove that check-ins are occurring.


## Repository Protection and Audit Findings

The GitHub `main` branch was inspected on November 29, 2026. GitHub reported branch protection disabled, with no required status checks. The latest inspected commit was reported as unsigned. These settings do not invalidate the content, but they leave the default branch without repository-enforced review gates.

Required follow-up:
- Enable branch protection or an equivalent ruleset for `main`.
- Require pull requests for material changes where practical.
- Require at least one independent review for material changes, with owner approval for consequential changes.
- Add automated checks for formatting, links, and relevant application tests.
- Decide and document commit-signing policy.
- Keep a recovery path and periodic backups.

These controls must be configured and then independently tested; this document does not claim they are already enabled.
