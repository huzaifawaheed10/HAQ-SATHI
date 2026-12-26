# HaqSathi user flows

Functional reference for the 25 frames in design/haqsathi_design_reference_final.html. Route names below are proposed; preserve screen content and visual hierarchy. PRD IDs are authoritative; state frames are reusable states, not necessarily separate routes.

| Screen | Proposed route / state | Behaviour | FR |
|---|---|---|---|
| 01 Sign Up | /auth | Role selection (citizen/lawyer registration; admin sign-in only), real auth, validation, sign-in link | 1 |
| 02 Onboarding | /consent | Explain privacy, legal limits, GPS option; record consent then role gate | 2 |
| 03 Lawyer Requests | /lawyer/requests | New/accepted/closed tabs, availability/pro bono, request details, accept/decline, hearing banner | 17,18,22,26 |
| 04 Lawyer Cases | /lawyer/cases | Owned cases, progress, hearing, reminder, shared updates, stop sharing, mark paid, new case | 20–24 |
| 05 Earnings | /lawyer/earnings | All time/month, actual fee and case aggregates, charts | 25 |
| 06 Lawyer Profile | /lawyer/profile | Edit permitted profile, office, hours, credentials status; settings entry | 4,26,33,38 |
| 07 Ask Rights | /citizen/rights | Type or speak, match articles, browse, expand exact text, listen, history | 6–11 |
| 08 Emergency Guide | /citizen/emergency | Reviewed checklist, contact input/fallback, confirmed SMS and dialer | 12–14 |
| 09 Find Lawyers | /citizen/lawyers/results | Verified available list, city/local distance, profile, request, report | 15–19 |
| 10 History & Case | /citizen/history | Requests, shared case updates, accepted contacts, external share | 10,17,18,21,24,34 |
| 11 Admin Overview | /admin/overview | Real count-only dashboard, tabs for lawyers/reports/content | 37 |
| 12 License Review | /admin/lawyers/:id | Queue, checklist, evidence if approved, approve/reject with reason | 27,28,38 |
| 13 Reports & Audit | /admin/reports and /admin/content | Resolve reports, suspend, edit reviewed content/helplines, audit | 29,39,40 |
| 14 Discover Lawyers | /citizen/lawyers | Search, categories, nearby, top lawyers without fabricated ratings | 15,30 |
| 15 Filter Lawyers | filter modal | Experience, fee, distance, category, language, pro bono, availability; rating hidden | 31 |
| 16 Profile & Settings | /citizen/profile | Profile edit, language, theme, text size, logout | 3,5,35 |
| 17 Lawyer Portfolio | /citizen/lawyers/:id | Verified public profile, office directions, request/report, no phone before acceptance | 32,33 |
| 18 Send Request | /citizen/lawyers/:id/request | Purpose, description, optional articles, phone consent, submit once | 16 |
| 19 New Case | /lawyer/cases/new | Case details, optional accepted client, notes, fee, hearing/reminder, optional voice | 20–24 |
| 20 Report Lawyer | /citizen/lawyers/:id/report | Reason, optional details, confirm and submit; locked while the admin has an earlier report open | 19 |
| 21 Empty State | requests/list state | Zero items, availability/profile CTA | 36 |
| 22 Offline Mode | rights/offline state | Approved bundled content, history, emergency; online actions disabled | 36 |
| 23 Loading | discovery state | Progress, no fake results; error/retry if fetch fails | 36 |
| 24 Location Off | discovery permission state | Choose city or request permission; no blocking rights | 36 |
| 25 Request Sent | request success state | Only after committed response; view History/back to lawyers | 36 |

## End-to-end paths
- Auth: Google or Facebook sign-in may create a Citizen account for a person without an existing account. Restore session -> trusted role/status -> current-version consent if missing or outdated -> appropriate shell. Existing roles and application status take precedence; registration interest never assigns a role or submits an application. A consent version change requires renewed acceptance before consent-gated actions. Pending/rejected lawyers see status and resubmit; no self-approval. Suspended users get a clear restricted state. Logout clears private data. Provider cancel/error returns to auth. Confirm whether rights/emergency remain available before login.
- Citizen rights: enter text or permission-gated speech -> editable transcript -> match reviewed local articles -> result cards -> exact source + audio -> save/reopen/delete history. No match: browse articles or seek lawyer; no fabricated answer. Optional AI separately approved; never send situation text.
- Emergency: open from Rights banner/tab -> reviewed steps -> saved contact or manually enter -> optionally get current location in memory -> preview SMS and recipient -> OS composer; user sends. If denied, compose without location; no success claim for delivery. Verified helpline opens dialer. No automatic transmission.
- Discovery: Lawyers tab -> Discover -> category/search/filter -> Nearby results -> Portfolio -> request. Only listed, verified, active and currently consented lawyers appear; requests require availability. City works without GPS; distance filtering is unavailable without an allowed location; preserve filters on back. No emergency required.
- Request: choose purpose, description, optional articles, accept the current required consent, and separately choose whether to share the citizen’s phone -> submit online -> success only after server commit -> History status sent. Assigned active verified lawyer accepts/declines once and separately chooses whether to share their phone. Either number is returned only after acceptance and that owner’s explicit choice. Each owner can withdraw future in-app access; explain that a number already seen or copied cannot be recalled. Suspension cancels pending requests and notifies the citizen in-app. Declined/cancelled requests show status without numbers. Duplicate tap/retry does not duplicate a record.
- Lawyer verification: signup -> profile and submitted license -> pending -> admin queue -> approve or reject with reason -> rejected applicant can correct profile and credentials and resubmit. Verified profile appears in discovery; suspension removes listing, cancels pending requests and blocks case changes. Reinstatement requires manual admin approval and an explicit listing decision. The client keeps read-only access to previously shared history subject to active-account and current-consent rules.
- Case-share withdrawal: an active lawyer may withdraw during suspension or outdated consent. This privacy-only action does not open private case details. Deactivated accounts cannot act; the selected client retains the last shared snapshot and previously visible updates as read-only history.
- Cases: lawyer opens Cases -> New Case -> optionally link an accepted request -> separately choose whether to share with that selected client -> save private record and, only if opted in and client consent is current, the limited shared projection atomically -> schedule reminder if permitted -> advance stage / post explicitly visible update -> client sees shared projection and notifications. Linking alone does not share; one accepted request may link to multiple cases. Private notes, client name, fees and reminders never reach the client. Before withdrawal, show: “Stop sharing this case? The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.” Withdrawal freezes the client’s last shared snapshot while preserving read-only history. Progress is Filed 0%, Hearing 20%, Evidence 40%, Arguments 60%, Judgment 80%, Closed 100% and describes workflow only. Mark paid records the lawyer-entered state; no payment is processed. No voice attachment until separately approved.
- Notices: a bell with the number of new notices on Find a lawyer, History and Requests -> list, newest first, without names or case titles -> a notice opens History, Requests or the application. Shown notices are marked read. No push notifications.
- Hearing line: Requests shows one line for each open case with a hearing in the next 24 hours.
- Admin: authenticated authorized role -> dashboard -> queue -> review -> decision and audit; reports -> dismiss/suspend with reason and audit; suspended lawyer -> reinstatement only after a separate manual admin review; content -> edit draft -> actual reviewer/source/date -> publish reviewed version. Never expose question text in analytics.
- Settings: profile from History/header; lawyer settings from Profile; persist language/theme/text size, explicit history deletion confirmation, logout. External PDF/FIR share after accepted relationship; app never stores documents. Handle no installed handler.

## Shared states and navigation
Keep tab selection and scroll where reasonable, back returns to originating screen, no protected page after logout. Every network action supports loading, success, empty, error, timeout, retry and permission denial where relevant. Never show success on queued/failed server mutation. Offline history sync is separate from online request writes. Use accessible labels, English/Urdu RTL and large text for all states. Source discrepancies in PRD section 12 require approval, not visual redesign.
