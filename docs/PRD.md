# HaqSathi: Product Requirements Document (PRD)

**Version:** 2.1 (30 December 2026). Where [decisions.md](decisions.md) says something newer, that counts.
**Project:** App Development semester project
**Team:** Huzaifa Waheed (24PWBCS1262, team lead), Kaleem Ullah (24PWBCS1181), Inayat Ullah (24PWBCS1303)
**Design source of truth:** `design/haqsathi-3d-design.html` (25 screens in six flows)

---

## 1. Overview

HaqSathi ("Companion for Your Rights") is a mobile app that explains the Fundamental Rights in the Constitution of Pakistan (Articles 8 to 28) in simple English and Urdu, guides people through situations such as arrest, and connects them with verified lawyers. Lawyers also get tools to manage their cases, track progress, share updates with clients, and track their fees.

The app gives legal information, not legal advice. Advice comes from verified lawyers.

## 2. Problem

Many people do not know their basic rights. When something happens, such as an arrest without a warrant, a tenant dispute or unpaid wages, they do not know what the law says or whom to ask. Constitutional and legal language is hard to read, most material is in English, and lawyers feel expensive or intimidating.

Existing apps such as Vakeel Online and Attornea mainly help people who already know they need a lawyer. HaqSathi starts earlier, with rights education and guided help, and then connects the user to a lawyer. People who have no emergency but want to discuss a legal question can also find and consult a lawyer.

## 3. Goals

- Let a user describe a problem in their own words and see which constitutional rights apply.
- Show the exact article text next to a simple English or Urdu explanation, with a clear source label.
- Give a calm, step-by-step emergency guide for police arrest situations.
- Let people find lawyers through search, categories and filters, even when there is no emergency.
- Connect citizens to nearby verified lawyers through a simple request flow.
- Help lawyers manage cases, hearing reminders, progress updates and fees.
- Cost nothing to build and run for the semester (free tiers only).

## 4. Non-goals (future work)

- In-app payments, donations and funds.
- In-app chat and video calls.
- Written reviews of lawyers. There are only stars, from citizens whose request the lawyer accepted.
- Pashto content.
- Push notifications to closed apps (outside current scope; delivery infrastructure and costs not approved).
- A free-form chatbot over the whole Constitution.
- Complaint templates and PDF export.
- In-app secure file storage (documents are shared through the phone's share sheet).

## 5. Users and roles

| Role | Description | Main needs |
| --- | --- | --- |
| Citizen | Any person with limited legal knowledge, including low-literacy users. | Read rights, use the emergency guide, find and consult lawyers, send requests, follow case progress. |
| Lawyer | A verified legal professional. | Receive requests, accept or decline, manage cases, post updates, track fees. |
| Admin | A trusted person (a team member in the semester project). | Verify lawyers, handle reports, review content, suspend lawyers. |

## 6. Functional requirements

### 6.1 Accounts and profiles

- **FR-1:** Sign up and sign in with a name, a phone number and a code from an SMS, with Google, or with Facebook. The phone code and Facebook work once they are switched on in Supabase; until then the page says so. Every new account is a citizen. The cards Citizen, Lawyer and Admin never give a role: the Lawyer card leads to the application, and administrators are set in the database by hand.
- **FR-2:** Show the current Privacy & Safety consent before restricted account features. Record its version and acceptance time; require renewed consent when the required version changes.
- **FR-3:** Citizen profile: name, phone, city, emergency contact, sign-in method, simple activity summary.
- **FR-4:** Lawyer profile: specialization, years of experience, languages, consultation fee, short bio, city, phone, license number (read-only, set by the admin), verification status.
- **FR-5:** Settings: language (English or Urdu), light or dark mode, text size, delete my history, privacy note, log out.

### 6.2 Rights explainer

- **FR-6:** A "Describe your situation" box accepts typed or spoken text and matches it to the relevant articles using keywords.
- **FR-7:** Each result is an answer card with "Based on Article X", a simple explanation in English or Urdu, an expandable exact article text taken from the official PDF, and a label that says whether somebody has reviewed the summary.
- **FR-8:** A Listen button reads the simple explanation aloud.
- **FR-9:** Users can browse Articles 8 to 28 directly by article number.
- **FR-10:** Every user question and its matched articles is saved to the user's history and can be reopened or deleted.
- **FR-11 (optional, not built):** An "Explain simply" button that asks an AI to rewrite an article in simpler words. The app uses no AI.

### 6.3 Emergency help

- **FR-12:** An emergency button opens the arrest guide: rights, what to do, what to avoid, and the key articles (9, 10, 13, 14).
- **FR-13:** A family alert opens a pre-filled SMS to the saved emergency contact, with the user's location link if available.
- **FR-14:** A helplines list with tap-to-call. Numbers must be verified from official sources before release.

### 6.4 Lawyers and requests

- **FR-15:** Citizens see verified, available lawyers found from the Discover home (search, top categories, nearby lawyers, top lawyers) and sorted by distance from their device location or chosen city, showing specialization, city, experience, languages, fee and a free-cases tag.
- **FR-16:** A citizen sends a request with a purpose (Emergency, Legal issue or Just a consultation), a short description and any matched article numbers.
- **FR-17:** A lawyer accepts or declines. The citizen sees the status in History. If the lawyer is suspended, still-pending requests are cancelled and the citizen receives an in-app notification.
- **FR-18:** After acceptance, each side can see a tap-to-call action only when that phone's owner explicitly chose to share it. Either owner can withdraw permission for future in-app access; the other person may already have seen or copied the number.
- **FR-19:** A citizen can report a lawyer with a reason and optional details.

### 6.5 Lawyer case management

- **FR-20:** A lawyer adds a case: title, client name, court, case type, date and time, reminder time, private notes, fee and payment status, and an optional voice note.
- **FR-21:** The lawyer chooses exactly which accepted client, if any, receives the case. Linking a case does not share it. Only the title, date, court, progress and shared updates reach that client. Private notes, fees, reminders and internal client details never do. An owning lawyer with an active account can withdraw future sharing after a clear warning even while suspended or missing current consent; a deactivated account cannot. This privacy-only action does not grant private case access. The client retains history already shared.
- **FR-22:** Hearing reminders: a local notification fires at the chosen time before the hearing. A banner shows upcoming cases when the app is open.
- **FR-23:** Case tracking: stages Filed, Hearing, Evidence, Arguments, Judgment, Closed, with a percentage complete, a dated timeline of updates, and a per-update visible-to-client switch. Reaching Closed marks the case done.
- **FR-24:** A shared case notifies the client in the app when it is added, when a shared update is posted, and when the lawyer withdraws future sharing. A client whose request is cancelled after lawyer suspension also receives an in-app notification. The client sees the stage, progress bar and shared updates already made available to them.
- **FR-25:** Earnings dashboard (lawyer only): money received, money still to receive, total, completed, pending and free cases, average fee, a bar chart by month, cases by type, cases by court, a done versus pending chart, and an All time or This month filter. The figures come from fees the lawyer enters. Display PKR; calendar-month boundaries use Asia/Karachi and received amounts use `paid_at`. The app does not process payments. The aggregate RPC is deferred until the dashboard phase.

### 6.6 Lawyer availability

- **FR-26:** A lawyer can switch availability on or off and mark whether they take free cases.

### 6.7 Admin

- **FR-27:** See lawyers waiting for verification with license number, and approve or reject them.
- **FR-28:** See verified lawyers and suspend them. Reinstatement requires separate manual admin approval; suspended lawyers are removed from discovery and their pending requests are cancelled.
- **FR-29:** See reports from citizens and suspend the lawyer or dismiss the report.

### 6.8 Discovery and consultation

- **FR-30:** The Lawyers tab opens a Discover home with a search box, a filter button, top categories (Property, Criminal, Family, Labour, Rights, Tax), nearby lawyers and top lawyers, plus a note that people can talk to a lawyer without an emergency.
- **FR-31:** A filter sheet narrows lawyers by work experience, distance, consultation fee, minimum rating, category and language, with switches for free cases only and available now.
- **FR-32:** A lawyer portfolio page shows the lawyer's initials, specialization, distance, availability, years of experience, the number of cases that the lawyer keeps in HaqSathi, consultation fee, about, practice areas, courts, languages, education, case highlights and the office with hours and a Get Directions button.
- **FR-33:** A lawyer sets an office address, office hours and an exact pin from the device location. Without a pin the city centre is used for distance.
- **FR-34:** A citizen can share documents with an accepted lawyer through the phone's share sheet or WhatsApp. HaqSathi does not store the files.

### 6.9 Profile and settings

- **FR-35:** A citizen profile and settings screen holds name, phone, city, emergency contact, language, text size, dark mode, a privacy note and Delete my history.

### 6.10 Feedback states

- **FR-36:** The app shows designed states for an empty list, offline mode, loading, location off and request sent.

### 6.11 Admin console additions

- **FR-37:** Admin Overview shows verified, pending and rejected lawyers, open reports, requests by status, questions asked, verified lawyers by city and the most searched articles (counts only).
- **FR-38:** License review shows the lawyer's details and a checklist. Rejecting requires a reason that the lawyer sees, with a Resubmit for review button.
- **FR-39:** Admin Content manages helplines (name and number) and records who reviewed an article and when. The summaries themselves are part of the app; a changed text counts as a draft again.
- **FR-40:** An activity log records approvals, rejections, suspensions, reinstatements and content edits with times.

## 7. Non-functional requirements

- Works on a mid-range Android phone; the core rights features work offline.
- All screens usable in English and Urdu (right-to-left text for Urdu).
- Responsive on small screens; supports large text and dark mode.
- Touch targets of at least 44 px and readable text (nothing below 10 px).
- No question and no personal detail is sent to an AI service, because the app uses none.
- Citizen GPS is used transiently for local sorting or explicitly approved SMS sharing and is never stored or uploaded. A lawyer may publish an office pin with consent.
- Clear error and empty states: no internet, permission denied, no results.
- Free services only.

## 8. Success measures

- The full demo story works on a real phone without errors: a person is stopped by police, describes the situation, sees the rights with article numbers, finds a nearby lawyer and sends a request; the lawyer accepts, adds a case and shares an update; the client sees it.
- A person with no emergency can search the Discover home, filter, open a portfolio and send a consultation request.
- At least 5 to 8 people complete a usability test, and the top issues found are fixed.
- Every article summary used in the demo has been reviewed by a law student or lawyer.

## 9. Risks and assumptions

| Risk | Mitigation |
| --- | --- |
| Legal accuracy: summaries and article numbers could be wrong. | Legal reviewer; exact text always shown beside the summary; disclaimer visible. |
| Free tier limits. | Offline data, fallbacks, and verifying plan limits before relying on a service. |
| Rules about how lawyers may be listed or advertised. | Ask the instructor or a law student; present the app as a connection platform. |
| Scope is large for one semester. | Build in priority order (MVP first); drop optional items if time runs short. |

## 10. Priorities

- **Must have (MVP):** sign-in with roles, consent screen, rights explainer with answer cards (Articles 8 to 28, English and Urdu, audio), emergency guide, Discover and lawyer list with location sorting, request with accept or decline, history, citizen and lawyer profiles, admin verification.
- **Should have:** case management with reminders, case tracking and shared updates, earnings dashboard, report a lawyer, settings, feedback states, phone and SMS links, admin Overview and Content.
- **Could have:** voice notes, ratings and filters beyond distance and fee (all built), "Explain simply", a map of lawyers, bookmarks (not built).
- **Future work:** payments, chat, Pashto, push to a closed app, complaint templates, in-app file storage.

## 11. Screens (from the design reference)

- **Account (2):** 01 Sign Up, 02 Consent.
- **Lawyer (4):** 03 Requests, 04 Cases, 05 Earnings, 06 Profile.
- **Citizen (4):** 07 Ask Rights, 08 Emergency, 09 Nearby Lawyers, 10 History & Case.
- **Admin (3):** 11 Overview, 12 Verification, 13 Reports & Content.
- **Supporting (7):** 14 Discover Lawyers, 15 Filter Lawyers, 16 Profile & Settings, 17 Lawyer Portfolio, 18 Send Request, 19 New Case, 20 Report Lawyer.
- **Feedback states (5):** 21 Empty State, 22 Offline Mode, 23 Loading, 24 Location Off, 25 Request Sent.


## 12. What was decided later

- The app is a semester project and is not published. So there is no release, no legal review before one, and no paid service.
- The design decides what a screen shows. All names, numbers, ratings, dates and "Verified" marks in it are examples: the app shows real values or says that there are none.
- "Reviewed" and "Verified" appear only where they are true. The summaries of the articles are drafts until somebody has reviewed them, and only a debug build shows the drafts.
- Built after all, although an earlier decision had left them out: saved questions, voice notes, ratings, distances, the location link in the family SMS, sharing a document from the app.
- The phone code and Facebook are built (decided on 30 December 2026), but not switched on in Supabase. An SMS costs money, and Facebook needs an app in the name of the owner.
- Not built: "Explain simply".
- A bar card is a photo, not a PDF, and is optional.
- The reasons, and every place where a screen differs from the design, are in [decisions.md](decisions.md).
