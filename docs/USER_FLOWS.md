# HaqSathi: screens and navigation

The 25 screens of [the design](../design/haqsathi-3d-design.html), where they are in the app, and what they do. Where a screen looks different, decisions.md says why: [what a screen shows](decisions.md#job-13-the-design-decides-28-december-2026), and [the 3D look](decisions.md#job-14-the-3d-design-30-december-2026). The FR numbers are from [PRD.md](PRD.md).

## The 25 screens

| Screen | Address in the app | What it does | FR |
|---|---|---|---|
| 01 Sign Up | `/auth` | Cards for Citizen, Lawyer and Admin. Name, phone number and the code from an SMS, or Google or Facebook. The headline opens Ask Rights, which needs no account | 1 |
| 02 Privacy & Safety | `/consent` | Three cards and one button, which saves the consent. The full text opens from a link. The switch lets the app read the location after a tap | 2 |
| 03 Requests | `/lawyer/requests` | New, accepted and declined requests, accept or decline, availability and free cases, a line for each hearing in the next 24 hours | 17, 18, 22, 26 |
| 04 My Cases | `/lawyer/cases` | Stage, fee, voice note, quick update for the client, upcoming hearings | 20 to 24 |
| 05 Earnings | `/lawyer/earnings` | All time or this month: money received and due, cases by area and state. The figures come from the fees that the lawyer entered | 25 |
| 06 Profile (lawyer) | `/lawyer/profile` | The public profile and its form, with office, hours and pin | 4, 26, 33 |
| 07 Ask Rights | `/citizen/rights` | Type or speak a question, or take a book from the shelf. The articles that fit are the pages of an open book, in English and Urdu, to read or to listen to. Works offline | 6 to 9 |
| 08 Arrest Guide | `/citizen/emergency` | Steps, SMS to the family, helplines. Works offline | 12 to 14 |
| 09 Nearby Lawyers | `/citizen/nearby-lawyers` | The list, by distance after "Near Me", or by city. Send Request, Profile and Report on each card | 15 to 19 |
| 10 My Cases & History | `/citizen/history` | Shared cases, requests, contact with an accepted lawyer, saved questions, dates | 10, 17, 18, 21, 24, 34 |
| 11 Admin Overview | `/admin/overview` | Real numbers only | 37 |
| 12 Verify Advocate | `/admin/application` | One application: details, photo of the bar card, checklist, approve or reject with a reason. The list is at `/admin/lawyer-applications` | 27, 28, 38 |
| 13 Reports & Content | `/admin/reports`, `/admin/content` | Reports with suspend or dismiss, the log and its summary. Content changes helplines and records reviews | 29, 39, 40 |
| 14 Find a Lawyer | `/citizen/lawyers` | Search, categories, nearby lawyers and top lawyers | 15, 30 |
| 15 Filter By | `/citizen/lawyer-filters` | Experience, distance, fee, rating, category, language, free cases, available now, saved filters | 31 |
| 16 My Profile | `/citizen/profile` | Opens with the brass button at the top of every citizen page that has the four tabs. Name, phone, city, emergency contact, language, text size, dark mode, "Delete my history" | 3, 5, 35 |
| 17 Advocate Profile | `/citizen/lawyers/<id>` | Everything public about a lawyer, and directions to the office | 32, 33 |
| 18 Send Request | `/citizen/lawyers/<id>/request` | Purpose, question, articles that fit, and the switch to share the own number | 16 |
| 19 New Case | `/lawyer/cases/new` | A private case, with a voice note and a client of an accepted request if the lawyer wants | 20 to 24 |
| 20 Report Lawyer | `/citizen/lawyers/<id>/report` | Reason and details for the administrators | 19 |
| 21 No requests yet | in 03 | Shown while there is no request | 36 |
| 22 Offline | in 07 | Shown while the phone has no internet, with what works and what does not | 36 |
| 23 Loading | in 09 and 14 | Shown while the lawyers load | 36 |
| 24 Location is off | in 09 and 14 | Shown to a citizen without a city, or when "Near Me" may not read the location | 36 |
| 25 Request Sent | `/citizen/request-sent` | Only after the server saved the request | 36 |

Pages that the design does not have: Settings (`/settings`, behind the three dots or "More settings"), Notices, blocked people, the terms, the privacy policy, the lawyer application and its state, and one page that asks a new citizen for name and city.

## How people move through the app

- **Signing in:** with a phone number and a code, with Google, or with Facebook. The app asks the server which of them are switched on, and says "Not set up yet" for the others. At the moment only Google is. Every new account is a citizen. The cards on Sign Up change nothing about the role, which comes from the server: the Lawyer card leads to the application afterwards, and the Admin card only opens the sign-in. The consent comes before everything that needs an account.
- **A question about rights:** type or speak it, read the articles that fit, listen to the summary, open the exact text. A signed-in citizen finds the question in History later. If nothing fits, the app says so and invents no answer.
- **An emergency:** the red banner or the tab opens the guide. "Open Pre-Filled SMS" writes a message to the saved contact, with a link to the place if the person adds it. The person sends it. A helpline opens the phone app.
- **Finding a lawyer:** search, a category, the filters or "Near Me". Only verified and listed lawyers appear. Without location, a city works too. Ratings come from citizens whose request a lawyer accepted, once each.
- **A request:** the lawyer sees the name, the city, the question and the articles. Each person decides alone whether the other gets the phone number, and nobody gets one before the lawyer accepts. Then the citizen can call, open WhatsApp, or share a PDF through the phone's share sheet.
- **A case:** the lawyer keeps it for themselves, or shares it with the client of the request. The client sees the title, court, dates, stage, visible updates and the voice note, never the fee or the private notes. "Stop sharing" keeps what the client already saw. Stages: Filed 0%, Hearing 20%, Evidence 40%, Arguments 60%, Judgment 80%, Closed 100%.
- **Becoming a lawyer:** the application asks for licence number, bar council, city, main area, education and, if wanted, a photo of the bar card. An administrator approves it, or rejects it with a reason. A rejected applicant can correct it and send it again.
- **Administrators:** decide about applications, answer reports, suspend and reinstate lawyers and citizens, change helplines and record who reviewed an article. Every decision is in the log.
- **Leaving:** signing out removes what the phone kept about the account. "Delete my account" is in Settings.

## Rules for all screens

- Loading, nothing found, no internet and errors have their own state, always with a way on. "Sent" or "Saved" appears only after the server said so.
- Back goes to the page before. A form with entries asks first.
- After signing out, no page of the account can be opened.
- Everything works in English and Urdu (right to left), light and dark, and with large text. Everything that can be tapped is at least 48 dp high.
- There are no push notifications. Notices are a list behind the bell and in Settings, without names or case titles. The app looks for new ones every 30 seconds while it is open.
