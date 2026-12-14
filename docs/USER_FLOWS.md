# HaqSathi user flows

Functional reference for the 25 frames in design/haqsathi_design_reference_final.html. Route names below are proposed; preserve screen content and visual hierarchy. PRD IDs are authoritative; state frames are reusable states, not necessarily separate routes.

| Screen | Proposed route / state | Behaviour | FR |
|---|---|---|---|
| 01 Sign Up | /auth | Role selection (citizen/lawyer registration; admin sign-in only), real auth, validation, sign-in link | 1 |
| 02 Onboarding | /consent | Explain privacy, legal limits, GPS option; record consent then role gate | 2 |
| 03 Lawyer Requests | /lawyer/requests | New/accepted/declined tabs, availability/pro bono, request details, accept/decline, hearing banner | 17,18,22,26 |
| 04 Lawyer Cases | /lawyer/cases | Owned cases, progress, hearing, shared updates, mark paid, new case | 20–24 |
| 05 Earnings | /lawyer/earnings | All time/month, actual fee and case aggregates, charts | 25 |
| 06 Lawyer Profile | /lawyer/profile | Edit permitted profile, office, hours, credentials status; settings entry | 4,26,33,38 |
| 07 Ask Rights | /citizen/rights | Type or speak, match articles, browse, expand exact text, listen, history | 6–11 |
| 08 Emergency Guide | /citizen/emergency | Reviewed checklist, contact input/fallback, confirmed SMS and dialer | 12–14 |
| 09 Find Lawyers | /citizen/lawyers/results | Verified available list, city/local distance, profile, request, report | 15–19 |
| 10 History & Case | /citizen/history | Saved questions, requests, shared case updates, accepted contacts, external share | 10,17,18,21,24,34 |
| 11 Admin Overview | /admin/overview | Real count-only dashboard, tabs for lawyers/reports/content | 37 |
| 12 License Review | /admin/lawyers/:id | Queue, checklist, evidence if approved, approve/reject with reason | 27,28,38 |
| 13 Reports & Audit | /admin/reports and /admin/content | Resolve reports, suspend, edit reviewed content/helplines, audit | 29,39,40 |
| 14 Discover Lawyers | /citizen/lawyers | Search, categories, nearby, top lawyers without fabricated ratings | 15,30 |
| 15 Filter Lawyers | filter modal | Experience, fee, distance, category, language, pro bono, availability; rating hidden | 31 |
| 16 Profile & Settings | /citizen/profile | Profile edit, language, theme, text size, delete history, logout | 3,5,35 |
| 17 Lawyer Portfolio | /citizen/lawyers/:id | Verified public profile, office directions, request/report, no phone before acceptance | 32,33 |
| 18 Send Request | /citizen/lawyers/:id/request | Purpose, description, optional articles, phone consent, submit once | 16 |
| 19 New Case | /lawyer/cases/new | Case details, optional accepted client, notes, fee, hearing/reminder, optional voice | 20–24 |
| 20 Report Lawyer | /citizen/lawyers/:id/report | Reason, optional details, confirm and submit | 19 |
| 21 Empty State | requests/list state | Zero items, availability/profile CTA | 36 |
| 22 Offline Mode | rights/offline state | Approved bundled content, history, emergency; online actions disabled | 36 |
| 23 Loading | discovery state | Progress, no fake results; error/retry if fetch fails | 36 |
| 24 Location Off | discovery permission state | Choose city or request permission; no blocking rights | 36 |
| 25 Request Sent | request success state | Only after committed response; view History/back to lawyers | 36 |

## End-to-end paths
- Auth: restore session -> trusted role/status -> consent if missing -> appropriate shell. Pending/rejected lawyers see status and resubmit; no self-approval. Suspended user gets clear restricted state. Logout clears private data. Provider cancel/error returns to auth. Confirm whether rights/emergency available before login.
- Citizen rights: enter text or permission-gated speech -> editable transcript -> match reviewed local articles -> result cards -> exact source + audio -> save/reopen/delete history. No match: browse articles or seek lawyer; no fabricated answer. Optional AI separately approved; never send situation text.
- Emergency: open from Rights banner/tab -> reviewed steps -> saved contact or manually enter -> optionally get current location in memory -> preview SMS and recipient -> OS composer; user sends. If denied, compose without location; no success claim for delivery. Verified helpline opens dialer. No automatic transmission.
- Discovery: Lawyers tab -> Discover -> category/search/filter -> Nearby results -> Portfolio -> request. City works without GPS; distance filter unavailable when no usable location; preserve filter selections on back. Only verified active available results; empty/error/retry state. No emergency required.
- Request: choose purpose, description, optional articles, consent -> validate -> submit online -> success only after server commit -> History status sent. Assigned lawyer receives request -> accept/decline once -> citizen refresh/realtime -> contact actions only after acceptance and required consent. Declined shows status without numbers. Duplicate tap/retry does not duplicate record.
- Lawyer verification: signup -> profile and submitted license -> pending -> admin queue -> approve or reject with reason -> applicant sees status and can resubmit. Verified profile appears in discovery; suspend removes listing and blocks new requests. Existing-client access after suspension requires owner decision.
- Cases: lawyer opens Cases -> New Case -> optionally select exactly one accepted request -> save -> private record and optional shared projection atomically -> schedule reminder if permitted -> advance stage / post explicitly visible update -> client sees shared projection and in-app notification. Private notes/fees never reach client. Mark paid updates earnings only. No voice attachment until storage decision.
- Admin: authenticated authorized role -> dashboard -> queue -> review -> decision and audit; reports -> dismiss/suspend with reason and audit; content -> edit draft -> actual reviewer/source/date -> publish reviewed version. Never expose question text in analytics.
- Settings: profile from History/header; lawyer settings from Profile; persist language/theme/text size, explicit history deletion confirmation, logout. External PDF/FIR share after accepted relationship; app never stores documents. Handle no installed handler.

## Shared states and navigation
Keep tab selection and scroll where reasonable, back returns to originating screen, no protected page after logout. Every network action supports loading, success, empty, error, timeout, retry and permission denial where relevant. Never show success on queued/failed server mutation. Offline history sync is separate from online request writes. Use accessible labels, English/Urdu RTL and large text for all states. Source discrepancies in PRD section 12 require approval, not visual redesign.
