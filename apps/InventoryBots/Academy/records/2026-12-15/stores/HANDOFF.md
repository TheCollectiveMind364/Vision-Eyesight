# Independent review pending · December 15, 2026 MST

Record reviewer, date and findings on #177. [Reproduce the matrix](REVIEW.md) using [the harness](../../../../Lab/stores.mjs). Confirm that changing only the store rejects a ticket even for an owner authorized at both sites.

Next use disposable PostgreSQL with separate connections and synchronized transactions. Hold one redemption uncommitted while a second redeems the same ticket and another company reads its own balance. Check commit, rollback, concurrent revocation and response routing after a store switch. Keep customer data blocked. Existing direct human policies are company-wide and this Lab does not modify hosted access.
