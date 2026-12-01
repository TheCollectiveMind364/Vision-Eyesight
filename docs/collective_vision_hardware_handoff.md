# Collective Vision — Glasses Acquisition and Developer Handoff

**Initial hardware target:** Ray-Ban Meta Gen 2  
**Project:** The Collective / Collective Vision  
**Purpose:** Give the person sourcing the glasses the official Meta information needed to identify the target device and understand the development platform.

## Purchase status (November 30, 2026)

The Gen 2 pair has been purchased. Pairing, DAT registration, and a physical camera test are still open. Do not treat purchase as proof the inventory loop works.

Go / no-go, competition, kill criteria, and the reusable AI prompt: [docs/glasses_inventory_go_no_go.md](glasses_inventory_go_no_go.md).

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

Ray-Ban Meta Gen 2 is the selected development target. A pair has been purchased as of November 30, 2026. It has not been registered, paired, or tested in this project. The developer toolkit's available capabilities can vary by device and software version.

## Who does what

- Glasses purchaser: obtain the agreed Ray-Ban Meta Gen 2 model and retain proof of purchase/warranty. Purchase is done.
- Authorized Meta developer: create or access the developer account and register the Collective Vision app through Meta's official developer flow.
- Collective development: integrate the official DAT sample, first test with Meta's mock-device tooling, then test on physical hardware.
- Owner approval: any purchase, account registration, permissions, data sharing, or consequential business commitment remains subject to the human owner's authorization.

Do not send developer credentials, client tokens, or passwords in ordinary text messages or commit them to GitHub.
