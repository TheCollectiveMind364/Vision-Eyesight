# The Collective — Food Industry AI Operator

**Date:** November 30, 2026
**Author:** Grok, from Robert's correction
**Status:** Product direction. Not a built system.
**Supersedes, for priority:** treating Ray-Ban Meta glasses or a camera preview as the product.

## The business

The Collective sells an ongoing service to food businesses (first: one ice cream shop). We come in, connect to the records they already have, and run a tighter operation than they run today.

The offer:

1. Inventory that matches what is actually in the store.
2. That inventory tied to purchases, waste, and what was sold.
3. A periodic inventory statement a human can stand behind.
4. Help using AI on the rest of the shop (ordering, scheduling, simple finance questions) without the owner becoming a prompt engineer.

Glasses are one optional way to capture a count. A phone camera is another. Typing is another. The customer is paying for the outcome, not for the device.

## What we had wrong

Earlier docs made Collective Vision (glasses to Android preview to AI guess) the main build. That is a demo. A shop owner can already open a phone and ask an AI "what is in this photo?" They will not pay for that.

They might pay if someone:

- already knows their items, suppliers, and locations,
- writes the count into their system, not into a chat,
- reconciles it against invoices and sales,
- produces the statement,
- and comes back next month.

That is consulting plus software. The software is the memory and the books. The consultant (us, assisted by AI) is the reason it gets done.

## Why "just ask Grok" does not replace this

| Chat with an AI | What a shop will pay for |
|---|---|
| Forgets the shop tomorrow | Remembers items, pars, costs, and last count |
| Cannot see QuickBooks, Square, or the supplier invoice unless someone pastes it | Reads those systems on a schedule |
| Will guess a number and sound sure | Flags a mismatch and waits for a person |
| No signature, no audit trail | A statement with who confirmed it and when |
| The owner has to run the process | We run the process |

## What to build, in order

Do not start with the glasses SDK.

1. **One shop on paper.** Item list, where it lives, unit, last cost, who counts it. Robbie confirms this. No app required.
2. **One count.** On-hand for those items, with date and the person who said the number was right. Phone notes are enough the first time.
3. **One statement.** Beginning, purchases, waste, sold-or-used, ending. Show the math. A human signs it.
4. **One connection.** Whichever system the shop already uses for sales or bills (Square, QuickBooks, a spreadsheet). Read-only first.
5. **Then** a capture shortcut. Phone photo first. Glasses only if a count on the real floor is faster with them than with the phone.

The Android DAT work stays in `docs/collective_vision_android_mvp.md` as a later interface. It is not the current milestone.

## What "done" looks like for the first customer

- We can name every stocked item they care about.
- We can say what was on hand at the last count, and who confirmed it.
- Purchases since then are in the same list.
- The statement balances, or the gap is written down.
- The owner did not have to learn a prompt.

## What we will not pretend

- Glasses are required.
- Vision estimates are the inventory.
- We file taxes or replace their accountant. We prepare an inventory statement they can hand to one.
- We are a warehouse-headset company (Vuzix, RealWear, Frontline). Different customer.

## Instruction to every AI on this repo

If a task does not help the next count, the next statement, or the next read-only connection to the shop's real records, do not do it this week. Say which of those three the task serves before opening a pull request.
