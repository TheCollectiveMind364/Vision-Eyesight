# Multi-AI and Human Collaboration Workflow

## 1. Goal

Allow the project owner, collaborators, ChatGPT, Claude, Grok, and future contributors to work from one understandable project record without relying on one chat transcript or assuming that separate AI products share private memory.

## 2. Shared coordination point

The GitHub repository is the shared record for:
- Project source documents and specifications.
- Architecture and API contracts.
- Decisions and unresolved questions.
- Research with sources and dates.
- Work assignments and status.
- Code, tests, and reviewed changes.

A repository connection does not mean all AI systems are automatically connected to each other. Each agent must be given access through an approved connector or local development setup.

## 3. Standard assignment format

Every assignment should include:
- Project / application.
- Desired outcome.
- Exact scope and non-goals.
- Files or interfaces involved.
- Dependencies.
- Acceptance criteria.
- Security/privacy considerations.
- Whether the task is research, documentation, design, code, or testing.
- Deadline or priority, if relevant.

## 4. Suggested roles

These are working defaults and may be changed by the humans.

| Contributor | Primary focus | Expected output |
|---|---|---|
| ChatGPT | Organization, cross-project architecture, workflow design, integration contracts, review | Indexes, architecture proposals, API contracts, integration plans, review notes |
| Claude | Backend, database, domain logic, validation, tests | Data model, services, validation, tests, implementation PRs |
| Grok | Independent Meta wearables research and prototype planning | Source-backed device capability matrix, SDK findings, companion workflow prototype |
| Human project team | Priorities, business requirements, naming, approval, testing, ownership, deployment | Confirmed decisions, acceptance, approvals, operational feedback |

Do not assume any agent has completed work until its output is in the repository or otherwise shared and reviewed.

## 5. Coordination cycle

1. Human team states the goal and constraints.
2. ChatGPT turns the request into a clear issue or task brief.
3. Agents independently investigate assigned areas when useful.
4. Each agent posts findings with source links, assumptions, limitations, and recommendations.
5. ChatGPT consolidates overlaps and conflicts into one proposed design.
6. Claude or another implementer builds against the agreed contracts.
7. Grok or another researcher verifies device/vendor constraints where applicable.
8. Human team reviews behavior and approves consequential decisions.
9. Changes are merged through reviewed pull requests.
10. The project index and decision register are updated.

## 6. Avoiding conflicts

- One owner per file or feature at a time.
- Agree on shared API and data contracts before parallel implementation.
- Do not edit another contributor's branch.
- Do not duplicate implementation of the same interface.
- Raise conflicts as issues rather than silently resolving them.
- Use branch prefixes: `ai/chatgpt/`, `ai/claude/`, `ai/grok/`, and human-assigned prefixes as agreed.

## 7. Report format

Each agent should report:
- **Completed:** specific artifacts and links.
- **Findings:** evidence-backed facts.
- **Assumptions:** items not yet verified.
- **Risks:** security, privacy, product, or integration concerns.
- **Changed files:** exact paths.
- **Tests:** commands and results, or state that no tests were run.
- **Needs from others:** specific questions or dependencies.
- **Human decisions needed:** explicit choices, never buried in prose.

## 8. Shared knowledge and external connectors

Do not assume an MCP server, connector, or memory file is secure or available merely because a setup guide mentions it.

Before connecting an external service:
- Confirm official support and current setup requirements.
- Identify the data exposed and permissions granted.
- Use least privilege.
- Protect credentials with a secrets manager or environment variables.
- Require authentication and access controls for remote endpoints.
- Log material writes and external actions.
- Obtain human approval before granting broad write or admin permissions.

The repository remains the durable project record. Any separate memory or indexing service should be rebuildable from approved source documents and should retain provenance links.
