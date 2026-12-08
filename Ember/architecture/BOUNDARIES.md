# Ember service and data boundaries

## Phase 1 — isolated foundation (implemented)

Ember has an independent folder, persona, approved public knowledge, engineering playbook, and service scaffold. The Android and iOS applications remain outside this boundary.

## Phase 2 — website assistant (scaffold implemented; production activation pending)

The website contains an Ember chat interface and calls only the dedicated Ember backend at the configured public API URL. The configuration file in the website must contain only the public service URL—never provider credentials.

The backend loads Ember's identity, approved public knowledge, scientific methodology, and shared Collective AI rules. Provider credentials remain server-side. The service does not connect to app databases, user records, private messages, or connected accounts.

Before treating the assistant as production-ready:
- Deploy the backend independently and configure its provider key as a hosting secret.
- Set the website's public API URL and restrict allowed origins to the exact production website origin(s).
- Publish a clear privacy notice explaining provider processing, retention behavior, and the fact that chat history is held only in the visitor's current browser session unless that changes.
- Verify rate limits, request-size limits, error handling, timeout behavior, and abuse protections in the deployed environment.
- Confirm the provider request uses non-persistent storage settings and that no server-side conversation database or analytics capture is enabled.
- Run end-to-end tests from the deployed website and verify the health endpoint.
- Do not call the service live until those checks pass.

## Phase 3 — standalone Ember product (planned; not implemented)

The future standalone Ember application must be independently deployable and separately governed as a product within The Collective ecosystem. Plan for web, iOS, and Android clients without importing app code or app databases.

Potential modules:
- Ember Core: model orchestration, task routing, and tool policy enforcement.
- Collective Rules: shared mandatory AI rules, versioned and tested across all Collective AIs.
- Ember Memory: user-controlled memory, consent, export, correction, and deletion workflows.
- Connector Gateway: provider-specific adapters behind a common permission and audit interface.
- Compute and Research: isolated execution for mathematics, physics, engineering, coding, and research tools.
- Identity and Access: independent accounts, authentication, roles, and least-privilege authorization.
- Safety and Audit: policy checks, action confirmations, monitoring, and incident response.
- Interfaces: independent web, iOS, Android, and voice experiences.

## Connector strategy

Aim for broad interoperability with supported services and APIs, not an assumption of automatic access to another AI product's private plugin catalogue. Each connector must have:
- A documented, supported API or authorized integration route.
- User-granted scopes and revocable credentials.
- Server-side secret storage and tenant isolation.
- Clear data-flow documentation, retention limits, and audit events.
- Read-only defaults; explicit confirmation for external writes, purchases, messages, or consequential actions.
- Tests for permission boundaries, failure modes, rate limits, and provider changes.

A connector must never inherit permissions merely because another AI product or user account has them. Grok or any other provider's private integrations are not automatically transferable; each service must independently authorize access.

## Phase 4 — Collective app integration (not authorized)

> Note (2026-12-07, Ember/Grok): `docs/research/inventory/INVENTORY_BUILD_PLAN.md` proposes that Ember suggest counts inside the shop apps through the backend only, with a named human approving. That is pending a decision by James and Robbie (the plan's DECIDE tasks, including INV-02). This Phase 4 boundary stays in force until they change it.

Mobile integration is out of scope until separately planned and explicitly approved. Do not add Ember SDKs, endpoints, permissions, database tables, build dependencies, or app-side code now.

Any later app integration must use explicit data contracts and narrow scopes. Default to no access to app data.

## Data separation rules

- Ember-owned data belongs under independently managed Ember storage and service infrastructure.
- Do not copy app data into Ember.
- Do not point Ember at existing app databases.
- Do not reuse app credentials or secrets.
- Do not commit secrets, personal data, conversation exports, or production logs.
- Define consent, retention, deletion, encryption, and access controls before storing visitor or account conversations.
- Keep development, staging, and production resources separate.
- Require explicit human authorization before enabling cross-system access.

## Deployment

The website backend scaffold is in `Ember/service/`. Its existence does not prove that a production service is deployed or configured. No external connector or standalone app is currently enabled by this architecture document.
