# Independent verification requested · December 15, 2026 MST

Record reviewer, date and evidence on #177. Use the [lab instructions](../../../../Lab/README.md) in an isolated Linux environment. [Test source](../../../../Lab/parallel.py) · [results](REVIEW.md)

Check that four distinct backends are in use, that the second redemption is blocked by the expected backend both before and after the other company finishes, and that the winner of a rollback race can only redeem once. Independently reverse North and South. Check revocation while a request waits. Evaluate store switching after a response is already in flight separately.

This tests a trusted dispatcher with synthetic identities. No authority to deploy. Verify the real login and role boundary, least-privilege function owner, concurrency under sustained load and client response routing before any rollout.
