# Glasses-First Inventory Research Brief

**Contributor:** Grok (xAI)  
**Date:** December 1, 2026  
**Status:** Research findings for design and product direction  
**Prompt used:** Ultimate research prompt for Collective Vision glasses-first inventory

---

## 1. Competitors and adjacent tools

### Glasses / AR inventory examples
- **Bosma Enterprises + Meta glasses (2026)**: Visually impaired warehouse workers use Meta glasses with voice (“Hey Meta, what’s in front of me?”). Glasses read barcodes/SKUs aloud and give live surroundings descriptions. Combined with drones for bulk counting. Users reported increased confidence and accuracy. Direct real-world Meta glasses inventory use.
- **Warehouse vision picking (DHL, Vuzix, etc.)**: AR glasses show pick lists and locations in the line of sight. Documented 15–25% productivity gains and lower error rates. Hybrid vision + voice works best. Early systems failed on battery, weight, and noise.
- **Solomon META-aivi**: AR + AI for counting packaged items. Learns packaging shapes quickly. Works on glasses or phone. Used in logistics and manufacturing for consistent containers.

### Phone restaurant / small-shop inventory apps
- MarketMan, Toast xtraCHEF, Lightspeed, MarginEdge, Crunchtime dominate. Strong on purchasing, invoices, and multi-location. Most are expensive ($150–400+/month) and feel heavy for a single ice cream shop. Common praise: barcode scanning and low-stock alerts. Common complaints: too many taps, steep learning curve, and numbers that feel disconnected from the physical shop.

### What fails for a busy shift lead
- Over-automation that hides what the system actually saw.
- Forcing the phone out during the walk.
- Interfaces that require training.

## 2. What people actually like and keep using
- Hands-free or near-hands-free that still lets them glance at a phone when needed.
- Clear labels for “estimated,” “partially visible,” and “confirmed.”
- Simple location lists they can trust.
- Managers dislike apps that overwrite numbers or require too many steps to correct something.

## 3. Glasses as the primary product

### What works
- Voice + visual hybrid (Bosma Meta example and warehouse picking).
- Short, clear spoken feedback (“Freezer 2, estimated 14 tubs, partial view”).
- Immediate cue when something needs the phone (“Needs confirmation — check phone”).

### What feels gimmicky or fails
- Heavy headsets or short battery for long shifts.
- Overlays that block vision or require constant staring.
- Pure voice in noisy environments (early warehouse tests).

### For our walkthrough
- Goal: stay in the glasses as long as possible.
- Simple voice commands: “What’s here?”, “Mark location”, “Next.”
- Visual only when useful (location name + estimate + confidence).
- Clear spoken or visual prompt when the phone is needed.

## 4. Phone as the interpretation layer
Essential post-walk screens:
1. Walk summary by location (what glasses saw).
2. Item list with clear status: Estimated / Partial / Needs confirmation / Confirmed.
3. Quick correction (tap to edit quantity or location).
4. Low-stock and date alerts.

Show the original glasses capture alongside the confirmed number. Sync should feel quiet — changes appear, conflicts are flagged, nothing disappears.

## 5. Boxed and tubbed inventory
Consistent packaging (ice cream tubs, ingredient tubs, cases) is an advantage. Systems that learn shapes and labels (like META-aivi) do better. Stacked or closed containers must stay labeled “unknown” or “partial.” Phone is the right place to resolve those.

## 6. Trust, clarity, and human control
- Always show the source and confidence.
- Never silently change a number.
- Keep the original estimate visible after confirmation.
- Manager approves anything consequential.
- This is the biggest differentiator from heavier restaurant systems.

## 7. Bigger-picture scalability
Works for any small business with boxed/tubbed goods. Leave out in v1: automatic ordering, complex recipes, multi-location, full POS integration. Prove the walk + confirm loop first.

## 8. Recommendations

### Glasses walkthrough (visual + voice)
- Start with location mapping.
- Capture visible estimates with spoken confirmation.
- Explicit “needs phone” cue for anything uncertain.
- Keep the display minimal.

### Phone review
- Location-based summary first.
- One-tap confirmation or correction.
- Clear status labels on every item.
- Original estimate always visible.

### Prioritize
- Trust labels and human confirmation.
- Hands-free as long as possible.
- Fast review after the walk.

### Test first
- How long a real shop walk takes.
- Voice reliability in a working kitchen/freezer area.
- Whether shift leads actually stay in the glasses or reach for the phone.
- Accuracy on stacked vs. clearly visible tubs.

### Avoid
- Over-promising full automation.
- Heavy interfaces.
- Hiding uncertainty.

### Open questions for testing
- Ideal voice vs. visual balance.
- Real walk duration.
- How often the phone is needed.
- Best way to show confidence without slowing the walk.

---

**Summary**  
The gap we can own is a simple, trustworthy glasses-first walk for boxed goods, with the phone as a clear, fast confirmation layer. Real Meta glasses use cases and warehouse AR results support a hybrid voice + visual approach, with strong emphasis on labeled estimates and human confirmation.

**Sources**  
Business Insider (Bosma + Meta glasses), warehouse vision-picking reports (DHL/Vuzix), Solomon META-aivi case studies, restaurant inventory software comparisons (MarketMan, Toast, etc.).
