# Collective App and Connector Integration Register

**Project:** The Collective / Collective SI  
**Owner and Operator:** James Robert Berry  
**Status:** Planning and verification in progress.

## Purpose

Create a dependable, permissioned way for approved AI contributors to work with the same project information and approved business applications. Do not assume an application is connected simply because a connector, API, or setup guide exists.

## Repository

Canonical repository: https://github.com/TheCollectiveMind364/Future-Endeavors  
Default branch: `main`

## Applications Identified for Evaluation

- GitHub — source control, issues, pull requests, and project records.
- Notion — knowledge hub and coordination workspace.
- Gmail / Google Workspace — communications and files, subject to explicit account authorization.
- Calendar — scheduling and contributor check-ins.
- Canva — visual and social content production.
- Website hosting and deployment — provider and deployment path to be selected/verified.
- Metricool — proposed central social publishing hub; publishing requires owner approval.
- Other AI, automation, messaging, and business applications — add only after a documented use case and permission review.

This is an inventory of candidates and known project tools, not a claim that every service is connected to every AI.

## Connection Register

For each connection, record:
- Service and account/workspace.
- Authorized human owner.
- Connected AI or integration.
- Permission scopes.
- Read test result and date.
- Write test result and date, if authorized.
- Data categories exposed.
- Revocation procedure.
- Known limitations and next review date.

## Integration Rules

1. Use official APIs/connectors where practical and supported.
2. Verify platform support and pricing before committing to an architecture.
3. Apply least privilege; read-only first.
4. Do not place secrets or tokens in source control, prompts, logs, or shared knowledge.
5. Use separate personal and business accounts where appropriate.
6. Require explicit owner approval before sending messages, publishing content, changing access, deploying, or taking consequential actions.
7. Maintain audit logs for write operations.
8. Provide manual fallback and recovery procedures for critical workflows.
9. Never claim a cross-AI connection is operational until independent tests pass.

## Required Tests

- Retrieve a known approved repository file.
- Retrieve a known approved Notion page or app record.
- Propose a change without committing it.
- Perform an owner-approved test write in a safe location.
- Confirm the write is visible to another authorized client.
- Confirm access can be revoked.

## Current Known GitHub Status — November 29, 2026

The ChatGPT GitHub integration successfully listed the private repository `TheCollectiveMind364/Future-Endeavors` and reported admin, maintain, push, pull, and triage permissions. Repository content was fetched successfully. This does not establish that Claude, Grok, Gemini, or any other service has equivalent access.

## Approval

James Robert Berry, as owner/operator, retains final approval for new app connections, expanded permissions, external data sharing, public publishing, and production deployment.
