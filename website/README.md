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
