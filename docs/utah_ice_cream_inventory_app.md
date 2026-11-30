# Utah Ice Cream Parlor — Inventory & Storage Application

**Project:** The Collective / Collective SI  
**Status:** Proposed functional specification; no operational deployment or regulatory approval is implied.  
**Platform direction:** Android-first, with optional Meta smart-glasses interface in a later phase.

## 1. Purpose

Build an inventory and storage-control application for an ice cream parlor in Utah. The first release focuses on knowing what the business has, where it is stored, how much remains, when it expires or should be rotated, and whether storage equipment needs attention.

The application is an operational record and alerting aid. It does not replace required food-safety procedures, calibrated thermometers, employee training, management judgment, or inspections.

## 2. Storage locations

Each physical storage area receives a unique location ID and label:

- Walk-in and reach-in freezers
- Ice cream dipping/display freezers
- Back-room frozen storage
- Dry shelves and dry-storage rooms
- Optional refrigerated storage, if used

Each freezer record should include equipment ID, location, target range configured by the operator/manufacturer and applicable food-safety rules, sensor/thermometer source, last verified reading, alert status, maintenance notes, and responsible role.

Each dry-storage location should include shelf/bin ID, permitted product categories, stock limits if useful, and inspection notes.

### Spatial mapping workflow using Meta glasses

The glasses should help create a digital map of the physical storage areas before inventory is entered:

1. An authorized worker walks the area and uses the glasses camera/voice interface to capture the layout of freezers, shelves, racks, aisles, and bins.
2. The app creates a draft floor/storage map with named areas and proposed location IDs. It should use visible labels or attachable QR/barcode markers as stable location anchors; visual recognition alone may not reliably identify the same shelf on every visit.
3. A worker reviews and confirms each mapped location on the Android phone or supported glasses interface. Uncertain or obstructed locations stay marked **Needs confirmation**.
4. The approved map becomes the location list used by inventory records. Staff can then select or scan the exact freezer, shelf, or bin when entering stock.

The map is an operational layout, not a certified building plan, fire-evacuation map, or safety inspection. The exact spatial-mapping capabilities available through Meta's supported developer interfaces must be tested before promising automatic room-scale mapping. A camera walkthrough may assist with mapping, but must not be represented as precise measurement without a validated measurement method.

## 3. Inventory records

### Preliminary visual inventory estimate — no item-by-item entry

The first visit is a **discovery/estimate stage**, not the official inventory setup. The goal is to give the owner a useful rough picture before staff spend time entering and categorizing every item.

1. A worker walks the freezers and dry-storage areas wearing supported Meta glasses. The app captures permitted views and organizes observations by mapped storage location.
2. Computer vision may identify visible product types, package labels, and countable units. It may estimate visible quantities only where individual units can reasonably be distinguished.
3. The system records estimates with a confidence level and an evidence label: visually counted, label recognized, partially obscured, or not observable. It must mark closed containers, stacked/hidden stock, and uncertain quantities as unknown or estimated—not pretend to see through them.
4. With an authorized internet lookup, the app may match visible brand/SKU/product details to public product pages or catalogs. It can collect reference package sizes and publicly listed prices, with source and retrieval date. Public web prices are comparison estimates, not proof of what this shop paid or what its supplier currently charges.
5. The owner receives a preliminary report by storage area: likely product categories, estimated visible counts or ranges, identified products, unknowns, and an estimated inventory-value range. The report must clearly separate confirmed facts from visual estimates and public-price assumptions.

No worker is required to enter the complete inventory during this first walkthrough. The system must not treat the estimate as an official count, accounting value, food-safety record, or verified stock position.

### Official inventory setup and reconciliation

After the owner reviews the preliminary report, staff can choose to move into the formal inventory stage. They then confirm product identities, units, actual quantities, package sizes/weights, suppliers, lot/date details, and actual purchase costs using packages, invoices, supplier records, or physical counts. The app compares this verified data with the earlier visual estimate and highlights differences for human review. The official inventory becomes the reconciled, human-confirmed record; the preliminary estimate remains available for comparison and is never silently overwritten.


For each product or ingredient, capture:

- Product name and category (ice cream flavor, mix-in, cone, topping, packaging, cleaning supply, etc.)
- Supplier and SKU/barcode where available
- Unit of measure and pack size
- Quantity on hand and reorder threshold
- Storage location and shelf/bin
- Lot or batch number when supplied
- Received date and best-before/use-by date when applicable
- Allergen information from the supplier label/specification
- Opened date and discard date when required by the product or procedure
- Cost per unit and last purchase price, with role-based access

Support barcode scanning, manual entry, purchase/receiving entry, stock counts, waste/spoilage records, transfers between locations, and adjustment reasons. Never silently overwrite inventory history.

### Initial human data entry and computer cross-check

After the storage map is confirmed, staff enter the product details for the first inventory setup. The form should support:

- Quantity/count and unit (each, case, tub, bag, box, pound, ounce, etc.)
- Package size, net weight, gross weight where relevant, and dimensions (length, width, height)
- Product name, brand, flavor/type, SKU/barcode, and supplier
- Storage location from the confirmed map
- Lot/batch and date information where applicable

The app then performs a **verification pass**. It can compare the entry with barcode/catalog data, supplier product specifications, package-label text or images, expected units, and prior records. It should flag impossible unit combinations, missing values, duplicate products, unusual size/weight differences, and counts that conflict with the last verified count or a receiving record.

The computer must not silently change a worker's entry or claim it physically measured an item when it only read a label or inferred from an image. Every field should show its source and confidence (for example: worker-entered, barcode/catalog match, label read, or system-calculated).

When values disagree, create a discrepancy record showing the entered value, comparison value, source, and reason for the flag. Mark it **Needs human review**. An authorized worker checks the actual package or recounts the stock, enters the correction, and records the reason. For consequential changes, a manager approves the correction. Preserve the original entry and full audit history.

## 4. Core workflows

1. **Receive delivery:** scan or select items, enter quantities, lot/date details, supplier, and assigned storage location.
2. **Put away:** guide staff to the correct freezer, shelf, or bin; record the placement.
3. **Count stock:** perform quick cycle counts by storage location; flag discrepancies for review.
4. **Use or sell:** optionally integrate with a point-of-sale system later to decrement stock from recipes or sales. Do not assume POS access exists.
5. **Reorder:** calculate suggested purchase quantities from on-hand stock, par levels, lead times, and recent usage. A manager approves orders.
6. **Waste and adjustment:** record reason, quantity, date, and staff role; require manager review for material adjustments.
7. **Rotate stock:** show earliest applicable date first (FEFO—first-expiring, first-out), while respecting product labeling and safe handling.
8. **Equipment check:** record readings and inspection/maintenance actions for each freezer.

## 5. Food-safety and compliance guardrails

- Configure alerts using the applicable Utah rule, product label/manufacturer requirements, and the establishment's approved food-safety procedures. Do not assume one temperature setpoint is suitable for every frozen product or piece of equipment.
- Utah's Food Protection Rule R70-530 incorporates the 2022 FDA Food Code with stated exclusions; confirm the current rule and the establishment's regulator before launch: https://adminrules.utah.gov/Rule/171
- Utah guidance and rules include requirements for frozen foods to remain frozen and cold time/temperature-control-for-safety foods to be held at 41°F or below in applicable contexts. The app must not treat an inventory count or a sensor alert as proof that food is safe: https://epi.utah.gov/wp-content/uploads/R392-105-Agritourism-Food-Establishment-Sanitation.pdf
- Record actual readings, timestamps, unit, device/source, employee confirmation, corrective action, and manager sign-off where the establishment's procedure requires them.
- A sensor failure, missing reading, or missed check must create a visible exception—not a fabricated normal reading.
- The app may prompt staff to isolate affected stock and follow the establishment's written corrective-action procedure. It must not automatically declare food safe, order disposal, or restart equipment.
- Keep food inventory separate from chemical, cleaning, and personal-item storage records; prevent unsafe co-storage through configurable location rules.
- Validate retention periods and required logs with the local health department and the establishment's certified food protection manager. Do not hard-code a retention period without confirming the applicable rule.

## 6. Roles and permissions

- **Owner/admin:** locations, users, suppliers, settings, integrations, exports, and financial cost visibility.
- **Manager / food-safety lead:** approve adjustments, review alerts, close corrective actions, and review reports.
- **Staff:** receive stock, count, move, and record waste within assigned permissions.
- **Read-only auditor:** view permitted records and export approved logs.

Use individual accounts, least-privilege access, multi-factor authentication where available, audit logs, and prompt removal of access when employment ends. No covert employee location or productivity surveillance is part of this application.

## 7. Dashboards and alerts

- On-hand inventory by freezer, shelf, and category
- Low-stock and suggested reorder list
- Products approaching their recorded dates
- Missing counts, unexplained variances, and unrecorded transfers
- Freezer temperature exceptions, sensor offline status, and overdue checks
- Waste/spoilage by product and reason
- Inventory valuation and purchase-cost trends, restricted to authorized roles

Alerts should identify the location, item/equipment, observed value, timestamp, source, and required human follow-up. Escalation settings are configurable by the business.

## 8. Android and Meta-glasses roadmap

**Phase 1 — Android phone:** sign-in, role permissions, barcode/camera scanning, inventory search, receiving, counts, stock movement, waste logging, equipment-check forms, and notifications.

**Phase 2 — integrations:** evaluate POS, supplier invoices, accounting, and Bluetooth/IoT temperature sensors. Each integration requires a security review, supported API confirmation, and explicit business authorization.

**Phase 3 — Meta glasses:** guided storage-area walkthrough and draft location mapping; visual recognition of visible products and countable units for a clearly labeled preliminary estimate; optional web lookup of identified product specifications and public reference prices; and voice queries such as “What products appear to be in freezer two?” The glasses are an observation interface, not a guarantee of complete stock detection. Staff later establish the official inventory through physical confirmation and records. Any camera, microphone, or worker data collection must be disclosed and authorized. Glasses are not required for core operation.

**Offline operation:** allow authorized counts and receiving to be queued locally with timestamps; synchronize safely when connectivity returns, resolve conflicts explicitly, and never silently discard records.

## 9. Financial controls

Track preliminary estimated inventory value separately from verified inventory value. For verified reporting, use actual purchase invoices, supplier records, or confirmed unit costs—not public retail prices as a substitute. After a baseline period, compare recorded waste, emergency purchases, stockouts, expiry losses, and time spent on manual counts against later periods. Report measured savings only when supported by records; label projections and assumptions separately. The system may recommend orders but must not place orders, spend money, or change supplier contracts without manager approval.

## 10. Pilot acceptance tests

- Every storage location has a unique ID and verified label.
- A glasses-assisted walkthrough can create a draft map; a worker can confirm, correct, and approve each location before inventory use.
- A preliminary visual inventory report can be generated without item-by-item manual entry, with uncertainty and hidden/obscured stock clearly identified.
- Public web lookups record product match, source, and retrieval date and remain separate from the shop's actual supplier costs.
- Formal inventory reconciliation preserves the preliminary estimate and the later human-confirmed count for comparison.
- Initial item measurements and counts can be entered by staff, with the source of each value recorded.
- Automated checks can identify seeded discrepancies, explain the comparison source, and route them to human review without overwriting the original entry.
- A staff member can receive, locate, count, transfer, and record waste for an item.
- Inventory changes retain user, timestamp, reason, and prior/new quantity.
- Low-stock, date, and equipment exceptions are tested with simulated data before live alerts.
- Missing sensor data is displayed as unknown/offline, never normal.
- Role permissions prevent staff from viewing restricted cost data or changing admin settings.
- Offline entries synchronize without duplication or silent loss.
- Exported records reconcile to the in-app audit history.
- Food-safety manager and relevant Utah regulator review the configured procedures before operational use.

## 11. Open decisions

- Parlor name and Utah city/county (needed to identify the correct local health department).
- Number and type of freezers and dry-storage locations.
- Product catalog, units, suppliers, and current count method.
- Whether a POS system is used and which one.
- Whether temperature sensors already exist or readings will initially be entered manually.
- Who will use the app and which roles may approve adjustments and purchasing.

**Owner / Operator:** James Robert Berry  
**Governance:** The Collective's human owner retains approval over deployments, integrations, spending, and consequential operational changes.


## 12. Mapping and verification design principle

**Map first, enter data second, cross-check third, human-correct fourth.** The computer is a validation assistant, not the authority on physical stock. It may identify likely errors and reconcile trustworthy reference data, but a person confirms actual quantities and resolves discrepancies. Keep a timestamped audit trail of the original entry, automated flags, human correction, and any required manager approval.


## 13. Two-stage value demonstration

**Stage A — Quick estimate:** show the owner an initial, clearly qualified estimate of visible stock and possible retail/reference value. Show unknowns and confidence; do not represent it as verified inventory or actual business asset value.

**Stage B — Verified baseline and measured results:** after formal setup, establish confirmed quantities and actual acquisition costs. Over an agreed measurement period, track waste, expired stock, stockouts, emergency purchases, reorder accuracy, and staff time. Compare the results with a documented baseline and report the financial effect. Avoid promising savings in advance; distinguish measured savings, cost avoidance, and projections.


## 14. Theoretical facility layout — initial location register

This is a conceptual layout for planning and software prototyping only. It is **not to scale** and does not assert the actual positions, dimensions, doors, aisles, or adjacencies of the Utah parlor. The actual facility must be walked and mapped before the map is treated as accurate.

### Initial named zones

| Location ID | Display label | Type |
|---|---|---|
| FRZ-01 | Freezer 1 | Freezer |
| FRZ-02 | Freezer 2 | Freezer |
| FRZ-03 | Freezer 3 | Freezer |
| FRZ-04 | Freezer 4 | Freezer |
| CTR-FRZ-01 | Counter Freezer 1 | Counter/display freezer |
| CTR-FRZ-02 | Counter Freezer 2 | Counter/display freezer |
| DRY-01 | Dry Storage Room 1 | Dry storage |
| DRY-02 | Dry Storage Room 2 | Dry storage |
| CLST-01 | Storage Closet | Storage closet |

### Conceptual block diagram

```text
                 THEORETICAL FLOOR PLAN — NOT TO SCALE

+----------------------+   +----------------------+
| FREEZER 1            |   | FREEZER 2            |
| FRZ-01               |   | FRZ-02               |
+----------------------+   +----------------------+

+----------------------+   +----------------------+
| FREEZER 3            |   | FREEZER 4            |
| FRZ-03               |   | FRZ-04               |
+----------------------+   +----------------------+

+----------------------+   +----------------------+
| COUNTER FREEZER 1    |   | COUNTER FREEZER 2    |
| CTR-FRZ-01           |   | CTR-FRZ-02           |
+----------------------+   +----------------------+

+----------------------+   +----------------------+
| DRY STORAGE ROOM 1   |   | DRY STORAGE ROOM 2   |
| DRY-01               |   | DRY-02               |
+----------------------+   +----------------------+

             +----------------------+
             | STORAGE CLOSET        |
             | CLST-01               |
             +----------------------+
```

The diagram deliberately does not imply that these zones are physically adjacent or in this order. During the real walkthrough, the glasses-assisted mapping workflow will capture their actual positions, entrances, aisle relationships, shelves/bins, and stable QR or visual location markers. Staff will confirm the draft map before it is used operationally.
