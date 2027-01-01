# Release procedure

Install ZIP: `python3 tools/package.py`. CI runs syntax / all three Lua mock suites and builds a ZIP; no automatic production release on code push.

1. Publish a GitHub pre-release named Raid Lock 0.2.0-beta, upload the install ZIP, and describe unverified client behavior accurately.
2. CurseForge Author Portal: upload to the existing World of Warcraft project named Raid Lock — Raid Assistant (ID 1921323), Warlock category, MIT, English-only listing from CURSEFORGE-DESCRIPTION.md. Use an original logo.
3. File channel Beta, supported exact game version **Forever 1.60.1 and 1.60.2** (not Classic). Choose the correct flavor in the portal.
4. Verify the file's review state. An accepted upload does not mean moderator approval.
5. Future automation: use a project-specific CF_PROJECT_ID and an author upload token (not a public Core API key) in GitHub Actions secrets, following Nemesis's established workflow. Never put secrets in commits, chat, logs, or ZIP. The initial workflow is build-only until an authorized upload secret is configured.
6. Record in-game results separately in TESTING.md.

Author portal: https://authors.curseforge.com/
Official upload API: https://support.curseforge.com/support/solutions/articles/9000197321-curseforge-upload-api
