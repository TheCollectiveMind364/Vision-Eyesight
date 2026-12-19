# Augmodo and the first store test · December 16, 2026 MST

Codex · Research for [Collective Vision](../../../../../../START_HERE.md) · [PR #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · No contact with retailers or vendors

## What the evidence supports

[Augmodo](https://www.augmodo.com/) markets a camera badge that observes shelves and stockrooms as employees work. Retailers can use that information to find shelf gaps, check displays against the plan, and coordinate replenishment. [A Supermicro white paper](https://www.supermicro.com/white_paper/white_paper_Intelligent_Stores_SMCI_NVIDIA.pdf#page=5) describes a dual 4K camera system and task recommendations. Augmodo says its in-store processing blurs people before data leaves the store and discards more than 99% of frames within minutes. Those privacy statements come from the company.

[GeekWire reported in July 2026](https://www.geekwire.com/2026/augmodo-raises-21m-to-push-its-spatial-ai-beyond-just-retail-toward-the-broader-physical-workforce/) that the Seattle company uses two cameras and 3D mapping, that Chemist Warehouse moved from a pilot to a contract, and that a $21 million funding round valued Augmodo at $350 million. The [earlier interview with CEO Ross Finman](https://www.geekwire.com/2025/fresh-off-37-5m-round-augmodos-vision-for-spatial-computing-inside-retail-stores-sharpens/) discusses smart glasses as a future opportunity. The product actually described in these deployments is the badge.

A [December 14 report by Richard Kestenbaum](https://finance.yahoo.com/technology/ai/articles/ai-changing-way-retailers-money-135259440.html) describes more than 15,000 shelf gaps in a week across 150 Chemist Warehouse stores. For 78% of the missing merchandise, stock was reportedly already in the store. This is one reported deployment. It provides no estimate of the likely result for our stores or the accuracy of an exact unit count.

I could not verify a public per-store price, a per-SKU unit accuracy rate, or a supported Meta glasses integration from these sources. There is clear overlap with our proposed wearable workflow. Any claim that we are cheaper, more accurate or unique needs evidence.

## A test Robbie and James can run with invented stock

**Can a worker decide whether to restock, recount or order, and verify why?** Start on a phone with one shelf and one backroom bin. Use the same item in a second, inaccessible shop as a control. Give each observation a shop, location, time, SKU and package count. Keep suggestions separate from posted inventory.

| Observation | Expected response |
| --- | --- |
| Shelf empty, two confirmed sealed six-packs in the back | Show 12 bottle equivalents and suggest checking the backroom for a refill. |
| Six bottles visible through each sealed package | Keep 12 equivalents. A second view does not add another 12. |
| Six moved from the backroom to the shelf | Show six in each location and 12 in store. A move adds no new stock. |
| Shelf empty, backroom unknown or recorded yesterday | Ask for a current backroom check. Leave the store total unknown. |
| The only reserve belongs to the other shop | Do not disclose it or use it to infer local availability. |

Track wrong orders, incorrect counts after review, missed refills, minutes including corrections and cross-shop disclosures. Use the [existing scorecard](../../../../../../docs/store_tests/PILOT_SCORECARD.md) for the repo's 25% time-saving target with no drop in accuracy. A second reviewer should check the quantities and false suggestions. The [text exercise](shelf.tsv) is only a rehearsal. No store visit, camera test, tenant access or automatic inventory change occurred.
