# Vision, Inspiration, Problems & Solution

**Project:** Collective Vision / Utah Ice Cream Inventory App  
**Owner:** James Robert Berry  
**Status:** Living document — source of truth for why we’re building this.

---

## Inspire Statement (for customers and for us)

**For the shop owner:**  
Know what you have, where it is, and what needs attention — without walking the freezers with a clipboard every day.

**For the team building it:**  
We are building a simple, trustworthy tool that turns the glasses and the phone into a quiet assistant. It helps people see their own business more clearly, without taking control away from them.

**What inspires us:**  
A small business owner shouldn’t have to guess how much ice cream is left or dig through freezers to find something. The same hands-free observation that helps in a warehouse or a kitchen can help here. We start with one real shop, one clear problem, and prove it works before we promise anything bigger.

---

## Goal

Create a practical inventory and storage tool for an ice cream parlor that:

- Gives a useful first picture of what’s visible in the freezers and dry storage (using Meta glasses when available).
- Lets staff turn that picture into a real, confirmed inventory on the phone.
- Surfaces low stock, dates, and equipment issues so the owner can act.
- Stays under human control at every step.

Success looks like: the owner opens the app and sees a clear, trustworthy view of their stock and storage without a full manual count every time.

---

## Problems we are trying to solve

1. **Unknown stock** — No quick way to know what’s in each freezer or dry storage without walking and counting.
2. **Hidden or stacked product** — Closed boxes and stacked tubs can’t be fully seen from a glance.
3. **Time cost of counting** — Manual counts take staff away from serving customers.
4. **Location confusion** — Items get put in the wrong freezer or shelf and are hard to find later.
5. **Date and waste risk** — Products approach expiration or sit unused without clear alerts.
6. **Equipment attention** — Freezers need temperature checks and maintenance notes that are easy to forget.
7. **No shared picture** — The owner and staff don’t have one simple place to see the same information.
8. **Trust** — Any tool that estimates must clearly show what it knows, what it guessed, and what it couldn’t see.

---

## What we are doing to solve them

### 1. Map first
- Use the glasses (or phone camera) to walk the shop and name the freezers, shelves, and bins.
- Create a simple location list the staff confirm before any inventory is entered.

### 2. See what’s visible
- On a first walkthrough, the glasses help capture visible products and estimate counts where individual items can be distinguished.
- Everything uncertain is labeled “estimated,” “partially visible,” or “unknown.” Nothing is treated as a final count.

### 3. Confirm on the phone
- Staff review the estimate on the Android (or iOS) app.
- They enter or correct real quantities, units, dates, and locations.
- The original estimate stays visible so differences can be checked.

### 4. Keep a living record
- Receiving, counts, moves, waste, and equipment checks are logged with who did it and when.
- Low stock, approaching dates, and equipment notes appear as clear alerts.

### 5. Human stays in charge
- The system suggests and flags. It does not silently change numbers, place orders, or declare food safe.
- The owner or manager approves anything consequential.

### 6. Start simple
- Phone app works even without glasses.
- Glasses add the hands-free walkthrough and first visual estimate.
- We prove the workflow in one shop before expanding.

---

## Current technical direction

- **Primary platform:** Android first (phone app for confirmation and daily use).
- **iOS path:** In progress for Robert’s glasses + iPhone testing (Developer Mode, Meta DAT credentials obtained).
- **Glasses:** Meta Ray-Ban style glasses as the observation interface. Not required for core operation.
- **Source of truth:** This repository. All decisions and status live here.

---

**Last updated:** December 1, 2026  
**Next:** Turn this into screen-level flows and a minimal working prototype.
