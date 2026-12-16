# Independent review requested · December 15, 2026 MST

Reviewer and date pending. Record findings and evidence in #177 and link them here. [Reproduction](REVIEW.md) · [project plan](../../../../../../START_HERE.md)

1. Recompute the access matrix independently for two companies sharing a barcode. Confirm that valid fixtures succeed under the worker role and denied inserts fail specifically because of row security.
2. Verify the original unscoped read remains reproducible. Check that a reused connection cannot carry the last job through commit or rollback in the simulation. Investigate mixed-company references and error disclosure separately.
3. Challenge the trust assumption. The lab sets its own company value. Anyone able to run arbitrary SQL could change it. This test cannot establish identity, signed job issuance, expiry, revocation, allowed locations or actual hosted policy behavior.

Next engineering work is to specify how a trusted service verifies the requesting human and location, derives the company from authorized membership and issues a short-lived job. Reject conflicting scope and recheck access at execution. Keep credentials and arbitrary SQL out of model control. Require independent review and named approval before any migration or rollout. Leave #99 paused.
