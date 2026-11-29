# Neural Care Protocol
**The Collective — Smart Home Healthcare Application**

## Status
Concept and application specification under development. No clinical deployment is established by this document.

## Mission
Design an AI-assisted home-support system that can help a resident manage routines, notice potential issues, coordinate approved services, and communicate with designated caregivers. The system is assistive, not a substitute for a clinician or emergency service.

## Core Principles
- Education and informed consent before deployment.
- Assistive, not diagnostic or prescriptive. Licensed professionals make clinical decisions.
- Privacy by design, data minimization, access controls, and local processing where feasible.
- Every benefit or service suggestion must be checked against current eligibility rules and plan terms.
- Human review for alerts and consequential actions; provide safe escalation and manual fallback.

## Module 1: Medication Routine Support

### Purpose
Help residents follow a medication schedule established by their licensed prescriber. A digital confirmation or sensor event cannot, by itself, prove that a medication was swallowed or absorbed.

### 1.1 Schedule
- Import or enter a medication list only from an authorized, reliable source.
- Preserve exact medication names, prescribed instructions, and schedule as provided.
- Flag missing, conflicting, or outdated information for human review.
- Track due, acknowledged, missed, and rescheduled reminders without representing acknowledgment as proof of ingestion.

### 1.2 Reminders and Confirmation
- Provide accessible visual, audio, or other resident-selected reminders.
- Allow the resident to record whether a dose was taken, skipped, or needs clarification.
- Log timestamps and the source of each record.
- Never recommend doubling, stopping, changing, or substituting a dose.

### 1.3 Discrepancy and Escalation
- Flag missed or unconfirmed reminders according to a resident-approved plan.
- Escalate only to contacts authorized by the resident or lawful representative.
- Provide a way to correct inaccurate records.
- For urgent symptoms or emergencies, direct the user to appropriate emergency services rather than relying on AI triage.

### 1.4 Reporting
- Produce daily, weekly, and monthly reminder/adherence records with clear definitions.
- Distinguish self-reported confirmations from independently measured events.
- Share summaries only with authorized recipients and with appropriate consent.

## Module 2: Smart Home Support

### Health and Lifestyle Inputs
Potential integrations include blood pressure monitors, blood glucose devices, heart-rate wearables, and resident-entered nutrition information. Device accuracy, compatibility, clinical interpretation, and data provenance must be evaluated individually.

### Home Routine Support
With explicit, specific consent, the system may help track grocery inventory, household tasks, meal routines, and resident-defined needs. Do not infer a medical diagnosis or decline from cleanliness, movement, or household observations alone.

### Data Integration
- Use a single authorized profile only when necessary.
- Keep clinical measurements distinct from AI-generated inferences.
- Do not claim that correlations validate medication efficacy or establish causation.
- Allow residents to review, correct, export, and revoke access to their information.

## Module 3: Benefits and Assistance Navigation

Potential support areas include medical transportation, meal and grocery programs, durable medical equipment, Medicare, Medi-Cal, SSI, food assistance, utility assistance, and housing support.

The system may help identify programs, organize documents, track applications, and remind users of deadlines. Eligibility and coverage must be verified against current official rules and the relevant plan or agency. No benefit, approval, payment, or equipment coverage is guaranteed.

## Legal, Privacy, and Consent Framework

### Initial Single-Household Phase
- Obtain informed, specific, documented, revocable consent from the resident.
- Verify authority for any representative acting on the resident's behalf.
- Explain what sensors collect, who can see the information, how long it is retained, and how access can be withdrawn.
- Use monitoring only for a clearly disclosed support purpose.
- Review applicable federal and California privacy, health, consumer-protection, and remote-monitoring requirements before collecting or transmitting protected information.
- Establish data storage, backup, incident response, and deletion procedures before deployment.

### Future Provider / Hospital Integration
- Obtain legal, clinical, technical, and security review before external reporting.
- Define permitted recipients, data fields, retention, audit trails, and consent.
- Do not claim HIPAA compliance or other certification without a documented assessment.

## Governance
- Owner and Operator: James Robert Berry, as recorded in the project ownership note.
- Human owner approval is required for pilots, external data sharing, production deployment, and consequential changes.
- AI contributors may draft and recommend; they do not independently authorize care or legal commitments.

## Roadmap
1. Resident-centered requirements and consent design.
2. Medication reminder prototype using test data.
3. Device compatibility and data-quality assessment.
4. Home routine support with privacy controls.
5. Benefits-navigation research using official sources.
6. Limited supervised pilot after legal, clinical, safety, and security review.
7. Provider integration only after separate authorization and validation.
