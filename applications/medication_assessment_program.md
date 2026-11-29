# Medication Assessment Program

**Project Collective — Priority Application Module**

## Status
Core priority. Under active development.

## Purpose
Verify that Fernando actually takes his medication — not just that he acknowledges it. Distinguish between claimed adherence and real adherence.

## Core Functions

### 1. Schedule Engine
- Load prescribed medication list with exact times and dosages
- Generate daily dose windows
- Track which doses are due, overdue, or completed

### 2. Active Verification
- Prompt at each dose window (visual, audio, or both)
- Require a confirmation action that proves physical presence and engagement
- Log timestamp of every interaction

### 3. Discrepancy Detection
- Flag when a dose window passes with no verification
- Flag when confirmation happens but pattern suggests non-ingestion (e.g., repeated instant confirms without follow-through)
- Cross-reference with health monitor data: blood pressure, blood sugar, heart rate shifts that should follow a dose

### 4. Escalation Protocol
- First miss: gentle reminder
- Second consecutive miss: louder alert
- Third consecutive miss or dangerous pattern: notify designated contact
- All escalations logged with full audit trail

### 5. Adherence Reporting
- Daily, weekly, monthly adherence percentages
- Trend lines showing improvement or decline
- Exportable summary for doctors or family review

## Integration Points
- Feeds into Application Smart Home Health as the priority module
- Health monitor cross-checks (BP, glucose, heart rate) validate whether doses are having expected effects
- Passive house scan can detect if resident is near medication storage area at dose time

## Privacy & Consent
- Single household, written consent on file
- Data stored per the decided local-vs-cloud policy
- No external sharing until hospital-reporting phase is legally cleared

## Notes
- This is the foundation the entire home health system is built around
- Everything else — diet, cleanliness, groceries — supports this core loop
