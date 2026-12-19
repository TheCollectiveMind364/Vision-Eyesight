# Collective Vision

**[Start here · Inventory Manager plan, active work and open tasks](START_HERE.md)**

**Work queues** · [Review index](docs/REVIEW_QUEUE_2026-12-15.md) · [James’s open work](https://github.com/TheCollectiveMind364/Vision-Eyesight/pulls?q=is%3Apr+is%3Aopen+author%3Ajamesberry23641-ai) · [Inventory bot #177](https://github.com/TheCollectiveMind364/Vision-Eyesight/pull/177) · [My pull requests](https://github.com/TheCollectiveMind364/Vision-Eyesight/pulls?q=is%3Apr+is%3Aopen+author%3A%40me)

**Master Inventory Bot priority · December 14, 2026** — [Inventory Academy and review records](apps/InventoryBots/Academy/README.md). Focus on unfamiliar questions, correct units, safety and useful follow-ups before expanding features.

**Start here:** [FOUNDATION.md](FOUNDATION.md) is the draft foundation and playbook.

**One unified, human-governed platform for the Collective ecosystem.**

Collective Vision brings the Collective's mobile applications, smart-glasses experiences, inventory workflows, Hive node network, web presence, and future connected services under one product identity and coordinated architecture.

The Collective remains the broader initiative; **Collective Vision** is the unified product and platform name.

## Mission

Build useful, understandable, secure AI systems that make life easier and expand access to technology. Education comes before deployment. Human dignity, informed consent, privacy, safety, and accountable oversight are foundational.

## Unified platform

Collective Vision is one product with modular components—not one giant source file. Each component can be built and tested independently while sharing documented interfaces and services.

- **Android app:** `apps/collective-vision-android/` — Android client, inventory workflows, and Meta wearables integration.
- **iOS app:** `apps/collective-vision-ios/` — existing iOS application source; preserve its history and assets while integrating it into the unified product.
- **iOS prototype:** `apps/collective-vision-ios-chatgpt/` — additional native iOS implementation and tests; reconcile overlapping features rather than blindly overwriting either iOS project.
- **Hive network:** `hive_gateway/`, `schemas/hive/`, and related `docs/` and `tests/` — node identity, signed messages, routing, delivery, and service integration.
- **Website:** `website/` — responsive Collective Vision web presence and project entry point.
- **Shared platform services:** `collective/` — AI bridges, shared protocols, and supporting capabilities.
- **Research and specifications:** `docs/` and `AI_Intergation_Meta_Sight/` — architecture, product requirements, hardware research, and operating guidance.

## Meta glasses support

Collective Vision targets every Meta glasses family currently listed for the Wearables Device Access Toolkit on both native iOS and Android. See the [supported-model matrix](docs/collective_vision_meta_wearables_support_matrix.md), [cross-platform adapter contract](docs/collective_vision_meta_wearables_cross_platform_contract.md), and [real-device readiness plan](docs/collective_vision_meta_wearables_real_device_readiness.md). Model support is capability-negotiated at runtime; physical compatibility is not claimed until each model is tested.

See [the Collective Vision unification plan](docs/collective_vision_unification.md) for the integration map, migration order, and verification gates.

## Governance

- **The Collective owner/operator:** James Robert Berry.
- **Equal project co-final authorities:** James Robert Berry and Robbie have equal final authorization and input within The Collective / The Hive project and repository scope. Either may authorize project decisions independently; unresolved objections to consequential actions pause the disputed action until resolved.
- **Legal boundary:** This project designation does not by itself change The Collective ownership, membership, officer status, signatory authority, or authority to bind The Collective. Those rights require separate legal/company authorization.
- **AI contributors:** AI systems may research, draft, analyze, coordinate, test, and recommend within their authorized scopes. They do not acquire ownership or independent legal authority.
- **Verification:** Material repository changes require evidence-based review and cross-checking; zero-error outcomes cannot be guaranteed.

## Operating rules

- Preserve source history, user data, and audit records during consolidation.
- Prefer shared APIs and adapters over copying or flattening source projects.
- Keep authentication, authorization, tenant boundaries, and manager approval controls active.
- Do not expose credentials or private data in source control.
- Do not represent a prototype, external connection, test, or deployment as complete until verified and recorded with evidence.

See [Governance and Operating Rules](docs/governance_and_operations.md) and [Project Status Register](docs/project_status_register.md).
