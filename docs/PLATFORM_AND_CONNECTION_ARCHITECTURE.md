# Platform and Connection Architecture — Proposal

**Status:** Initial proposal for review. Not an approved implementation design.

## 1. Design objective

Create one reusable platform that connects supported capture devices (starting with Meta smart glasses), companion mobile/web applications, AI services, and business systems.

The glasses should be an input and hands-free interaction option—not the application itself and not a requirement for using the platform.

## 2. Simple mental model

```
SUPPORTED GLASSES / PHONE CAMERA / BARCODE SCANNER
                     |
                     v
       COMPANION MOBILE APPLICATION
  capture, preview, voice, permissions, confirmation
                     |
                     v
              PLATFORM API
       identity, business context, validation
                     |
          +----------+-----------+
          |                      |
          v                      v
   AI / MATCHING LAYER      BUSINESS ADAPTERS
   image and speech         POS / ERP / inventory
   extraction, ranking      supplier / catalog APIs
          |                      |
          +----------+-----------+
                     |
                     v
          DOMAIN APPLICATION SERVICES
       inventory, restaurant, other workflows
                     |
                     v
          DATABASE + AUDIT HISTORY
                     |
                     v
       USER CONFIRMATION / RESULT / REPORT
```

## 3. Layers and responsibilities

### A. Device and capture layer
- Supported Meta glasses and their official device SDK/toolkit.
- Phone camera and microphone as fallback.
- Barcode scanners and manual entry as additional inputs.
- Device capability detection and permissions.
- Capture preview and explicit user action where required.

Do not assume continuous video, always-on recording, arbitrary background capture, or direct access to raw device sensors. Verify each feature against official documentation for the exact device, OS, SDK version, and account/developer eligibility.

### B. Companion application
- Mobile application is the likely first glasses integration host.
- Handles pairing, permissions, capture, voice prompts, user identity, offline/error states, and confirmation UI.
- Works without glasses.
- Sends structured requests to the platform API.
- Does not store long-lived secrets in the client.

A web dashboard can support administration, catalog management, reports, and manual inventory workflows.

### C. Platform API and identity
- Authenticates users and devices.
- Resolves the active business and location.
- Enforces roles and permissions.
- Validates request schemas.
- Provides versioned APIs.
- Applies rate limits and audit logging.

### D. AI services
- OCR/barcode decoding, image understanding, speech transcription, product matching, and structured extraction.
- Return candidates, confidence, evidence, and uncertainty.
- Never directly commit consequential stock changes.
- Allow model/provider substitution behind stable service contracts.
- Minimize sensitive data sent to external model providers.

### E. Domain services
Keep business rules outside the AI and hardware layers. Initial modules may include:
- Inventory and product catalog.
- Locations and stock movements.
- Restaurant operations.
- Later healthcare-support workflows, isolated behind stricter privacy and access controls.

### F. Integration adapters
Each external system gets a bounded adapter with:
- Vendor and API version.
- Authentication method and permission scope.
- Supported operations.
- Field mapping.
- Retry/idempotency behavior.
- Error mapping and audit trail.
- Test/sandbox strategy.

Do not build one giant connector that grants every app broad access to every system.

### G. Data and audit
Potential core records:
- Organization/business and membership.
- User, role, and permission.
- Location.
- Product and product identifier.
- Inventory balance.
- Stock movement/adjustment.
- Capture session and AI match candidates.
- External integration connection metadata.
- Audit event.

Use tenant/business separation. Encrypt sensitive data, minimize retention, define backup/recovery, and never commit secrets.

## 4. Example glasses-to-inventory journey

1. Worker starts an authenticated inventory session in the companion app.
2. Worker selects the business and stock location.
3. Worker uses a supported glasses capture action, phone camera, barcode, or voice.
4. Companion app receives the supported capture result and shows what was captured.
5. Platform resolves barcode or AI product candidates.
6. App asks worker to confirm product and variant.
7. Worker says or enters a count.
8. App asks whether the count means set stock to this amount, receive/add this amount, deduct, or transfer.
9. Inventory service checks permissions, current balance, unit, and location.
10. App presents the exact proposed change.
11. Worker confirms.
12. Service writes the stock movement, updated balance, and audit event atomically.
13. App confirms the result and allows correction if needed.

## 5. Business system connection strategy

Do not assume every business uses the same inventory system. Support three modes:

1. **Standalone mode:** platform owns the product catalog and inventory balance.
2. **Connected mode:** platform reads/writes through a supported vendor adapter.
3. **Import/export mode:** CSV or spreadsheet import/export where no safe API exists.

For each connector, document whether it is read-only, write-capable, or bidirectional. Avoid two-way synchronization until conflict resolution, source-of-truth rules, and idempotency are designed.

## 6. Recommended build sequence

1. Define user/business/location/product/inventory data model.
2. Build a manual web/mobile inventory workflow without glasses.
3. Add barcode scanning.
4. Add image-based candidate matching with human confirmation.
5. Add voice capture and read-back.
6. Add official Meta companion integration after capability verification.
7. Add one real business-system adapter based on the pilot business.
8. Add more applications using the same identity, permissions, audit, and connector foundations.

## 7. Decisions still open

- Which exact Ray-Ban Meta model and phone OS will be the first test target?
- Is the first client a warehouse, retail business, restaurant, or another operation?
- What inventory/POS/ERP system does that business currently use?
- Is the platform the inventory source of truth or a connected interface?
- Which cloud, database, and hosting environment are approved?
- Which AI providers may process business images and voice?
- What offline behavior is required?
- Who can approve writes, integrations, and deployments?

## 8. Security and safety baseline

- Explicit user authentication and business selection.
- Least-privilege roles.
- Human confirmation for stock changes.
- Audit trail and reversible corrections.
- No secrets in Git.
- Secure transport and encrypted storage.
- Consent and visible indicators for camera/audio capture as required by platform and law.
- Clear retention and deletion policy approved by humans.
- Isolate healthcare data and workflows from general business inventory data.
