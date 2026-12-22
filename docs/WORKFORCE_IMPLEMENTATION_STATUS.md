# Workforce implementation — slice 1

Private ticket wallet validation and persistence adapter plus Node unit tests. This is deliberately not wired to production callables or UI. No production changes.

Next: align collection path with approved workforce schema and account deletion/export; wire protected callable commands and feature flag; test owner isolation in emulator; integrate Flutter profile and catalogue; then employment jobs, availability, applications, messaging, search and advertising.

Preserve immediate durable save behavior from docs/repairs/DISPATCH_CREDENTIAL_IMMEDIATE_SAVE_AND_ADMIN_ROSTER.md. Never equate self-report with verification. No live release until protected gates pass.
