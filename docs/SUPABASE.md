# HaqSathi: the database

Supabase with PostgreSQL 17, on the Free plan. The whole team uses one project, `haqsathi` (`rsfpmwlugsoyxbapcdil`), since 2 January 2027. The two projects from before (`sobgiohswfmnifhkynbu` and `qhcritemlfkjzujqcqij`) are no longer used.

## Migrations

The files in `supabase/migrations/`, oldest first. The shared project was first set up with the app that `main` had until 1 January 2027. [A script](../supabase/bridge/leave_first_main_version.sql) takes it over to these files once; the second job of the [workflow](../.github/workflows/database-tests.yml) rehearses that.

| Migration | What it brings |
|---|---|
| `core_schema_security` | The tables, their rules and row-level security |
| `auth_directory_security` | An account for everyone who signs in, consent, the lawyer list, the application |
| `request_case_workflows` | Requests, phone numbers, cases and sharing them |
| `admin_moderation_audit` | Decisions of the administrators, reports, the activity log |
| `admin_overview_counts` | The numbers on Admin Overview |
| `phone_sharing` | Sharing the own number after a request was accepted |
| `lawyer_application_name` | The full name in the application |
| `end_request_and_counts` | Ending a request, the lawyer list only for people who are signed in |
| `request_gaps` | One open request for each lawyer, cancelling, name and city for the lawyer |
| `account_deletion` | "Delete my account" |
| `terms_reports_blocks` | Terms of use, reporting and suspending a citizen, blocking, a daily clean-up |
| `security_hardening` | Limits and rules that the server keeps itself |
| `account_gone_and_back` | What happens when an account is suspended, deleted or comes back |
| `design_features` | What the design needs: ratings, voice notes, photos of bar cards, saved questions with their numbers, helplines and reviews, red flags, the log summary, sharing the number with the request |
| `phone_facebook_sign_in` | Somebody whose suspended or blocked account was deleted is recognised after coming back by phone or Facebook too, not only by Google |

## Tables

All 36 tables have row-level security. Tables in the schema `app_private` cannot be reached from outside at all; the app reads them only through functions that check who is asking. Money is in paisa, times are `timestamptz`, and the server sets them.

### `public`

| Table | What is in it | Who reads and writes |
|---|---|---|
| `profiles` | Name, city and language of an account | The person. A lawyer gets name and city with a request |
| `consent_acceptances`, `terms_acceptances` | Which version was accepted, and when | The person reads; written only through a function, never changed |
| `lawyer_public_profiles` | Everything public about a lawyer, with the office pin if shared, the rating and the number of cases | Signed-in people, only while the lawyer is verified, listed and active. The lawyer changes the allowed columns; ratings and case numbers come from triggers |
| `lawyer_practice_areas`, `lawyer_languages`, `lawyer_courts` | Lists of a lawyer's profile | As above |
| `practice_areas` | The areas to choose from | Everyone reads |
| `consultation_requests`, `request_articles` | A request, its state, the articles, and who shares a number | The citizen and the lawyer of the request; written through functions |
| `case_shares` | The part of a case that the client may see | The lawyer and the client |
| `case_updates` | Updates, each visible to the client or not | The lawyer; the client reads the visible ones of a shared case |
| `case_voice_notes` | The voice note of a case: its file, 1 to 60 seconds, visible or not | The lawyer writes through functions; the client of a shared case hears it |
| `lawyer_ratings` | 1 to 5 stars, once for each citizen and lawyer | The citizen sees only their own. A rating needs an accepted request |
| `notifications` | What happened, without names or texts | The person it is for |
| `question_history` | Saved questions and the articles that fitted, at most 100 a day | The citizen, who can delete all of them |
| `reports`, `citizen_reports` | Reports with a reason and their result | The person who reported; administrators through functions |
| `blocks` | Who blocked whom | The person who blocked |
| `article_versions` | Room for articles on the server. Not used: the articles come with the app | Published ones only |
| `article_reviews` | Who reviewed an article and when, with the SHA-256 of the text | Everyone reads. A review counts only while the text in the app has the same hash |
| `helplines` | Name, number, source and note in both languages | Everyone reads the active ones; administrators change them |

### `app_private`

| Table | What is in it |
|---|---|
| `account_roles` | Role and state of an account. Everyone starts as a citizen |
| `user_contacts` | The own phone number and the emergency contact. The emergency contact is never given to anybody |
| `lawyer_credentials` | The application: licence number, bar council, state, reasons, the file of the bar card |
| `cases`, `case_private` | A case, and what only its lawyer sees: client name, notes, reminder, fee |
| `audit_events` | The activity log |
| `question_counts`, `article_searches` | One number for each day, and for each article and day. No account, no question |
| `citizen_suspensions` | Suspended citizens |
| `departed_accounts`, `departed_suspensions`, `kept_blocks`, `kept_suspensions`, `fingerprint_key` | What stays for a while after an account was deleted, so that a suspension or a block cannot be escaped that way. Erased every day once it is old enough |

## Who may do what

| Who | May | May not |
|---|---|---|
| Not signed in | Read practice areas, helplines and reviews | See lawyers or anything about a person |
| Citizen with consent | Keep the own profile and contacts, send, cancel and end requests, see shared cases, save and delete questions, rate and report a lawyer, block | See other citizens, private notes or fees; change a role or a state |
| Applicant | Send, correct and send again the application, with a photo of the bar card | Appear in the list before the approval |
| Verified lawyer | Keep the own profile, accept or decline, keep and share the own cases, report a citizen, block | See other lawyers' requests, cases or fees, or a number that was not shared |
| Suspended lawyer | See the own state, stop sharing a case | Appear in the list, get requests, change cases |
| Administrator | Decide about applications and reports, suspend and reinstate, keep helplines and reviews, read the log and the numbers | See contacts, case notes or fees; become one through the app. The role is set in the database by hand |

All our functions with more rights than the caller (`security definer`) have an empty `search_path`, check the caller themselves, and can be called only by signed-in accounts. Nothing that a person writes about themselves at sign-up gives them a right.

## Rules that the server keeps

- **Consent and terms:** without the current consent, nothing that needs an account works. Sending a request, sharing with a client and reporting also need the terms.
- **Applications:** an approval needs the same licence number as the application. Every decision needs an administrator, and a rejection or suspension a reason.
- **Requests:** only to a listed lawyer who is available. One open request for each lawyer. Accepting or declining works once. A request that arrives twice is saved once.
- **Phone numbers:** given out only after the lawyer accepted, and only if the owner of the number chose it. The owner can stop it at any time; what was seen before cannot be taken back.
- **Cases:** a link to a request shares nothing by itself. Sharing is a separate choice when the case is made. "Stop sharing" freezes what the client sees. When the last case of a request is closed, both numbers are hidden.
- **Stages:** Filed 0%, Hearing 20%, Evidence 40%, Arguments 60%, Judgment 80%, Closed 100%. They describe the work, not the chance to win.
- **Fees:** the lawyer enters them. The app takes no payments. Earnings are added up on the lawyer's phone, by calendar months in Pakistan.
- **Suspension:** a suspended lawyer disappears from the list, open requests are cancelled, and shared numbers are switched off. An administrator has to lift it, and what was cancelled stays cancelled. Three or more reports only make a red flag; nobody is suspended automatically.
- **Numbers for administrators:** counts only. An article appears once it was found at least five times in 30 days.
- **Deleting an account:** the only administrator cannot. While the account still has files, the server refuses, the app deletes the files, and asks again. Records of other people keep a random id in place of the deleted person.
- **Location of a citizen:** has no column anywhere.

## Files

Two private buckets. A file is never overwritten, and its owner can always read and delete it.

| Bucket | Content | Who can open it |
|---|---|---|
| `voice-notes` | `audio/mp4`, up to 1 MB, `<lawyer>/<case>/<uuid>.m4a` | The lawyer, and the client of the shared case |
| `bar-cards` | `image/jpeg`, up to 2 MB, `<applicant>/<uuid>.jpg` | The applicant and administrators |

## Ways to sign in

Email with a password is switched on in the shared project, without a confirmation by email. There is no way yet to reset a forgotten password, because that needs a service that sends emails. An address is not confirmed, so it is not used to recognise anybody who comes back after a suspension. Google, phone and Facebook are in the app and work as soon as the owner switches them on in the dashboard of the project, under Authentication, Sign In / Providers. The app asks the server which ways are on, so it needs no change.

- **Phone:** needs a company that sends the SMS, for example Twilio. Each SMS costs money. Before it is switched on, the privacy policy should name the company.
- **Facebook:** needs an app at developers.facebook.com. Its id and its secret go into the dashboard, never into this repository or the app.

A number that somebody typed but never confirmed stays in the list of users, without a right to anything. It is not used to recognise anybody.

## The consent text

**Version:** `privacy-safety-v1`\
**Status:** Approved for development testing only; not approved for production. Urdu localization is pending review.

> **Privacy & Safety — HaqSathi**
>
> HaqSathi provides general legal information, not legal advice. It does not replace advice from a lawyer.
>
> We review the bar and licence credentials submitted by lawyers before displaying “Verified”. This review does not guarantee a lawyer’s advice, conduct, availability or case outcome.
>
> We do not store or upload citizens’ GPS coordinates. If you choose nearby discovery, your device uses your location for that action. No location is sent automatically. A lawyer’s office pin is displayed only if that lawyer separately chooses to share it.
>
> Your phone number is available in HaqSathi only after a consultation is accepted and you separately choose to share it. You may withdraw that permission to block future in-app access. The other person may already have seen or copied your number.
>
> A lawyer may share a case only with its selected client and through a separate choice. The client sees only the shared case details and updates. Private notes, fees, reminders and internal client details remain private. The lawyer may stop future sharing; the client keeps history already shared and may have saved or copied it.
>
> We record the consent version and time. When the required consent changes, you must accept the new version before using features that require consent. You may decline; consent-gated account, request, contact and case-sharing features will be unavailable.

**Buttons:** `Accept and continue` / `Decline`.<br>
**Case withdrawal confirmation:** “Stop sharing this case? The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.”<br>
**Phone withdrawal confirmation:** “This blocks future in-app access to your number. It cannot remove a number the other person already saw or copied.”

## Working on it

- **Every command** needs `--remote=rsfpmwlugsoyxbapcdil`.
- **The app** gets the address and the publishable key from `supabase.local.json`, which Git ignores. It accepts only the development project: the fingerprint of the key is in `lib/core/config/supabase_config.dart`. Both are public client settings; the rules above protect the data. A secret key never belongs into the app or into Git.
- **Tests:** GitHub builds the database from `supabase/migrations/` on a machine of its own, runs every `supabase/tests/*_test.sql`, takes the newest migrations out with `supabase/undo/`, and applies them again ([workflow](../.github/workflows/database-tests.yml)). It uses no secrets and no hosted project.
- **A change:** one new file in `supabase/migrations/`, its tests, and an undo script with the same name in `supabase/undo/`. Apply it only when the tests are green: `db push --dry-run`, then `db push --yes`, with a comparison of the schema before and after.
- **Never** edit a migration that was applied, and never run `migration repair`, a reset or an undo script on the hosted project without the owner. The Free plan has no automatic backups.
- **The first administrator** is set by hand in `app_private.account_roles`.
