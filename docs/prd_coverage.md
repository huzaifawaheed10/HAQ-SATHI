# PRD coverage

What the code does for each requirement of [PRD.md](PRD.md), section 6. Checked in the source code on 27 December 2026, starting at commit `33adc19`, and updated on 28 December 2026 after jobs 10, 9, 11 and 12. The phone and the live server were not used for this check.

- **Done:** built as the requirement says.
- **Changed by the owner:** built as a later decision of the owner says. See [decisions.md](decisions.md) or PRD section 12.
- **Partly:** some of it is missing. The row says what.
- **Missing:** nothing of it is built.

Paths are under `lib/` unless they start with another folder.

## Accounts and profiles

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 1 | Changed by the owner | Google sign-in; no Facebook button in the first version (owner). The one-time code by phone is deferred. The role comes from the server, never from a card. Ask Rights and the Emergency Guide need no account | `features/auth/data/supabase_authentication_repository.dart`, `features/auth/presentation/authentication_screen.dart` |
| 2 | Done | Consent with a version; a new version must be accepted again | `features/account/presentation/consent_screen.dart`, `features/account/data/supabase_consent_repository.dart` |
| 3 | Done | Name, phone, city, emergency contact, sign-in method, and the counts of requests and shared cases | `features/profile/presentation/citizen_profile_screen.dart` |
| 4 | Done | All the listed details; the licence number cannot be changed by the lawyer | `features/lawyer_profile/presentation/lawyer_profile_screen.dart`, `features/lawyer_profile/domain/lawyer_profile.dart` |
| 5 | Changed by the owner | Language, light or dark, text size, privacy note, log out. "Delete my history" is gone, because no questions are saved. One Settings card for citizens, lawyers and the admin (job 10). Delete my account, on every profile; migration `20261229090000` is on the development project (job 11) | `features/profile/presentation/citizen_profile_screen.dart` |

## Rights explainer

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 6 | Done | A typed or spoken sentence in English, Urdu or Roman Urdu is matched by the search words of all 25 articles, the most matches first. Speaking uses the microphone of the keyboard (owner decision, 2026-12-27). The words are unreviewed | `lib/features/rights/domain/rights_search.dart`, `test/features/rights/rights_search_test.dart` |
| 7 | Done | Cards with "Based on Article X", a simple summary marked as an unreviewed draft, "Stored summary" as its label, and the exact text with source and PDF page. "Explain simply" (FR-11) does not exist, so there is no AI label | `features/rights/presentation/ask_rights_screen.dart`, `features/rights/presentation/exact_text.dart` |
| 8 | Done | Listen in the article sheet reads the summary in the app's language and says when the phone has no voice for it. Not yet heard on a phone | `lib/features/rights/presentation/listen_button.dart`, `lib/features/rights/data/phone_read_aloud.dart` |
| 9 | Done | All 25 articles from 8 to 28, with 9A, 10A, 19A and 25A, browsed by number. 13 summaries are new drafts | `assets/content/articles_draft_UNREVIEWED.json`, `test/features/rights/rights_content_test.dart` |
| 10 | Changed by the owner | Questions are not saved | [decisions.md](decisions.md) |
| 11 | Changed by the owner | Optional. The owner decided on 28 December 2026 not to build "Explain simply" | |

## Emergency help

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 12 | Done | The guide has the steps in English and in Urdu, "What to avoid", and Articles 9, 10, 13 and 14, each opening. All of it is an unreviewed draft | `lib/features/emergency/presentation/emergency_guide_screen.dart`, `lib/features/rights/presentation/article_sheet.dart` |
| 13 | Changed by the owner | The SMS to the saved contact opens filled in, without a location link | `features/emergency/presentation/emergency_guide_screen.dart` |
| 14 | Done | Two helplines with tap to call; sources in [review/helplines.md](review/helplines.md) | `features/emergency/presentation/emergency_guide_screen.dart` |

## Lawyers and requests

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 15 | Changed by the owner | Verified, available lawyers with the listed details. Lawyers of the citizen's city come first instead of distances | `features/discovery/data/supabase_lawyer_directory_repository.dart` |
| 16 | Done | Purpose, description and, if the person chooses, the articles that match the description. An article read just before is chosen already. Sending needs a name, which the lawyer sees with the city. One open request per lawyer. An emergency purpose warns that the answer can take hours and offers 15 and the guide | `features/discovery/presentation/consultation_request_screen.dart`, `features/rights/presentation/article_sheet.dart` |
| 17 | Done | Accept or decline, status in History. Decline asks first. A citizen can cancel a request without an answer, and after 3 days is offered another lawyer. Both sides see the next step after acceptance. When one of the two is suspended or deletes the account, the other gets a notice, and the cards say that this person is not available, without a reason; the accepted request stays and can be ended, but a citizen's requests are erased with the account (job 12) | `features/lawyer_profile/presentation/lawyer_work_screen.dart`, `features/notices/presentation/notices_screen.dart`, `features/contacts/` |
| 18 | Done | Each side shares its number by choice and can switch it off | `features/phone_sharing/presentation/phone_sharing_section.dart` |
| 19 | Done | Report with a reason and optional details. Since job 11 a lawyer can also report a citizen, and both sides can block | `features/discovery/presentation/report_lawyer_screen.dart` |

## Lawyer case management

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 20 | Changed by the owner | All the fields, without the voice note | `features/cases/presentation/new_case_screen.dart` |
| 21 | Done | Sharing with one accepted client, chosen when the case is made; it can be stopped | `features/cases/presentation/case_actions.dart`, `features/cases/data/case_progress_repository.dart` |
| 22 | Done | A reminder on the phone and a line on Requests for hearings in the next 24 hours; "Upcoming hearings" on Cases | `features/cases/data/phone_hearing_reminders.dart`, `features/lawyer_profile/presentation/next_hearings.dart` |
| 23 | Done | Six stages with a percentage, dated updates, a switch for the client | `features/cases/domain/case_progress.dart`, `features/cases/presentation/case_actions.dart` |
| 24 | Done | Notices in the app, and the shared case in the client's History. No alert while the app is closed; the options are in [push_plan.md](push_plan.md) | `features/notices/`, `features/profile/presentation/citizen_history_screen.dart` |
| 25 | Done | Money received and due, the average fee, counts, a chart by month, cases by type and by court, All time or This month | `lib/features/earnings/presentation/earnings_screen.dart`, `lib/features/earnings/domain/earnings.dart` |
| 26 | Done | Available and free-cases switches, on Requests as in the design and in the profile. A lawyer is told what keeps them hidden. A fee of 0 is confirmed and shown as free consultation | `features/lawyer_profile/presentation/lawyer_work_screen.dart`, `features/lawyer_profile/presentation/lawyer_profile_screen.dart` |

## Admin

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 27 | Done | Waiting lawyers with licence number; approve or reject | `features/admin/presentation/admin_review_screen.dart` |
| 28 | Done | A list of verified lawyers with search and Suspend, a suspended list with Reinstate, and Suspend from a report. The new list is not yet checked on a phone. A suspended lawyer sees the reason. The dialog warns not to name the reporter, and says that accepted requests and shared cases stay and that these people are told (job 12) | `lib/features/admin/presentation/verified_lawyers.dart`, `lib/features/admin/presentation/suspended_lawyers.dart`, `lib/features/admin/presentation/admin_reports_screen.dart` |
| 29 | Done | Reports, dismiss or suspend | `features/admin/presentation/admin_reports_screen.dart` |

## Discovery and consultation

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 30 | Changed by the owner | Search, filter button, categories, the note about no emergency, one list with the citizen's city first. The owner decided on 28 December 2026 that there are no separate "nearby" and "top lawyers" parts | `features/discovery/presentation/lawyer_directory_screen.dart` |
| 31 | Changed by the owner | Experience, fee, category, language, city, free cases only. Only available lawyers are ever listed, so there is no "available now" switch (owner, 28 December 2026). Distance is replaced by the city (owner). Ratings stay hidden (PRD section 12) | `features/discovery/presentation/lawyer_directory_screen.dart` |
| 32 | Changed by the owner | The portfolio without a distance | `features/discovery/presentation/lawyer_portfolio_screen.dart` |
| 33 | Changed by the owner | Address, hours and a pin from the device; no distances are worked out | `features/lawyer_profile/presentation/lawyer_profile_screen.dart` |
| 34 | Changed by the owner | Documents are given to the lawyer outside the app | [decisions.md](decisions.md) |

## Profile, states and admin console

| FR | Status | What is there, and what is not | Proof |
|---|---|---|---|
| 35 | Changed by the owner | As FR-5, on one screen | `features/profile/presentation/citizen_profile_screen.dart` |
| 36 | Done | Empty, offline, loading, choose city (in place of "location off") and request sent | `app/widgets/feedback_states.dart`, `features/discovery/presentation/request_sent_screen.dart` |
| 37 | Done | Waiting, verified and rejected lawyers, open reports, requests by status, lawyers by city, most opened articles (owner) | `features/admin/presentation/admin_overview_screen.dart` |
| 38 | Changed by the owner | Details, a reason for rejecting that the lawyer sees, and resubmit. No checklist | `features/admin/presentation/admin_review_screen.dart`, `features/lawyer_application/presentation/lawyer_application_status_screen.dart` |
| 39 | Changed by the owner | Summaries and helplines are reviewed outside the app and shipped with it (owner, 28 December 2026). The other plan is in `docs/admin_content_plan.md` | `docs/admin_content_plan.md` |
| 40 | Changed by the owner | Approvals, rejections, suspensions and reinstatements. There are no content edits in the app to record (FR-39) | `features/admin/presentation/admin_activity_list.dart` |

## Added for Google Play (job 9, not in the PRD)

Terms of use accepted before use, reports about citizens with suspension and reinstatement, blocking, a suspended or blocked account that is recognised for 2 years when it is deleted and signs up again (job 12, on the server), the age rule, daily erasing of old records and server limits (job 11; `features/safety/`, `features/admin/presentation/citizen_reports_section.dart`). A release build with the final app ID; delete my account; the "not a government app" line with official sources; a draft privacy policy in the app and as web pages; the icon and store page; print-ready review files; unfinished items hidden in release builds.

## Non-functional requirements not met

- **Every screen in English and Urdu:** met for the emergency steps since job 8; their Urdu is unreviewed.
- **Core rights features offline:** they work offline. A release build holds reviewed articles only, and none is reviewed yet, so it says "No reviewed articles yet" (`lib/features/rights/data/bundled_rights_content_repository.dart`).
- **Legal review:** no summary or emergency step is reviewed yet ([review/legal_review.md](review/legal_review.md)). The success measure of section 8 needs that.
- **Usability test with 5 to 8 people:** not done.
