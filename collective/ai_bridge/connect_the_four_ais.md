# Shared AI Communication and Memory Integration

**Project:** The Collective / Collective SI  
**Owner and Operator:** James Robert Berry  
**Status:** In progress — design and connector access must be verified per platform.

## Objective

Establish a controlled shared knowledge and communication layer so authorized AI contributors can consult the same approved project information, propose changes, and cross-check work without relying on inconsistent manual copy-and-paste.

## Current Repository Source of Truth

- Repository: `TheCollectiveMind364/Future-Endeavors`
- Canonical URL: https://github.com/TheCollectiveMind364/Future-Endeavors
- Default branch: `main`
- The connected GitHub integration has confirmed repository read, write, and admin permissions. This confirms the integration's permissions, not that every AI contributor or external application is connected.

## Intended Architecture

```
Owner / Human Approval
        |
Repository + approved project knowledge
        |
Permissioned communication / integration layer
        |
ChatGPT | Grok | Claude | Gemini | other approved contributors
        |
Auditable proposals, reviews, tests, and approved updates
```

The repository is the durable project record. A future shared service may index or synchronize approved content, but it must not silently override the repository or create competing sources of truth.

## Integration Principles

1. Use the current repository URL above in all new setup instructions.
2. Verify each platform's actual connector support, account access, scopes, and limitations before describing it as connected.
3. Prefer least-privilege access. Read-only access is the default; grant write access only where required and approved.
4. Keep credentials, API keys, OAuth tokens, private personal data, and secrets out of Git.
5. Log who or what proposed a change, what was changed, what tests were run, and who approved consequential actions.
6. Human owner approval is required before external publication, production deployment, financial action, legal commitment, permissions escalation, or changes to core governance.
7. AI contributors may draft and recommend updates. They may not grant themselves authority or alter the governance model.
8. Do not claim universal interoperability. Each connector must pass a documented read/write test in its actual environment.

## Platform Verification Matrix

Track each connection separately:

| Platform / AI | Required evidence | Status |
|---|---|---|
| GitHub | Repository, branch, scope, read/write test | ChatGPT + Grok GitHub integrations: repository access verified Nov 29, 2026 |
| ChatGPT | Ability to retrieve approved files and submit an authorized change | GitHub connector access verified; shared multi-AI memory not verified |
| Grok | Successful access to the approved repository or bridge endpoint | **Verified Nov 29, 2026** — read + write confirmed (created `docs/connection_flow_meta_glasses.md` and updated status register) |
| Claude | Successful access to the approved repository or bridge endpoint | Not verified |
| Gemini | Successful access to the approved repository or bridge endpoint | Not verified |
| Notion | Approved workspace/page access and test | Not verified in this repository audit |
| Other apps | Named owner, scope, test, status, date | Pending per integration |

## Required Verification Tests

- Read the current README and governance file.
- Read one application specification.
- Submit a proposed change without applying it.
- Apply an approved test change in a controlled branch or test file.
- Confirm the resulting commit and content from a second authorized client.
- Revoke or reduce access and confirm the restriction works.

## Shared AI Reference Material

Two shared-chat references were supplied for the communication integration:
- ChatGPT reference: https://chatgpt.com/share/6b0c9860-9b30-83e8-b5d6-b29ec30d3e25
- Grok reference: https://grok.com/share/bGVnYWN5LWNvcHk_fc906b1d-49b8-4682-be79-5a7438e4f726

The referenced pages were not substantively reviewed in the prior work. Treat them as required review items, not verified specifications, until their contents can be accessed and checked.

## Implementation Sequence

1. Inventory the applications and available connectors.
2. Confirm the current account and repository scopes for each contributor.
3. Select a shared transport and memory design supported by the actual platforms.
4. Implement read-only access first.
5. Add proposal and review workflows.
6. Add controlled write access only after security and audit tests.
7. Maintain a connection register with status, evidence, owner, and last test date.

**Important:** Earlier setup notes that referenced `jamesberry23641-ai/Future-Endeavors` are obsolete. Use `TheCollectiveMind364/Future-Endeavors` only.
