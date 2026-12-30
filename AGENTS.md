# HaqSathi repository instructions

Build a fresh Flutter/Dart application with Supabase/PostgreSQL. Do not reuse or repair legacy source. Android-first, semester/free-tier constraints. No application implementation before owner approves Phase 0.

## Read and follow
- docs/PRD.md: approved scope and FR IDs, priorities and unresolved decisions.
- docs/ARCHITECTURE.md: proposed stack and dependency boundaries; confirm Phase 0.
- docs/SUPABASE.md: proposed backend schema, policies, deployment and tests.
- docs/USER_FLOWS.md: navigation and screen behaviour.
- docs/decisions.md: what the owner decided, the newest at the end.
- design/haqsathi-3d-design.html: only visual source of truth, with the rules for the look in the notes at its start. Read the frames of the page in question; do not redesign or copy the drawn phone. Its sample content is not a requirement. design/haqsathi_design_reference_final.html is the design before it.
- content/articles_draft_UNREVIEWED.json: draft fixture only, never production legal content.

Latest explicit owner decisions override earlier documents; product PRD defines functionality, approved architecture/backend defines implementation. Resolve contradictions before affected work. Do not silently change scope, design, stack, cost or data/privacy rules.

## Engineering rules
Feature-first, immutable typed domain, repository contracts, data adapters, state controllers, reusable theme/components. Prefer minimal dependencies and clear names (snake_case files, PascalCase types). Inspect actual packages and utilities; do not introduce duplicate DI/state management. Preview automated fixes and apply only scoped approved changes. Never query backend directly in UI. Real authentication and RLS, least privilege and separate public/private/shared data. No service-role key in app; no sensitive logs or citizen GPS storage. No unreviewed legal advice or fake verification/metrics. No unsupported features merely because a mockup includes them. Do not deploy, incur costs, reset remote database, commit or push without explicit permission.

## Verification
Inspect environment, use actual shell syntax and quoted Windows paths. Use flutter pub get, format changed files, flutter analyze, flutter test, relevant device integration tests and APK build at phase gates. Validate migrations/RLS on isolated local/staging resources. Report actual commands and outcomes, skipped tests and blockers. Keep app runnable and write new decisions in docs/decisions.md. Do not claim physical device or hosted backend verification unless performed. Preserve user changes; do not delete unrelated files.


## Legal Content and Source Documents

The `content/sources/` directory contains original legal reference documents, including the Constitution of Pakistan.

- Use these documents as the primary reference for constitutional content.
- Extract relevant articles according to the scope defined in PRD.md.
- Preserve exact article numbers, official wording, exceptions and legal references.
- Prepare understandable English and Urdu summaries.
- Generate bilingual search keywords for offline rights matching.
- Maintain source filenames, PDF page references, amendment versions and review status.
- Never fabricate constitutional provisions or legal interpretations.
- Treat AI-generated summaries as unreviewed until approved by a qualified legal reviewer.
- Only bundle approved legal content into production application assets.
- Do not modify the original source PDFs.
