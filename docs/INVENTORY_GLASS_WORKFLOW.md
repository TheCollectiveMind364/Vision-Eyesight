# Inventory Assistant — Glasses and Business Workflow

**Status:** Product requirements draft. Needs pilot-business input.

## 1. User outcome

A worker should be able to walk through a stock area, identify products, count them with minimal typing, confirm changes, and leave with an accurate inventory record.

The application must remain useful with a phone or web browser when glasses are unavailable.

## 2. First release scope

### Required
- Business and location selection.
- Product catalog with names, SKUs, barcodes, variants, units, and optional images.
- Product search and manual product creation.
- Barcode capture.
- Quantity entry and read-back.
- Explicit operation selection: set count, receive/add, deduct, or transfer.
- Confirmation screen before saving.
- Inventory movement history with actor, time, reason, location, and before/after values.
- Basic stock list and low-stock view.
- Manual phone/web workflow.

### Later
- AI image-based product suggestions.
- Voice-driven counting.
- Official Meta glasses capture/voice integration.
- Supplier catalog integration.
- POS/ERP connectors.
- Purchase orders and replenishment recommendations.
- Advanced analytics and multi-site reporting.

## 3. Critical inventory distinction

The interface must never interpret a number ambiguously.

Example: current stock is 20 and worker says "I counted 15."

- **Set on-hand to 15:** new balance is 15, adjustment is -5.
- **Receive 15:** new balance is 35, movement is +15.
- **Deduct 15:** new balance is 5, movement is -15.

The worker must select or confirm the intended operation. Voice recognition alone is not sufficient authorization.

## 4. Product identification

Possible identification signals:
- Barcode/GTIN/UPC.
- SKU or internal product code.
- OCR of packaging text.
- Image similarity.
- Product name spoken by worker.
- Existing product catalog and supplier records.

AI returns a ranked list with confidence and evidence. If confidence is low or multiple variants are plausible, ask the worker to choose. Never create a duplicate product silently.

## 5. Example interaction

Worker: "Count this item."

App: "I found Acme paper towels, 6-roll pack. Is that correct?"

Worker: "Yes. I have 12."

App: "Do you want to set the shelf quantity to 12, or add 12 units to current stock?"

Worker: "Set it to 12."

App: "Current quantity is 9. New quantity will be 12. Confirm?"

Worker confirms.

App: "Saved. Acme paper towels: 12 on hand. Adjustment: plus 3."

The actual phrasing and interaction method will depend on the supported device and app capabilities.

## 6. Minimum audit fields

For every stock change, record:
- Unique movement ID.
- Business and location.
- Product and variant.
- Operation type.
- Quantity and unit.
- Previous balance and new balance.
- Delta.
- Reason or count session.
- Initiating user.
- Source: manual, barcode, phone image, glasses, import, or integration.
- Timestamp.
- Confirmation event.
- Related capture/session ID when applicable.
- External system reference and sync status if connected.

## 7. Error and recovery handling

- Prevent duplicate submissions with idempotency keys.
- If network is unavailable, clearly show whether a count is saved locally, queued, or not saved.
- Do not claim a write succeeded until the server confirms it.
- Flag conflicts if another user changes the same stock between read and confirmation.
- Provide a correction/reversal workflow; do not erase the original movement.
- Display uncertainty and ask for human review when identification is ambiguous.

## 8. Pilot acceptance tests

- Worker can count an item using phone only.
- Barcode finds the correct product and variant.
- Ambiguous image match asks for confirmation.
- "Set to 12" and "add 12" produce different correct results.
- Unauthorized user cannot adjust stock.
- Two workers changing the same item cannot silently overwrite each other.
- Every saved adjustment has an audit record.
- Failed network writes are not falsely shown as complete.
- User can review and correct a mistake without deleting history.
- Glasses capture is tested only on capabilities verified for the selected device and SDK.

## 9. Pilot questions

- What business and physical location are first?
- How many products/SKUs?
- Which barcode formats and product variants?
- What phone models and OS?
- Exact glasses model and firmware?
- Existing POS, ERP, or inventory platform?
- Wi-Fi/cellular coverage in stock areas?
- Who can count, approve, and correct stock?
- Which units of measure and packaging conversions are needed?
