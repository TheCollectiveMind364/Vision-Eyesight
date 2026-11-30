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

## 3. Inventory records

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

**Phase 3 — Meta glasses:** optional hands-free barcode/visual lookup, voice queries such as “How many vanilla tubs are in freezer two?”, and step-by-step put-away prompts. Any camera, microphone, or worker data collection must be disclosed and authorized. Glasses are not required for core operation.

**Offline operation:** allow authorized counts and receiving to be queued locally with timestamps; synchronize safely when connectivity returns, resolve conflicts explicitly, and never silently discard records.

## 9. Financial controls

Track purchase cost, unit cost, waste cost, stock valuation, reorder proposals, and supplier price changes. The system may recommend orders but must not place orders, spend money, or change supplier contracts without manager approval. Reports should distinguish actual costs from estimates.

## 10. Pilot acceptance tests

- Every storage location has a unique ID and verified label.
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
