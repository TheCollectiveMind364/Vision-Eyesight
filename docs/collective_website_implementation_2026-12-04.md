# The Collective Website — Collective Vision Platform

**Date:** 2026-12-04  
**Status:** Initial responsive static-site foundation created on a ChatGPT contributor branch; not yet merged, deployed, or owner-approved for publication.

## Scope
- Additive website implementation under `website/`; existing app and project files remain untouched.
- Visual direction follows the Collective Vision Hive Mind identity: near-black surfaces, amber/gold accents, honeycomb geometry, connected-node motifs, and responsive layouts.
- Homepage identifies The Collective as the broader initiative and Collective Vision as its connected product platform, with an ecosystem overview and product entry point.
- Includes ecosystem overview, concept workflow tabs, human-centered principles, and project repository link.
- Adds a GitHub Actions Pages deployment workflow with pull-request JavaScript and HTML validation before publication.

## Files
- `website/index.html`
- `website/styles.css`
- `website/script.js`
- `.github/workflows/pages.yml`

## Important limitations
- All demonstrations are illustrative; no live business, healthcare, inventory, or AI services are connected.
- No API keys, visitor accounts, or data collection are introduced.
- A custom domain has not been selected; no `CNAME` file or DNS configuration is included.
- GitHub Pages availability and repository visibility/plan restrictions must be confirmed in repository settings.
- Workflow deployment can only be verified after merge to `main`, GitHub Pages configuration, and a successful Actions run. No deployment or custom domain is claimed by this PR.

## Review checklist
- Inspect mobile and desktop layouts in a browser.
- Verify keyboard navigation, contrast, and reduced-motion behavior.
- Confirm GitHub Pages is enabled with GitHub Actions as the source.
- Obtain owner approval before merging/publishing.
- After deployment, record the verified Pages URL and add it to the repository Website field.
