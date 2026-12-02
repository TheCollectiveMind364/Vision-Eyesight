# Platform Decision — Collective Vision

**Date:** December 2, 2026  
**Decided by:** Robbie (Robert Rudzik) and James Robert Berry

## Decision

We are running **both platforms in parallel**:

| Person | Platform | Reason |
|--------|----------|--------|
| **Robbie** | **iOS first** | Has a Mac, iPhone, and will have the Ray-Ban Meta Gen 2 glasses. Fastest path to a real glasses test. |
| **James** | **Android** | Continuing the existing Android scaffold and Motorola device path. |

## Notes

- This is not an exclusive choice. Both platforms are valid.
- iOS is the priority for the first physical glasses test because Robbie has the hardware.
- Android work continues independently so we are not blocked on one phone.
- Secrets (Meta App ID, Client Token, Team ID) stay local and are never committed.

## Related

- iOS setup notes: `docs/ios_dat_setup.md`
- Android issues: #2, #6, #7, #8
- Current iOS shell PR: #10
