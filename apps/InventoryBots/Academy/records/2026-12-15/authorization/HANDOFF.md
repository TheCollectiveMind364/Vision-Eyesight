# Authorization review requested · December 15, 2026 MST

Reviewer and date pending. Record findings in #177. [Reproduce](REVIEW.md) · [SQL](../../../../Lab/authorization.sql) · [tests](../../../../Lab/authorization.mjs)

Independently check the same barcode across two companies, ticket theft, restore after revocation and the restricted worker. Review function ownership and grants under a least-privilege role. The lab uses a privileged fixture owner and simulated auth.uid(). It proves neither JWT validation nor hosted permissions.

Before rollout test concurrent consumption and revocation on separate connections, rollback, multi-company users, multiple locations within one company and the owner role. Deliver results only after commit. Define expired-ticket cleanup, rate limits, access administration and a safe replacement for draft creation. Verify the app binds each response to its original authorized session. Existing human policies remain company-wide. Require named approval before changing any hosted permissions.
