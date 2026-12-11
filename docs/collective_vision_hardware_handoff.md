# Collective Vision — Glasses Acquisition and Developer Handoff

**Initial hardware target:** Ray-Ban Meta Gen 2  
**Confirmed model:** Ray-Ban Meta Wayfarer (Gen 2) | Custom  
**Project:** The Collective / Collective Vision  
**Purpose:** Give the person sourcing the glasses the official Meta information needed to identify the target device and understand the development platform.

## Message to send

> Here is the official Meta developer site:
>
> https://developers.meta.com/wearables/
>
> And here is the specific Device Access Toolkit page we're using:
>
> https://developers.meta.com/wearables/device-access-toolkit/
>
> We're targeting **Ray-Ban Meta Gen 2** for the first version of Collective Vision. These glasses will be the starting point for connecting what the glasses see and hear to our Collective AI system.

## Official references

- Meta Wearables Developer Center: https://developers.meta.com/wearables/
- Meta Wearables Device Access Toolkit: https://developers.meta.com/wearables/device-access-toolkit/
- Meta Wearables FAQ and supported devices: https://developers.meta.com/wearables/faq/
- Official Android DAT repository: https://github.com/meta/meta-wearables-dat-android
- Official CameraAccess Android sample: https://github.com/meta/meta-wearables-dat-android/tree/main/samples/CameraAccess

## Important distinction

Ray-Ban Meta Gen 2 is the selected development target. This does not mean a pair has been purchased, registered, paired, or tested. Before purchase, confirm the exact model, seller, return policy, regional availability, and current Meta compatibility. The developer toolkit's available capabilities can vary by device and software version.

## Who does what

- Glasses purchaser: obtain the agreed Ray-Ban Meta Gen 2 model and retain proof of purchase/warranty.
- Authorized Meta developer: create or access the developer account and register the Collective Vision app through Meta's official developer flow.
- Collective development: integrate the official DAT sample, first test with Meta's mock-device tooling, then test on physical hardware.
- Owner approval: any purchase, account registration, permissions, data sharing, or consequential business commitment remains subject to the human owner's authorization.

Do not send developer credentials, client tokens, or passwords in ordinary text messages or commit them to GitHub.

## Update — November 30, 2026

The owner reported that the Ray-Ban Meta Gen 2 has been purchased. Next steps are delivery, firmware v20+ check, Meta AI app pairing and Developer Mode. Return/cancel remains an option pending research round 1 (`docs/glasses_inventory/`).

## Update — December 6, 2026 — Confirmed purchase details

Owner confirmed the ordered glasses from the Meta order page:

- **Model:** Ray-Ban Meta Wayfarer (Gen 2) | Custom
- **Order number:** #1482543398269149
- **Order date:** November 30, 2026
- **Serial number:** 4V37W23J9Y00Y6
- **Warranty expires:** December 5, 2027
- **Estimated delivery:** Tuesday, December 22, 2026
- **Tracking number:** 2581860890
- **Add-on:** Meta Warranty Plus

This is the physical hardware target for DAT integration and glasses-assisted inventory work. Delivery, pairing, Developer Mode, and firmware checks remain pending. No developer credentials or tokens are included in this document.

## Update — December 11, 2026 — Delivery expected today

Owner reports the glasses are expected today (Friday, December 11, 2026), earlier than the prior December 22 estimate. Prepare for pairing, Developer Mode, firmware check, and first DAT session/camera preview tests on both platforms once received. Do not commit additional serials, tracking numbers, or account details.
