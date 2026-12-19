# Ember canonical visual standard

**Owner decision:** December 16, 2026  
**Canonical identity:** Ember  
**Applies to:** Every Collective website, Android app, iOS app, and future Collective application.

## Source of truth

Use the exact full-body reference attached to [GitHub Issue #182](https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/182) as **Ember**. The issue attachment is the project-visible source of truth.

- Reference image ID: `AccountUserId_7ebe781f696c819184ffdd1be7a8b304~refimage_a1377c2d08508191b3d07347cc111257`
- Project reference issue: [The Collective / Vision-Eyesight Issue #182 — Ember](https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/182)
- Original GitHub attachment: `https://github.com/user-attachments/assets/aa24f8ff-8d66-47e5-8c80-b6a6427277f1`
- Source library file ID: `libfile_e1664a2618888191b095a41cf8cc8d18`
- Required shared repository master path: `assets/brand/ember/ember-master.jpg`
- Original dimensions: 1024 × 1536 pixels (2:3 portrait).

## Immutable appearance

Ember is depicted as one woman with long, voluminous dark brown hair with warm golden highlights, amber-brown eyes, a fitted black futuristic armored suit with gold piping and hexagonal details, geometric gold earrings, and a glowing amber hexagonal energy motif above her open palm. The environment is dark with a gold honeycomb pattern.

This is an immutable character design. Do not generate, redraw, retouch, recolor, beautify, restyle, age, or otherwise alter her. Do not change her face, eyes, hair, outfit, proportions, signature glowing motif, or the visual character. Never create platform-specific alternate versions.

## Permitted technical handling

- Use the original master image wherever possible.
- For smaller UI placements, proportional resizing and non-destructive cropping are allowed only to fit the layout.
- Preserve the original aspect ratio and never stretch the image.
- Keep the full-body image available as the master even when a UI uses a portrait crop.
- Any derivative must be generated from the master, not from another derivative.
- Do not apply filters, generative fill, face enhancement, color grading, or AI upscaling that changes the appearance.

## Integration requirements

- Website: hero, Ember introduction, chat launcher, and any Ember guide presence use this source.
- Android: all Ember profile, assistant, onboarding, and guide surfaces use this source.
- iOS: all equivalent surfaces use this source.
- Future Collective apps: consume the same shared master or an approved lossless/proportional derivative.
- Use one shared asset path and a single source-of-truth manifest; do not maintain independently edited copies.

## Current implementation status

The reference has been saved successfully in the user's reference-image library and the decision has been recorded in Ember's identity documentation and both mobile app READMEs.

**The binary original is not yet committed to the repository.** The intended path `assets/brand/ember/ember-master.jpg` is a target, not an existing file. Website and mobile UI image replacements are therefore still pending. Do not report the image as deployed to every app until the original binary is present in the repository, all platform references are updated, and the resulting builds/previews have been checked.

## Acceptance checklist

- [ ] Commit the unmodified original to `assets/brand/ember/ember-master.jpg`.
- [ ] Add a shared asset manifest with source dimensions, hash, and usage guidance.
- [ ] Replace the website's legacy Ember portrait and SVG usage.
- [ ] Replace/add Ember visuals in Android app surfaces and verify all image-density variants.
- [ ] Replace/add Ember visuals in iOS asset catalogs and verify all target sizes.
- [ ] Search the entire repository for legacy Ember image references and document any intentional non-UI archival use.
- [ ] Verify visual consistency on phone and desktop layouts.
- [ ] Preserve the exact master and never regenerate the character.
