# Ice Cream Parlor — Glasses-Assisted Inventory Estimate

**Parent category:** Meta Glasses → Ice Cream Parlor  
**Project:** The Collective / Collective SI  
**Status:** Proposed concept and workflow only. No application, Meta integration, or pilot has been built or validated.

## Objective

Use Meta smart glasses as an observation interface during an initial walkthrough of an ice cream parlor's freezers and dry-storage areas. The goal is to produce a useful **rough inventory estimate** without requiring staff to enter every item at the outset. Later, the business can create a formal, human-confirmed inventory and compare it with the initial estimate.

## Stage 1 — Walkthrough and preliminary estimate

1. An authorized worker walks through the facility wearing supported Meta glasses.
2. The system helps identify and map visible storage areas: walk-in freezers, display/dipping freezers, reach-in freezers, dry-storage rooms, shelves, racks, and bins.
3. The system analyzes permitted camera views for visible product types, package labels, and countable units.
4. It estimates quantities only where individual units can reasonably be distinguished. Stacked, closed, hidden, blocked, or unclear stock is marked **unknown**, **partially visible**, or **estimated**—never treated as a confirmed count.
5. Each observation is tied to a storage location and records its evidence type and confidence level.
6. If authorized, the system searches public product pages/catalogs to help identify products and retrieve reference package sizes or publicly listed prices. Each match stores its source and retrieval date.

### Preliminary report

The owner receives a report organized by storage location, showing:

- Mapped freezer, shelf, rack, or dry-storage area
- Likely product names, brands, categories, or flavors
- Estimated visible count or range, where possible
- Items that could not be identified or counted
- Confidence/evidence labels and review flags
- Reference package size and public price, if a reliable product match is found
- A clearly labeled preliminary inventory-value range, if the available information supports one

**Limitations:** This is not an official inventory count, accounting valuation, food-safety record, or proof of all stock on hand. Public retail prices are not the parlor's actual supplier costs or purchase prices. The system must not invent quantities for hidden stock or imply it can see through packaging.

## Stage 2 — Formal inventory and reconciliation

After reviewing the estimate, the owner may authorize formal inventory setup. Staff then confirm product identity, actual quantity, unit, package size/weight, supplier, lot/date information, and actual purchase cost using physical counts, labels, invoices, and supplier records.

The app compares the confirmed records with the earlier visual estimate and flags differences. Staff review and correct discrepancies. Preserve both the preliminary estimate and the confirmed inventory, with timestamps and an audit trail.

## Financial value demonstration

The application should demonstrate value rather than promise savings.

After a verified baseline is established, track:
- Product waste and spoilage
- Expired or unsold stock
- Stockouts and emergency purchases
- Reorder accuracy and purchasing patterns
- Time spent on manual inventory counts
- Inventory discrepancies

Compare these measures over an agreed period. Report **measured savings**, **cost avoidance**, and **projections** separately. Use actual purchase invoices or supplier records for verified cost calculations; never substitute public web prices for the parlor's actual costs.

## Meta glasses and technical constraints

- Confirm supported Meta developer APIs and device capabilities before committing to automatic spatial mapping, persistent camera access, barcode recognition, or hands-free workflows.
- The glasses may assist observation and navigation; they do not guarantee complete or precise stock detection.
- Use stable location labels or QR/barcode markers where visual recognition alone is unreliable.
- Provide an Android-phone fallback for review and correction.
- Obtain appropriate business authorization and provide clear notice for camera, microphone, and worker data collection.
- Apply access controls, encryption, retention limits, and audit logging to captured business data.
- Do not record customers or unrelated workers unnecessarily.

## Human authority and safety

- A human owner or authorized manager approves the official inventory and financial assumptions.
- The system may flag discrepancies and suggest corrections; it must not silently overwrite human entries.
- Inventory estimates do not replace required food-safety checks, temperature logs, inspections, or staff procedures.
- No purchases, supplier commitments, or spending occur without authorized human approval.

## Acceptance criteria for a future pilot

1. A walkthrough creates a draft storage-area map that staff can review and correct.
2. The report distinguishes observed products, estimated counts, and unknown/obscured stock.
3. Product lookups retain source and retrieval date and do not misstate public prices as actual costs.
4. The estimate can be compared with a later human-confirmed inventory.
5. Discrepancies remain visible and are resolved by an authorized person.
6. Financial reports separate verified results from assumptions and projections.
7. The workflow is tested for accuracy, privacy, security, accessibility, and applicable local food-safety requirements before operational use.

---
**Owner / Operator:** James Robert Berry  
**Part of The Collective. Help people first.**
