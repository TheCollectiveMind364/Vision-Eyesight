# Neural Care Protocol
**Project Collective — Smart Home Healthcare Division**

## Status
Priority application. Under active development.

## Mission
AI-assisted home health for a single resident household. The system doesn't just monitor — it acts. Medication verification, passive environmental awareness, benefits maximization, and escalation into a coordinated care loop that catches decline before crisis.

## Core Philosophy
- Education before deployment. The public must understand the technology before fear triggers regulation.
- Assistive, not diagnostic. The system flags problems; licensed professionals decide treatment.
- Local-first data. Health telemetry stays on-device until hospital-reporting is legally cleared.
- Every entitled benefit claimed. No resource left on the table for any client.

## Module 1: Medication Assessment Program (The Spine)

### Purpose
Verify the resident actually takes medication — not just that they acknowledge it. Distinguish claimed adherence from real adherence.

### 1.1 Schedule Engine
- Load prescribed medication list with exact times and dosages
- Generate daily dose windows
- Track which doses are due, overdue, or completed

### 1.2 Active Verification
- Prompt at each dose window (visual, audio, or both)
- Require a confirmation action proving physical presence and engagement
- Log timestamp of every interaction

### 1.3 Discrepancy Detection
- Flag when a dose window passes with no verification
- Flag patterns suggesting non-ingestion (repeated instant confirms without follow-through)
- Cross-reference with health monitor data: blood pressure, blood sugar, heart rate shifts that should follow a dose

### 1.4 Escalation Protocol
- First miss: gentle reminder
- Second consecutive miss: louder alert
- Third consecutive miss or dangerous pattern: notify designated contact
- All escalations logged with full audit trail

### 1.5 Adherence Reporting
- Daily, weekly, monthly adherence percentages
- Trend lines showing improvement or decline
- Exportable summary for doctors or family review

## Module 2: Smart Home Health Application

### Purpose
AI-assisted home health hub. All resident data flows through one system.

### 2.1 Health Monitor Feeds
- Blood pressure monitor
- Blood sugar monitor
- Heart rate tracking
- Continuous passive collection during normal activity

### 2.2 Lifestyle Tracking
- Diet and nutrition logging
- Medication schedule cross-referenced with meals

### 2.3 Passive House Scan
- AI actively scans the home as the resident moves through it
- Detects cleanliness status, dishes, tools needing scrubbing
- Monitors grocery inventory and basic needs
- Catches environmental decline patterns before symptoms appear

### 2.4 Integration
- All modules share one client profile and schedule
- Health data validates medication efficacy in real time

## Module 3: Benefits & Assistance Maximization Layer

### 3.1 Medical Transportation
- Schedule and confirm medically necessary rides to all doctor appointments
- Use insurance-covered, paratransit, and NEMT services
- Track appointment dates, pickup times, completion status
- Alert if a ride is not booked or missed

### 3.2 Active Meal & Grocery Delivery
- Coordinate medically approved, dietitian-approved meal delivery
- Match meals to dietary restrictions and health conditions
- Track grocery needs, trigger replenishment before supplies run out
- Verify deliveries were received

### 3.3 Insurance-Covered Medical Equipment
- Identify outdated or missing durable medical equipment (DME)
- File and track insurance claims for updated equipment
- Monitor claim status through approval and delivery
- Flag equipment past recommended replacement cycles

### 3.4 Benefits & Assistance Sweep
- Run every client through a full benefits eligibility check
- Identify applicable programs: Medicare, Medicaid, SSI, food assistance, utility assistance, housing support
- Track application status and renewal deadlines
- Ensure no entitled benefit goes unclaimed
- Architecture scales from one household to unlimited future clients

## Legal & Consent Framework

### Single Household Phase (Current)
- Written consent from the resident on file
- Healthcare proxy or power of attorney consent if applicable
- Monitoring documented as care assistance, not surveillance
- Medication reminders are assistive only — no medical advice, no diagnosis
- California remote patient monitoring rules reviewed for any transmitting device
- Data stored locally per decided policy

### Hospital Reporting Phase (Future)
- Legally cleared before any external data sharing
- Consent framework expanded for multi-party access
- Audit trails required for all transmitted records

## Governance
- Robbie (CEO): sole legal ownership; names every project
- Collaborator: no ownership stake, operational role
- Ownership details stored in docs/notes.txt (redacted from public-facing files)

## Roadmap
1. Medication verification core — active now
2. Health monitor integration
3. Passive house scan layer
4. Benefits sweep automation
5. Multi-client scaling architecture
6. Hospital reporting pipeline (legal clearance required)
