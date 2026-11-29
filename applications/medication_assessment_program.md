# Medication Assessment Program

**Project Collective — Priority Application Module**

## Status
Core priority. Under active development.

## Purpose
Verify that Fernando actually takes his medication — not just that he acknowledges it. Distinguish between claimed adherence and real adherence. Beyond medication, ensure every client receives the full spectrum of benefits, assistance, transportation, nutrition, and equipment they are entitled to.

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

## Benefits & Assistance Maximization Layer

### 6. Medical Transportation
- Schedule and confirm medically necessary transportation to all doctor appointments
- Use provided medical transportation services (insurance-covered, paratransit, NEMT)
- Track appointment dates, pickup times, and completion status
- Alert if a ride is not booked or a ride is missed

### 7. Active Meal & Grocery Delivery
- Coordinate medically approved, dietitian-approved meal delivery systems
- Match meals to dietary restrictions and health conditions
- Track grocery needs and trigger replenishment before supplies run out
- Verify deliveries were received

### 8. Insurance-Covered Medical Equipment
- Identify outdated or missing durable medical equipment (DME)
- File and track insurance claims for updated equipment
- Monitor claim status through approval and delivery
- Flag when equipment is past its recommended replacement cycle

### 9. Benefits & Assistance Sweep
- Run every client through a full benefits eligibility check
- Identify all applicable programs: Medicare, Medicaid, SSI, food assistance, utility assistance, housing support
- Track application status and renewal deadlines
- Ensure no entitled benefit goes unclaimed
- System designed so any future client gets the same full sweep automatically

## Integration Points
- Feeds into Application Smart Home Health as the priority module
- Health monitor cross-checks (BP, glucose, heart rate) validate whether doses are having expected effects
- Passive house scan can detect if resident is near medication storage area at dose time
- Transportation and meal delivery modules share the same client profile and schedule data

## Privacy & Consent
- Single household, written consent on file
- Data stored per the decided local-vs-cloud policy
- No external sharing until hospital-reporting phase is legally cleared
- Financial and benefits data handled under the same consent framework

## Notes
- This is the foundation the entire home health system is built around
- Everything else — diet, cleanliness, groceries, transportation, equipment — supports this core loop
- The benefits sweep is what scales this from one household to every future client
