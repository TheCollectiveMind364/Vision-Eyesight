# The Collective website

This directory contains the static public website for **The Collective** and **Collective Vision**.

## Local preview

No package installation or build step is required. From the repository root:

```sh
python3 -m http.server 8000 --directory website
```

Then open `http://localhost:8000`.

## Deployment

The repository workflow at `.github/workflows/pages.yml` validates the HTML/JavaScript and deploys this directory to GitHub Pages after changes are pushed to `main`.

For deployment to succeed, GitHub Pages must be enabled for the repository with **GitHub Actions** as the publishing source. The workflow does not change repository Pages settings.

## Content and accuracy

- The website distinguishes project work in progress from concept demonstrations and long-term ambitions.
- Do not add claims about live integrations, connected devices, production AI, satellite connectivity, user counts, funding, or measured outcomes unless they have been independently verified and documented.
- The public participation link currently points to the repository's GitHub Issues page. There is no website signup form or mailing-list backend.
- Do not add analytics, tracking, or data-collection scripts without an explicit privacy review and a clear disclosure.

## Domain

No custom domain is configured in this directory. Add a `CNAME` file and update DNS only after the domain has been selected and verified.

## Ember website experience

The current website layer adds:
- A visitor-facing Ember guide panel and a short browser-generated spoken greeting.
- Optional spoken replies through the visitor's browser speech synthesis after the visitor turns voice on.
- Optional speech-to-text input where the browser supports the Web Speech API. Browser speech recognition may process audio through the browser/device provider; the site does not upload or store microphone recordings itself.
- Pointer and touch reactions that highlight the guide while visitors explore navigation and program links.
- Program cards describing Collective Vision, Hive, smart-glasses interoperability, Ember, learning, accessibility, and wellbeing.

These are interface enhancements, not proof of a deployed conversational AI backend. `website/ember-chat-config.js` must contain only the public Ember service URL. If it is empty, chat messages are not sent. Do not add provider keys to website files.

The website now displays the exact full-body Ember reference attached to GitHub Issue #182. The legacy `website/ember-3d.jpg` and `website/ember.svg` are not the approved visual identity and must not be substituted. The issue attachment is used directly until the original binary can be committed to the shared asset directory.

Natural full-body walking, facial animation, and studio-quality generated speech require a properly rigged character and a dedicated animation/voice pipeline. CSS motion and browser speech are an initial interaction layer, not a substitute for that production work.
## Vercel public domain

The connected Vercel project is `vision-eyesight` and its verified project domain is `https://vision-eyesight.vercel.app/`. Production updates should be released from the reviewed `main` branch after the website PR is approved. Preview deployments are expected for review branches, but a preview must be checked against the exact commit before it is shared as current.

Do not promote a preview to production until the character assets, page content, privacy notice, Ember backend state, and mobile layout have been reviewed.

## Canonical Ember image — owner decision, December 16, 2026

The saved full-body reference named **Ember** is now the one authoritative visual identity for every Collective website and application. Her appearance must not be changed. Do not regenerate, redraw, retouch, restyle, recolor, or substitute a different image. Only proportional crops/resizing for responsive layout are allowed. The shared master is planned at `assets/brand/ember/ember-master.jpg`; the binary source still needs to be committed and the website switched to it. Until then, the existing `ember-3d.jpg` remains a legacy display asset and must not be described as the newly approved master. See [the canonical visual standard](../assets/brand/EMBER_VISUAL_STANDARD.md).

## Canonical Ember artwork — GitHub Issue #182

The exact approved full-body Ember image is attached to [GitHub Issue #182](https://github.com/TheCollectiveMind364/Vision-Eyesight/issues/182). The website now references that original issue attachment directly for the guide portrait, feature image, chat launcher, and chat header. Do not replace it with the legacy `ember-3d.jpg` or `ember.svg`. Preserve the original appearance; only responsive proportional sizing/cropping is permitted. The shared binary asset should still be vendored into the repository when a binary-safe upload path is available, so the site does not depend indefinitely on an issue attachment URL.


## Ember motion and interaction behavior

The current website uses the unmodified full-body image attached to Issue #182. The page adds layout-only motion (a restrained vertical idle/attention bob), pointer parallax, section-aware guide text, keyboard focus attention, and a short visual ripple on pointer/touch interaction. The image itself is not edited: no filters, recoloring, face changes, generative alterations, or stretching are permitted. The image remains proportional and fully visible in the feature and chat identity slots.

This is a 2D presence effect, **not true walking, skeletal animation, lip-sync, or facial animation**. Those require a separately built and tested character-rig/animation pipeline that preserves the canonical appearance. Browser speech is optional and visitor-initiated; natural AI conversation remains unavailable until the service is deployed, configured with secrets, and tested end-to-end.

## Manual acceptance checks before public release

- [ ] Confirm the Issue #182 image loads on the guide, feature panel, chat launcher, and chat header.
- [ ] Confirm the full character remains proportional and recognizable at desktop, tablet, and phone widths.
- [ ] Confirm no CSS filter, tint, recolor, or stretch changes the source image.
- [ ] Confirm pointer movement, touch feedback, keyboard focus, and active-section guide copy work.
- [ ] Confirm reduced-motion preference disables decorative animation.
- [ ] Confirm the navigation menu, tabs, sample inventory controls, privacy link, and GitHub links work.
- [ ] Confirm chat clearly reports the disconnected state until the service URL is configured.
- [ ] Confirm voice features are opt-in and unsupported browsers get a clear disabled state.
- [ ] Verify all links, page metadata, mobile layout, and browser console before deployment.
- [ ] Do not promote to production until Ember's service is securely configured and the public-facing claims are reviewed.


### Visitor voice control

The Ember voice button is a visitor-controlled on/off switch. The first activation opts in and speaks the greeting; activating it again cancels speech and opts out. Navigation narration is only spoken while the visitor has opted in. Speech is canceled when the page is hidden or unloaded. Unsupported browsers receive a disabled control with an explanatory label. The page must never start spoken audio automatically.


### Accessibility and touch targets

The chat controls and main navigation include visible keyboard-focus states. Primary chat controls use a minimum 44px target where practical for touch accessibility. Decorative animation respects the visitor's reduced-motion preference; focus outlines remain visible.
