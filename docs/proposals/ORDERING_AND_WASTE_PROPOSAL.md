# Ordering and waste

> **v0.2 DRAFT — a proposal from Robbie, for James to shape. Not a decision.**
> Nothing here is an approved product promise, a price, or a build commitment. James and Robbie decide. No AI is assigned this work. Humans assign; any AI may claim a task later.
>
> **Changelog (v0.2, December 11, 2026).** Follows James's review note on PR #66. The daily rate is `average_daily_depletion` (replenishment demand: everything that left the shelf, including logged and unlogged waste), not usage. Waste stays a separate report. The worked example equals the v0 reorder formula. No implementation and no vendor-order automation is authorized by this proposal.

| | |
|---|---|
| **Version** | v0.2, December 11, 2026. v0.1 was December 10, 2026. |
| **Status** | Proposal. Not a decision. |
| **From** | Robbie, from food-service practice. James shapes it. |
| **Decision owners** | James Robert Berry and Robbie |
| **Grounded in** | `main` at `77c4d3a` |
| **Labels** | **VERIFIED** = in the repo or a named pull request. **ESTIMATE** = a worked number from the inputs below, not a shop we measured. **ASSUMPTION** = a planning input nobody has measured here. **OPINION** = a recommendation in this draft. |

## What this document is, and what it leaves to James

This file is one new proposal. It does not change [`FOUNDATION.md`](../../FOUNDATION.md) or [`docs/research/inventory/INVENTORY_BUILD_PLAN.md`](../research/inventory/INVENTORY_BUILD_PLAN.md). Those stay the context. Where this draft and a later plan disagree, the human decision wins.

**How inventory gets observed is James's area.** Photos, the store map or layout, when a capture happens, and glasses versus phone are his to design. He is about to write that plan. This draft does not decide any of it. The short list at the end of section 2 is input for him, not a design. If his plan defines the signal differently, his plan is the one to follow.

**This draft starts after a stock movement is known.** A person has confirmed a count, a delivery has been received, or waste has been logged. From those facts, the product suggests what to order more of and what to order less of. Counting is how we learn. Ordering less waste is the point.

The AI never places an order and never contacts a vendor. That matches an existing line in the vision notes (VERIFIED, [`docs/vision_and_problems.md`](../vision_and_problems.md): the system suggests and flags, and it does not place orders). No implementation and no vendor-order automation is authorized by this proposal.

---

## 1. The problem, in food-service terms

Robbie's premise for this proposal: in food service, the thing that quietly kills a business is over-ordering and the waste that follows. This draft treats that as his premise, not as a measured result from this repo.

The words a shop already uses:

- **Par.** The amount you want on hand for the next stretch of service. A par that is a habit ("we always get four cases") drifts above what the shop actually uses.
- **Spoilage and shelf life.** Lettuce, dairy, and fresh protein die on a clock. Frozen and dry goods do not. Ordering "enough to feel safe" past the shelf life turns cash into the trash can.
- **Over-ordering.** The walk-in looks full. The invoice looks normal. The waste log, if anyone keeps one, is where the money left.
- **Stockouts.** The other failure. The line 86s the item, the guest gets a substitute, and the next order swings too high to "never run out again." That swing is how over-ordering starts.
- **Cash tied up in stock.** A case in the cooler is cash that cannot pay labor or the next invoice. (ASSUMPTION: we do not yet have this shop's invoice or cash numbers.)

The food-operator notes already point at this loop (VERIFIED, [`docs/food_industry_operator.md`](../food_industry_operator.md)): inventory tied to purchases, waste, and what was sold; the shop assistant remembers pars; a human-signed statement shows beginning, purchases, waste, sold-or-used, and ending. The vision notes already call out date and waste risk (VERIFIED, [`docs/vision_and_problems.md`](../vision_and_problems.md)).

**Why this is the advantage (OPINION).** Many tools help a person count. The count is the input. The product is the next order: more of what is about to run out, less of what is about to spoil. A manager who already knows the cooler can still miss the slow leak. A suggestion that says "two fewer cases, because this much was tossed" is the thing they would pay for.

**Why counting is not the product (OPINION).** A perfect count that does not change the next invoice has not helped the business. The count, the delivery, and the waste log exist so the order can change.

---

## 2. Inputs

Described abstractly. This section does not choose a camera, a map, or a capture time.

| Input | What it is | Status |
|---|---|---|
| Human-confirmed counts | On-hand by item, after a person submits | VERIFIED as a design on `main`. See below. |
| Change signals from James's observation design | Whatever his plan emits once a movement is known | Not designed here. His plan wins. |
| Deliveries / receiving | Quantity added, by item | VERIFIED that the service and the apps already name a receive operation. A delivery product is not built. |
| Logged waste / spoilage | Quantity thrown out, with a reason | Not in the database. Proposed below. |
| POS sales | Units sold, later | Optional. Not connected. |

**Human-confirmed counts (VERIFIED).** Merged PR [#61](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/61) put daily count drafts in `inventory_service/` (`migrations/0002_count_drafts.sql`, tests in `tests/test_02_count_drafts.sql`). The README still marks that service a proposal and not deployed (`inventory_service/README.md`). The behavior on `main` is:

- The AI worker may open a draft. The database fills the suggested number and the on-hand at draft time. A draft changes no stock.
- A person submits. Unedited lines keep the AI number. Edited lines keep the person's number. Each line records that edit.
- The AI cannot submit the count or post stock.

**Photos only flag changes. Counts stay human-confirmed (VERIFIED as an open policy, not yet on `main`).** PR [#65](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/65) records D-INV-03: every AI-generated count needs a named, authenticated human to confirm it. That pull request is still open. This proposal follows it. A photo, a glance, or a model score is not an on-hand number. The order math uses the number a person confirmed.

**Receiving (VERIFIED, narrow).** `inventory.confirm_change` takes an operation, and the service README lists set on hand, receive, and deduct, matching the apps. Nothing in `inventory_service/` is a vendor invoice or a purchase order. (VERIFIED by absence: no waste table and no order table in that service.)

**POS (VERIFIED).** [`FOUNDATION.md`](../../FOUNDATION.md) says any live POS connection is not built, and Square is preview-only. Sales are a later input, not a requirement for the first suggestion.

### Input for James only — observation, not decided here

If it helps his plan, these are the signals this draft would like to consume after a person has confirmed them. They are not a capture design.

- A still photo that says "this spot looks different," never "this is the new on-hand."
- A store map that says which spot is which item, so a change can be tied to a product after a person agrees.
- A capture time that makes the before-and-after meaningful (for example around a delivery or the end of service). His plan chooses the time.
- Phone and glasses as two ways to collect the same confirmed count. His plan chooses what each device may do.

---

## 3. Depletion (replenishment demand)

**OPINION.** Per item, per day, from confirmed counts and receiving. No POS required.

For one item, between two confirmed counts:

`depletion = on_hand_at_start + received_in_between − on_hand_at_end`

`average_daily_depletion = depletion / days_between_counts`

`depletion` is replenishment demand: everything that left the shelf. It includes logged waste and unlogged waste, and anything else that is gone (a sale, a tray for a party, an unrecorded loss). It is not pure product usage. Days are at least one. A negative depletion (the count went up with no delivery) is not a rate. It is a data problem to show the manager, not a negative order.

**Waste is a separate component (OPINION).** In v0 it is not subtracted from depletion. Logged waste is reported on its own, for the explanation on the order line and for the cost report in section 7. Subtracting it from `average_daily_depletion` would under-order, because those cases are already inside the count-to-count gap.

**A later version that wants true consumed usage (OPINION, not v0).** True consumed usage = depletion minus logged waste. Expected waste is then added as its own term in the reorder math. Do one or the other, never both: do not subtract logged waste from depletion and also leave it inside `average_daily_depletion`. v0 does not compute consumed usage.

What the average does *not* separate (ASSUMPTION until we log it): theft, a catering tray that was not a normal day, a menu item that started or stopped, and unlogged waste. Those sit inside depletion. A strange interval is shown to the manager instead of quietly trusted.

Transfers between locations are not in the service yet (VERIFIED, `inventory_service/README.md`: moving stock between locations is not in that work). Until they exist, a count at one location is that location only.

---

## 4. Suggestion logic, in stages

### v0 — rules, no forecast

**OPINION.** These formulas, in this order. Every number the manager sees traces to a confirmed count, a receipt, or a manager-entered input: par, safety stock, shelf life, case size, vendor minimum, and days until delivery. Logged waste is not an input to these formulas in v0.

If `average_daily_depletion` is unknown, skip to the cold-start rule in section 9. Do not invent a daily rate.

1. **Days of supply.** `on_hand_now / average_daily_depletion`. This is a label on the line, not the order quantity.
2. **On-hand at delivery.** `projected_on_hand_at_delivery = on_hand_now + already_on_order − average_daily_depletion × days_until_delivery`. `already_on_order` is zero until a purchase-order record exists. A negative projection means the shelf runs out before the truck. Keep the negative number. Do not hide it.
3. **Reorder gap.** `target = par + safety_stock`. `raw_reorder = max(0, target − projected_on_hand_at_delivery)`.
4. **Spoilage cap.** `spoilage_cap = average_daily_depletion × shelf_life_days`. That is the most that should be on hand after delivery. `room_under_cap = max(0, spoilage_cap − projected_on_hand_at_delivery)`. `order_before_rounding = min(raw_reorder, room_under_cap)`. If `par + safety_stock` is itself above `spoilage_cap`, say so. The par is what to fix. Frozen and long-dated dry goods use a long shelf life, so the cap rarely binds. Produce and dairy are where it binds.
5. **Case rounding.** Round `order_before_rounding` up to the next `case_size`. If that rounded quantity would put `projected_on_hand_at_delivery + rounded_up` over `spoilage_cap`, round down to the next `case_size` instead. Show both numbers. If the result is above zero and still below the vendor minimum, show the conflict and let the manager choose. Do not raise the suggestion to the minimum. The number after this step is `suggested_order`.

Par, safety stock, shelf life, case size, vendor minimum, and the delivery calendar are manager inputs (ASSUMPTION: the shop can say these for the items they care about). The system does not look them up from a public catalog in v0.

### v1 — day of week and season

**OPINION, later.** A Monday count and a Friday count are not the same day. After several weeks of confirmed intervals, split the daily rate by weekday. A season or a known local event (a festival week, a school holiday) is a flag the manager can set, not a guess from the weather. v1 does not run until v0 has been accepted or edited for real items.

### v2 — forecasting

**OPINION, later.** A forecast model only after the pilot has real confirmed counts, receipts, and waste. Not in v0. Not trained on another shop's data. No vendor is recommended here.

---

## 5. What a manager sees

**OPINION.** One list, before they would normally write the order. Each line is one item. Each line has a suggested quantity, a reason in plain language, and a confidence. The manager accepts, edits, or rejects that line. Nothing is pre-accepted.

Confidence in v0 is a label, not a percent we measured (OPINION):

- **None** — no second confirmed count yet.
- **Low** — one interval between confirmed counts.
- **Medium** — three or more intervals, and the manager has not rejected this same cut twice.
- **High** — not used in v0.

### Worked example

Every quantity below is an **EXAMPLE**. It is not a shop we measured, not a price, and not a recommended par. The suggestion at the end of each item is the v0 formula's output, not a rounded story beside it. Waste is printed on the line and is not used in the arithmetic.

**Romaine hearts.** Manager-entered inputs for this EXAMPLE: par 4 cases, safety stock 1 case, shelf life 5 days, case size 2 cases, vendor minimum 2 cases, 2 days until delivery, nothing already on order.

| Step | Formula from section 4 | EXAMPLE result |
|---|---|---|
| Confirmed counts | on-hand 14 days ago, received since, on-hand now | 6, 12, and 4 cases |
| Depletion | 6 + 12 − 4 | **14 cases** |
| `average_daily_depletion` | 14 / 14 | **1 case/day** (ESTIMATE from these EXAMPLE inputs) |
| Logged waste, same 14 days | reported only, not subtracted | **1.5 cases** |
| Days of supply | 4 / 1 | **4 days** |
| On-hand at delivery | 4 + 0 − (1 × 2) | **2 cases** |
| Target | par + safety stock = 4 + 1 | **5 cases** |
| Raw reorder | max(0, 5 − 2) | **3 cases** |
| Spoilage cap | 1 × 5 | **5 cases** on hand after delivery |
| Room under the cap | max(0, 5 − 2) | **3 cases** |
| Before rounding | min(3, 3) | **3 cases** |
| Round up to the case | next multiple of 2 above 3 | **4 cases** |
| Cap check | 2 + 4 = 6, and 6 is over the cap of 5, so round down | **2 cases** |
| Vendor minimum | 2 is not below the minimum of 2 | no conflict |
| **Suggested order** | the number after rounding | **2 cases** |

The line the manager reads:

> Order 2 cases of romaine. That is 2 fewer than last week's EXAMPLE order of 4. Last week's order is not an input.
> Reason: replenishment demand is 1 case a day, and that rate already includes the 1.5 cases you logged as tossed. Those 1.5 cases are the waste report for this line. They are not subtracted. Par 4 plus safety stock 1 wants 5 on hand. At delivery you would have 2, a gap of 3. A 5-day shelf life caps on-hand after delivery at 5, and rounding the 3 up to a 2-case multiple would land at 6, over that cap. The formula rounds down to 2.
> Confidence: **low** (one 14-day window).

**Heavy cream, the other direction.** Same formulas. Manager-entered inputs for this EXAMPLE: par 3 cases, safety stock 1 case, shelf life 10 days, case size 1 case, vendor minimum 1 case, 2 days until delivery, nothing already on order. Logged waste in the window: 0 cases, reported as zero.

| Step | Formula from section 4 | EXAMPLE result |
|---|---|---|
| Confirmed counts | on-hand 7 days ago, received since, on-hand now | 5, 4, and 2 cases |
| Depletion | 5 + 4 − 2 | **7 cases** |
| `average_daily_depletion` | 7 / 7 | **1 case/day** |
| Logged waste | reported only | **0 cases** |
| Days of supply | 2 / 1 | **2 days** |
| On-hand at delivery | 2 + 0 − (1 × 2) | **0 cases** |
| Target | 3 + 1 | **4 cases** |
| Raw reorder | max(0, 4 − 0) | **4 cases** |
| Spoilage cap | 1 × 10 | **10 cases** |
| Room under the cap | max(0, 10 − 0) | **10 cases** |
| Before rounding | min(4, 10) | **4 cases** |
| Round up to the case | 4 is already a multiple of 1 | **4 cases** |
| Cap check | 0 + 4 = 4, which is not over 10 | **4 cases** |
| Vendor minimum | 4 is not below 1 | no conflict |
| **Suggested order** | | **4 cases** |

> Order 4 cases of heavy cream. The confirmed on-hand will be gone when the truck arrives.
> Reason: depletion is 1 case a day and waste logged this window is 0. Par 3 plus safety stock 1 wants 4 on hand at delivery, and the projection is 0. The shelf-life cap is 10, so it does not cut the 4. Case size is 1, so 4 stands.
> Confidence: **low**.

**No change, same formulas.** On-hand now 6, `average_daily_depletion` 1, 1 day until delivery, nothing already on order. Projected on-hand at delivery = 6 − 1 = 5. Par 4 plus safety stock 1 = 5. Raw reorder = max(0, 5 − 5) = 0. Suggested order = **0 cases**. Logged waste for the line = 0.

> Order nothing. On-hand at delivery equals par plus safety stock. No waste was logged on this item.
> Confidence: **low**.

---

## 6. Human approval

**OPINION, and it keeps an existing rule.** The AI drafts the list. A person decides. The AI never places the order, never sends it, and never contacts a vendor or a supplier. There is no "send" button in v0. The manager copies or writes the order the way they already do, after the list is settled. Connecting to a vendor is a later decision, and it is not this draft.

Each line stores:

- suggested quantity
- the manager's action: accept, edit, or reject
- the quantity they kept, if they edited
- who did it, and when
- the reason text and the confidence label that were on screen

Edits and rejections are the training signal for the people who own the product. They are not a license for the model to change the next order on its own. A repeated edit ("they always cut romaine by one case") is shown back as a question: "should the par change?" The par changes only when a person says so.

Who is allowed to accept a line that spends money is open (section 13). This draft's opinion: the person who confirms a count and the person who accepts an order need not be the same, and spending money is a manager action. That is not decided.

---

## 7. Waste, savings, and the feedback loop

**OPINION.** A short report beside the suggestion list, not a separate product.

- **Waste.** Sum of logged waste. Dollars only when the shop has given a cost per case. If cost is missing, show cases, not a made-up dollar figure.
- **Orders.** What was suggested, what was accepted, and the difference in cases. Dollars only with a cost on file.
- **Stockouts.** A person can mark "we ran out" on an item. We do not infer a stockout from a photo. A confirmed count of zero is also shown, labelled as a zero count, which is not proof the item 86'd during service.
- **Time.** Not claimed. Timing the count is part of observation, which is James's plan. Timing the order is "how long the review took," and we do not have that measurement (ASSUMPTION).

**Feedback loop (OPINION).**

- They followed the suggestion and still tossed product. The par or the shelf life is too high. Ask, do not auto-lower it.
- They followed the suggestion and ran out. Depletion was higher than this rate, safety stock was thin, or a one-off day happened. Ask.
- They rejected the same cut twice. Stop repeating it until a new confirmed interval or a new waste log exists.
- They edited the quantity the same way three times. Offer a par change. They decide.

The operator notes already want a signed statement of beginning, purchases, waste, and ending (VERIFIED, [`docs/food_industry_operator.md`](../food_industry_operator.md)). This report is a step toward that statement. It is not that statement.

---

## 8. Proving it in the pilot

**OPINION.** Do not turn suggestions on the first day and then call the waste "improved."

1. For 2 to 4 weeks, suggestions stay off. The shop confirms counts, logs receiving, and logs waste the way they are willing to. That window is the baseline: waste in cases (and dollars if they have cost), what they ordered, stockouts they mark, and the time they spend building the order if they are willing to note it.
2. Turn suggestions on for a following window of the same length, on the same menu, and say so in the log if a holiday or a catering week landed in either window.
3. Compare the two windows in the report. A single good week is not a result.

No savings number is claimed in this draft. There is no pilot shop measurement in the repo for waste dollars (ASSUMPTION: we do not have one).

The build plan already has a per-business switch for count suggestions (VERIFIED, `ai_suggestions_enabled` in [`INVENTORY_BUILD_PLAN.md`](../research/inventory/INVENTORY_BUILD_PLAN.md) INV-17). Order suggestions need their own switch so counting can run while ordering stays off during the baseline. That switch is not built (OPINION).

---

## 9. Cold start

**OPINION.** Week 1 has no depletion, because depletion needs two confirmed counts.

- **During the pilot baseline,** the list is empty on purpose. The screen says that suggestions are off while the shop builds a baseline. It still accepts counts, receipts, and waste logs.
- **If a shop turns suggestions on with no history,** the reorder formula cannot run. The only honest line is a par fill: `max(0, par + safety_stock − confirmed_on_hand)`, still capped by the shelf life they entered, still rounded to the case, confidence **none**. The reason says "no depletion yet. This is your par plus safety stock, not a forecast." Waste is still not subtracted.
- **No waste sentence** until waste has been logged. The romaine line in section 5 cannot appear in week 1.
- **Do not copy another shop's depletion** into this shop.

---

## 10. Data sketch

Proposal only. No migration, no new table in the repo, no change to `inventory_service/`.

Possible additive tables, all per business, all isolated the same way tenant data already is (VERIFIED that tenant isolation is the rule in `inventory_service/README.md` and in [`FOUNDATION.md`](../../FOUNDATION.md)):

| Possible table | What a row holds |
|---|---|
| `par_levels` | Item, location, par, safety stock, shelf-life days, case size, vendor minimum, who set it, when |
| `waste_logs` | Item, quantity, unit, reason (spoiled, dropped, over-prepped, other), who logged it, when. Append-only. |
| `depletion_estimates` | Item, window start, window end, depletion, `average_daily_depletion`, logged waste in that window (reported, not subtracted), how many confirmed counts, a flag if the interval looked wrong |
| `order_suggestions` | One list for one order day. Status: draft, reviewed. Created by the rules, never by a send-to-vendor action. |
| `order_suggestion_lines` | Item, suggested quantity, reason, confidence, action (accept, edit, reject), final quantity, who, when |

Possible events, if the Hive is used later: "an order list was reviewed" and "a waste row was logged." Payload should follow the existing rule that the Hive carries ids and hashes, not quantities, prices, or photos (VERIFIED, [`INVENTORY_BUILD_PLAN.md`](../research/inventory/INVENTORY_BUILD_PLAN.md) N5, and [`FOUNDATION.md`](../../FOUNDATION.md)). That event shape is not designed here.

Receiving can stay the receive operation that already exists, until a real invoice document is worth storing. Do not invent a second receiving path in this draft.

---

## 11. Risks

| Risk | What can go wrong | What this draft does about it |
|---|---|---|
| Bad reads | A photo or a model flags a change that did not happen, or misses one that did | Order math ignores it until a person confirms a count (D-INV-03, PR #65, open). James owns how the flag is captured. |
| Menu changes | An item stops selling and the old daily rate keeps ordering it | A manager can mark a menu change. Until they do, a sharp drop should show as a strange interval, not a silent new rate (OPINION). |
| Events and holidays | One busy weekend looks like a new normal | The baseline and the comparison window must name those weeks. v0 does not seasonally adjust (OPINION). |
| Vendor minimums | The smallest legal order is more than the shelf life can use | Show the conflict. Do not auto-buy the minimum (OPINION). |
| Trust | A wrong "order less" that causes an 86, once, and they stop looking | Every line has a reason and an edit. Repeated rejections stop the nag. Confidence stays low until there is history (OPINION). |
| Double-counting waste | Subtracting tossed cases from `average_daily_depletion`, which already includes them, or doing that and also adding expected waste | Section 3 forbids both in v0. Waste is reported beside the line. A later consumed-usage version may subtract logged waste only if expected waste is then added on its own, never both. |
| Photo privacy | People in frame, how long a photo is kept | Not decided here. The build plan already flags face blur, retention, and a worker notice as a human decision (VERIFIED, INV-04 in [`INVENTORY_BUILD_PLAN.md`](../research/inventory/INVENTORY_BUILD_PLAN.md)). James's observation plan and that decision own it. This draft does not store a photo on an order line. |

---

## 12. Candidate tasks

For James and Robbie to consider adding to the build plan later. These are not INV tasks. This draft does not edit the plan. Owner for each, if they add it: unassigned (humans assign; any AI may claim).

| Candidate | Depends on |
|---|---|
| A waste log a person can write, append-only, per business | Human-confirmed item list. Does not depend on photos. |
| Par, shelf life, case size, vendor minimum, and delivery-day fields a manager can set | The same item list. |
| Depletion estimates from two or more confirmed counts plus receiving | Count drafts on `main` (PR #61) and a receive record. D-INV-03 merged if they want that policy in force first (PR #65, open). |
| v0 order-suggestion list, rules only, with reason and confidence | Depletion estimates, par and safety stock, and the shelf-life cap. Waste stays a separate report. |
| Review screen: accept, edit, reject, stored per line | The suggestion list. No vendor contact. |
| A switch that keeps order suggestions off during the baseline | The review screen. Independent of the count-suggestion switch. |
| Baseline report: waste, orders, marked stockouts, across two windows | Waste log, and the shop actually using it for 2 to 4 weeks. |
| v1 weekday split | Several weeks of confirmed intervals after v0. |
| POS sales as an optional input | A live POS connection, which [`FOUNDATION.md`](../../FOUNDATION.md) says is not built. |
| Anything about photos, the store map, capture timing, or glasses versus phone | James's observation plan. Not a candidate of this draft. |

---

## 13. Open decisions for James and Robbie

1. Is "order more of this and less of that, because of waste" the advantage you want the product to stand on? This draft says yes, as Robbie's proposal. It is not decided.
2. James's observation plan owns photos, the map, timing, and glasses versus phone. Please treat section 2's list as input only.
3. Must D-INV-03 (PR #65) be merged before any order suggestion is built?
4. Does "par" mean on-hand after the delivery, or on-hand on the morning of the order? This draft uses on-hand after delivery, inside a shelf-life cap.
5. When the case size rounds up past the shelf-life cap, is the default round-down, or "stop and ask"?
6. When the vendor minimum cannot be used before it spoils, block it, or warn and allow?
7. Who may accept an order line: any signed-in person, or a manager only?
8. Is the pilot baseline 2 weeks or 4?
9. Where does cost per case come from, if the waste report is allowed to show dollars?
10. Is POS in or out for the first year? This draft leaves it out of v0.
11. Should a reviewed order list emit a Hive event at all, given the event cannot carry quantities?

---

**Bottom line:** the count tells us what left. The order suggestion tells the manager what not to buy again, and what they are about to run out of. A person accepts every line. Nothing is sent to a vendor. James decides how we see the stock. This page is only what we do after that.
