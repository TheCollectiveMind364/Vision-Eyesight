# Academy record and independent review · adopted December 14, 2026

Create a dated record for every change and test batch. Use a new entry under
`records/YYYY-MM-DD/` and link it from the relevant PR. Preserve past results,
including failures. Date follow-ups and link superseded results. Use local
dates with time zone and UTC timestamps for machine output.

## Record template

- Date, time zone, author, branch, tested revision or source fingerprint, base PR
- Objective, assumptions, affected files and links to the relevant rules
- Synthetic inputs, expected answers, units and rationale
- Exact commands, environment, dependencies, mode and resource limits
- Raw output or safe synthetic artifact with checksum
- Results including denominators, failures, unsupported cases and unrun tests
- Reason for any retry, changes since the previous attempt and remaining gaps
- Privacy impact, release decision, rollback and next action
- Review status, reviewer, date, findings and link to review evidence

## Handoff policy

Keep ordinary updates in the record. Prepare a separate review handoff for
baseline or scoring changes, possible unsafe answers, changes to permissions,
cross-company isolation, model or validator changes, or release decisions.
Use the human owner's chosen reviewer. A draft PR, automated tests or the
author checking their own work do not count as independent review.

Ask reviewers to recompute answers without trusting the submitted rationale,
check the initial results and try fresh counterexamples. Keep reviewers' blind
sets private until predictions are frozen. Mark the work pending until a
reviewer records the outcome. Never include secrets, actual shop records,
private messages, raw camera frames or personal information.
