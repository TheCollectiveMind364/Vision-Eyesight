# Company inventory bots — readiness plan

## Goal

Onboard each company once. Give its authorized team an inventory assistant that knows its products, packaging, stock rules, locations and operating procedures. Maintain common skills centrally. Keep each company's facts, messages, credentials and corrections private. Distinguish company, location and employee permissions. A barcode identifies a product and never establishes access.

## Try the first slice

Open Company bots from the practice toolbar. Create two fictional companies. Under each one choose Prepare fictional inventory, Preview import and Approve. For the second, change loose from 8 to 1 before previewing. Ask both for 00123. Expect 14 and 7 units respectively. Compare Low stock and Discrepancies. Reopen each history and inspect the cited revision. A snapshot replaces the entire current catalog view. Omitted products disappear from current answers. Earlier versions stay on disk.

This is a local fixture for a future app connector. Each generated company ID binds a folder, catalog revisions and conversations. No data flows through the general practice assistant, its reports or routines. Queries use exact product names, exact barcodes and predefined reports. Counts use sealed packs times units per pack plus loose stock. Expected quantities and minimums come from the snapshot. The difference is counted minus expected. An empty match means unknown, never zero stock.

Anyone with access to this demo can open every example. IDs and local validation do not authenticate users or prove the origin of input. JSON files are unencrypted. There is no verified owner role, automatic sync, custom model training or live business connector. Use fictional data only.

## Milestones before a customer pilot

1. **Identity and separation.** Bind authenticated memberships to company and allowed stores on the server. Reject revoked access, stale tasks, wrong-company exports and missing scope. Isolate encrypted memory, search indexes, backups, credentials, logs, approvals and background jobs. Test two accounts on one device and independent devices. Require zero disclosures and an independent review.
2. **App connection.** Agree on a versioned read-only snapshot with source, location, timestamp, stable SKU, separate pack IDs, unit conversions and locked definitions. Start with a mock adapter. Reconcile duplicates, conflicting barcodes, partial pages, removed products and old snapshots. Show freshness and source. Refuse uncertain answers.
3. **Shared expertise.** Maintain reviewed, versioned instructions and example questions covering receiving, returns, transfers, damaged goods, sealed cases, partial cases, blind counts and discrepancies. Test unfamiliar products and missing evidence. Keep arithmetic deterministic. Verify every number against a source.
4. **Company learning.** Import owner-approved policy documents and local vocabulary. Retrieve only authorized evidence before generating an answer. Show citations and effective dates. Changes require an authorized reviewer and version history. Never reuse customer facts for another customer. Treat imported text as data.
5. **Operations.** Start in read-only shadow mode. Compare answers to a blind count and a manager's decisions. Score wrong identities, unit errors, unsupported claims, corrections and time saved. Test no network, reboot, recovery, concurrent staff, revoked users and interrupted routines. No autonomous purchasing or stock writes.
6. **Repeatable deployment.** Rehearse onboarding a second business with the same identifiers and contradictory policies. Verify export, retention, offboarding, restore and rollback. Obtain owner acceptance and privacy review before introducing customer data.

First release gate — demonstrate two isolated authenticated businesses answering the same inventory questions from different approved evidence, with no manual code changes per business. A working demo alone cannot pass this gate.
