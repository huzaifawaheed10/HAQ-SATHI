# HaqSathi: Lessons Learned from the First Attempt

The old implementation must not be reused. These lessons explain what went wrong so the rebuild avoids it.

## 1. What the old implementation was

A Flutter project built in small zip "milestones" delivered by Claude: Milestone 1 (theme, shell, Ask Rights), 2 (emergency, lawyer discovery, history), 3 (sign-in by role, lawyer requests and cases, basic admin), and a Milestone 4 that was **started but never finished or delivered** (lawyer earnings and profile, settings, admin reports and content). All data was in memory. **Firebase was never connected.** The old files are untouched at their original location and not included in this rebuild package.

## 2. Process mistakes

1. **Code was never compiled.** The assistant had no Flutter SDK, so every milestone was written blind. Errors appeared only on the owner's machine. *Fix:* the new agent must run `flutter analyze`, `flutter test` and `flutter run` itself after each task.
2. **Milestone slicing frustrated the owner**, who asked for the complete project at once. *Fix:* deliver complete, tested vertical slices per phase and keep the app runnable at every step.
3. **Package versions were chosen without running `pub get`.** *Fix:* use `flutter pub add` and record resolved versions in `ARCHITECTURE.md`.
4. **The design changed several times** (green/gold prototype, a blue Material 3 restyle copied from a course repo, then the owner's own design). *Fix:* only the final HTML design file is authoritative for visuals.

## 3. Environment problems that cost time

- Commands were first given for Command Prompt while the owner used PowerShell (`%VAR%` does not work in PowerShell). *Fix:* give PowerShell commands, quote every path.
- Paths contain spaces and parentheses (`APP DEVELOPMENT (LAB)`) and the Windows user name contains spaces. *Fix:* create the project in a simple path such as `D:\dev\haqsathi`.
- `flutter create` needs an output directory argument; running it in `C:\Windows\System32` was a mistake.
- Editing `pubspec.yaml` by pasting produced **duplicate `flutter:` keys** and an invalid file. *Fix:* use `flutter pub add` and edit only the `assets:` lines.
- A multi-line PowerShell command pasted into the terminal left the shell stuck at a `>>` prompt. *Fix:* give short single-line commands or script files.
- The owner has no Android Studio and no Mac. iOS builds are impossible from Windows.

## 4. Architectural weaknesses of the old code

- Screens used in-memory providers with demo data and no repository layer; replacing it with Firebase would have required rewriting providers.
- Lawyer profile fields were mutated directly on shared objects; no immutable models or `copyWith`.
- Roles were chosen on the Sign Up screen (including Admin); there was no real authorization.
- Private case data and shared case data lived in one object, which cannot be protected by Firestore rules.
- No tests, no localization infrastructure (Urdu was a flag on cards), no offline caching beyond bundled data.

## 5. UI problems found (and the verified fixes)

- Text smaller than 10 px and buttons under 44 px: fixed by raising small sizes about 1 px and setting min height 44.
- Titles wrapped onto two lines when a header chip was wide: shorten titles ("Nearby Lawyers", "Arrest Guide", "Profile") and shorten chips ("Peshawar" instead of "GPS: Peshawar").
- Text pseudo-icons above navigation labels ("Ask" above "Rights"): replaced by outline icons.
- Large empty areas at the bottom of short screens: filled with relevant cards (tips, checklists, notes).
- The design file contained duplicate flows from repeated generation; the cleaned file is `haqsathi_design_reference_final.html`.

## 6. Content and legal issues

- Summaries and article numbers were written from memory and are unreviewed. Only 12 of the Articles in scope exist in the draft JSON.
- Helpline numbers in the design are unverified.
- The design's sample data is internally inconsistent (see PRD.md section 12).

## 7. Unverified assumptions (verify before relying on them)

- Supabase phone OTP provider availability and SMS cost.
- Supabase storage, auth, realtime, database and Edge Function limits on the free plan.
- Gemini free-tier limits and the current model names.
- Facebook login requirements.
- Urdu text-to-speech voices on the target devices (Urdu `ur-PK` availability varies).

## 8. Recommendations

1. Set up the environment first and prove `flutter run -d chrome` and an Android target work before writing features.
2. Build the design system and bundled fonts first; check every screen against the design file.
3. Write domain models, repositories (with fakes) and tests before screens.
4. Verify free-tier assumptions in week one and record results in `ARCHITECTURE.md`.
5. Get a legal reviewer early; it is the slowest dependency.
6. Keep the app runnable on `main` at all times.

## 9. Additional rebuild environment notes
Previous terminal logs show Java 17 configured, wireless Android detection, SDK relocated to C:\Android\Sdk and platforms 35/36 installed. A later build reached Kotlin compilation but failed closing incremental caches. Verify actual environment anew; NDK 28.2.13676358 was required by the old build, not necessarily the new one. Cross-drive cache issue was suspected, not proven; disabling incremental compilation was suggested, not verified. Do not automatically change global settings. Use a simple project path, inspect the actual shell (CMD vs PowerShell), quote paths, and prove a fresh Android build. Do not treat browser tests as proof of Android functionality.
## Confirmed Windows build cache issue (2026-12-14)

The Kotlin incremental cache failure was caused by the project on `D:` and the default Pub cache on `C:`. The error reported that the project and cache files had different filesystem roots. Setting `PUB_CACHE` to the ignored project-local `.pub-cache/` directory, then running `flutter clean`, `flutter pub get`, and `flutter build apk --debug` resolved the failure. Keep this as a process-level setting for this workspace; do not change global Flutter or Java settings.

