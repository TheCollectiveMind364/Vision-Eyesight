# InventoryBots environment

Run `bash verify.sh` from this folder. The script checks the installed toolchain without changing accounts or starting agents.

Development machine probe, December 14, 2026
- Apple Silicon, macOS 27.2.1, Xcode 27.2, Swift 6.4.2. First-launch check passed.
- macOS, iPhone and simulator SDKs 27.2 include the checked framework directories. SDK presence alone does not establish model availability.
- Codex and Ollama CLI present. The app uses the system model when available. No external agent server, cloud key or global service is required.
- CoreSimulator was inaccessible from the restricted shell. Check Xcode destinations separately. Check developer account, signing team and permission dialogs interactively before device testing. Keep credentials outside the repository.

Use synthetic inventory only. Preserve the existing apps and database. See the [setup guide](../../docs/collective-bots-setup-guide.md).
