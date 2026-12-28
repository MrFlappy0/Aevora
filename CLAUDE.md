@PROJECT.md

# Aevora rules
- Read `CODEBASE_MAP.md`, `CURRENT_STATE.md` and the relevant `ROADMAP.md` item before a significant task; `DESIGN_SYSTEM.md` for UI.
- Do not touch `Delivery/`, `xcuserdata/`, `graphify-out/`, `.serena/`, `.build/`, `DerivedData/`.
- No tag, TestFlight, release, upload or CloudKit Production deployment without explicit authorization of the milestone and channel.
- Never delete an old app, data, CloudKit zone or preference. No destructive reset, history rewrite, or signing/version change outside `RELEASE_WORKFLOW.md`.
