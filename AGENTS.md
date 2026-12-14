# HaqSathi repository instructions

Build a fresh Flutter/Dart application with Supabase/PostgreSQL. Do not reuse or repair legacy source. Android-first, semester/free-tier constraints. No application implementation before owner approves Phase 0.

## Read and follow
- docs/PRD.md: approved scope and FR IDs, priorities and unresolved decisions.
- docs/ARCHITECTURE.md: proposed stack and dependency boundaries; confirm Phase 0.
- docs/SUPABASE.md: proposed backend schema, policies, deployment and tests.
- docs/USER_FLOWS.md: navigation and screen behaviour.
- docs/TASKS.md: roadmap, acceptance and live progress.
- docs/LESSONS_LEARNED.md: prior mistakes.
- design/haqsathi_design_reference_final.html: only visual source of truth. Read relevant actual frames; do not redesign or copy fake phone chrome. Old Firebase labels/sample content are not implementation requirements.
- content/articles_draft_UNREVIEWED.json: draft fixture only, never production legal content.

Latest explicit owner decisions override earlier documents; product PRD defines functionality, approved architecture/backend defines implementation. Resolve contradictions before affected work. Do not silently change scope, design, stack, cost or data/privacy rules.

## Skills (load only relevant instructions)
- .agents/skills/flutter-clean-arch/SKILL.md for architecture/features.
- .agents/skills/dart-add-unit-test/SKILL.md for domain logic.
- .agents/skills/dart-run-static-analysis/SKILL.md for analyzer and fixes.
- .agents/skills/flutter-add-widget-test/SKILL.md for widget behaviours.
- .agents/skills/flutter-add-integration-test/SKILL.md for end-to-end tests.
- .agents/skills/flutter-build-responsive-layout/SKILL.md for screens.
- .agents/skills/flutter-fix-layout-issues/SKILL.md for layout defects.
Project contracts override generic skill examples. Inspect actual packages and utilities; do not introduce duplicate DI/state management or assumed helper classes. Preview automated fixes and apply only scoped approved changes.

## Engineering rules
Feature-first, immutable typed domain, repository contracts, data adapters, state controllers, reusable theme/components. Prefer minimal dependencies and clear names (snake_case files, PascalCase types). Never query backend directly in UI. Real authentication and RLS, least privilege and separate public/private/shared data. No service-role key in app; no sensitive logs or citizen GPS storage. No unreviewed legal advice or fake verification/metrics. No unsupported features merely because a mockup includes them. Do not deploy, incur costs, reset remote database, commit or push without explicit permission.

## Verification
Inspect environment, use actual shell syntax and quoted Windows paths. Use flutter pub get, format changed files, flutter analyze, flutter test, relevant device integration tests and APK build at phase gates. Validate migrations/RLS on isolated local/staging resources. Report actual commands and outcomes, skipped tests and blockers. Keep app runnable and update docs/TASKS.md after each slice. Do not claim physical device or hosted backend verification unless performed. Preserve user changes; do not delete unrelated files.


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
