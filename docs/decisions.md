# Product decisions

The project owner decided all of these on 24 December 2026. The four larger ones come first, with the options as they were on the table: "Today" in them is the state before the decision. The other answers are in the lists after them, the newest at the end.

| # | Decision | Answer |
|---|---|---|
| 1 | Voice notes on a case | Left out of this version |
| 2 | Withdrawing a shared case | The client keeps what was shared. Built together with sharing |
| 3 | "Most searched articles" for the administrator | Openings of an article are counted, without a person or a question |
| 4 | Lifting a suspension | A list of suspended lawyers with "Reinstate" |

## 1. Voice notes

**The question:** can a lawyer add a recording to a case, and can the client hear it?

**Today:** the PRD lists it as optional (FR-20). New Case and Cases show "Voice note" with "Not connected yet". The server has no place for files, and the consent text says nothing about recordings.

| Option | Good | Bad |
|---|---|---|
| **A. Leave it out** | No cost, no new risk | The design shows it, so the lines have to go |
| **B. Keep it on the lawyer's phone only** | Private, no server cost | Lost with the phone. The client cannot hear it. Needs a new package and the microphone permission |
| **C. Upload it and share it with the client** | What the design shows | Voices are very personal. Needs file storage with its own access rules, rules for deleting, a new consent text, a new package, the microphone permission, and possibly a paid plan |

**Recommendation: A.** A lawyer who does not want to type can already use the microphone on the phone's keyboard in the update field. That gives a text, which is easier to search, translate and delete. Remove the two "Voice note" lines, and look at C again after the first release.

**Decision (24 December 2026): A.** Voice notes are left out, and both "Voice note" lines are gone.

## 2. Withdrawing a shared case

**The question:** when a lawyer stops sharing a case, what can the client still see?

**Today:** the app cannot share a case yet. New Case says "Not connected yet" next to "Notify client". The server can share a case and can stop sharing it (`withdraw_case_sharing`), and its rule is approved: the client keeps what was already shared, and sees nothing new. The warning text is approved too:

> Stop sharing this case? The client will keep the history and updates already shared and may have saved or copied them. No future case changes or updates will be shared.

| Option | Good | Bad |
|---|---|---|
| **A. Client keeps what was shared** (the approved rule) | Honest: the client may have copied it anyway. The client keeps their own record. The server already works this way | A case shared by mistake stays visible |
| **B. Client loses everything at once** | Limits the harm of a mistake | The client loses information about their own case. Needs a new database rule and a new consent text, because today's text promises A |
| **C. As A, but with a short time to undo** | Helps with a mistake | More to build and to explain |

**Recommendation: A, built together with sharing.** The button "Stop sharing" with the approved warning must be there on the first day that sharing works. To make mistakes rare, ask once more before sharing, and show the client's name and what they will see.

**Decision (24 December 2026): A.** Built together with sharing. A case can only be shared while it is being created, because the server offers no other way.

## 3. "Most searched articles"

**The question:** how can the administrator see which rights people ask about, without watching people?

**Today:** Ask Rights works on the phone only. No question leaves the phone, and none is saved. The card on Admin Overview says "Not connected yet". The PRD asks for counts only here (FR-37). It also wants each question saved in the citizen's own History (FR-10), which is not built.

| Option | Good | Bad |
|---|---|---|
| **A. Leave it out** | Nothing is collected | The administrator does not learn which articles matter |
| **B. Count each opened article** | Only "Article 10, today, +1" is sent. No question, no name | Does not count people without internet. Needs one small table, one function and a daily limit, so that nobody can inflate it |
| **C. Save the questions and count from them** | Gives the citizen the History of FR-10 at the same time | Questions about an arrest or violence at home would be stored with an account. Needs clear consent and rules for deleting |
| **D. Use an analytics service** | Quick | Data about people in trouble goes to another company. Against the project's rules |

**Recommendation: B.** Show an article only once it has at least five openings in the period, so that a number never points to one person. Say it in the privacy policy in one sentence: "We count how often an article is opened, without your name or your question." If questions are saved for History later, keep this count separate from them.

**Decision (24 December 2026): B.** The sentence is on Profile & Settings. Three details that the building brought up:

- The daily limit is for each article, not for each person: at most 200 openings a day are counted. A limit for each person would need a list of who opened what, and that must never exist.
- The number of the article is sent in the body of the request and not in its address, because servers keep a log of addresses.
- The card is called "Most opened articles, last 30 days", because openings are counted and not searches.

## 4. Lifting a suspension

**The question:** how does a suspended lawyer come back?

**Today:** an administrator can suspend a lawyer from a report. The app has no way back, and the confirmation says so. The server has the function (`admin_reinstate_lawyer`). It asks for a reason, asks whether to list the lawyer again, and writes both the action and the reason to the activity log. The function works only for a signed-in administrator, so it cannot simply be run in the database editor.

| Option | Good | Bad |
|---|---|---|
| **A. Change the database by hand** | Nothing to build | Two tables have to change together, a mistake is easy, and nothing appears in the activity log |
| **B. A "Suspended" list with "Reinstate"** | Uses functions that exist. The reason is recorded. No new SQL | One new screen, with English and Urdu texts |
| **C. As B, but a second administrator has to agree** | Protects against one person's mistake or favour | Needs new SQL and at least two administrators |

**Recommendation: B.** Put the list next to the licence applications. Each entry shows the name, the licence number and the reason for the suspension. "Reinstate" asks for a reason and has the switch "Show in Find a lawyer again", off at first. The confirmation says that cancelled requests do not come back. A lawyer who has not accepted the current consent text can be reinstated, but not listed. Move to C when there is more than one administrator.

**Decision (24 December 2026): B.** The list is on the licence review screen. It has not been tried with a real suspension.

## Other answers of 24 December 2026

**Requests and phone numbers**

| Question | Answer |
|---|---|
| Are both numbers hidden when the last case of a request is closed? | Yes |
| How does an accepted request without a case end? | Either person can end it with "End request". That also ends phone sharing |
| Does a shared number get a call button? | Yes. It only opens the phone app |
| What happens to shared numbers when a lawyer is suspended? | Sharing is switched off for good. Lifting the suspension does not switch it on again |

**Privacy**

| Question | Answer |
|---|---|
| Are screenshots of private screens blocked? | No. The recent-apps view hides them where Android supports it (from Android 13 on) |
| Who can read the lawyer list and the profiles? | Only people who are signed in |
| Are questions saved in History? | No. "Delete question history" and the two admin figures about questions are gone. The database table stays, empty |

**Texts and screens**

| Question | Answer |
|---|---|
| Step 3 on Request Sent | "Share documents directly with your lawyer, outside the app." |
| "Open a request to see the situation…" on Requests | Removed. The card shows everything already |
| The lawyer's name on a request in History | Shown |
| "Family Alert" in the profile, and "Not connected yet" by the location link | Both removed. "Location link not included." stays |
| The checklist on the licence review | Removed. The application does not ask for those details |
| The helplines | "Ministry of Human Rights, free legal advice: 1099" with "Not open at night", and "Police emergency: 15", without the not-verified note. Sources: [README.md](../README.md#sources) |
| "Location is off" on Find a lawyer | Removed. Without a saved city there is a small "Choose your city" field |
| Cities | A list in both profiles and the filter, stored by the English name, with "Other city" for typing |
| The look | White cards, the design's heading font and boxed fields on every screen |
| The phone's button bar in dark mode | Dark |

**Cases and earnings**

| Question | Answer |
|---|---|
| Hearing reminders | Yes, with `flutter_local_notifications`. The permission is asked for with the first reminder, exact alarms are not, and a notification never shows a client's name or a case title |
| The two charts on Earnings | Built: money by month, and cases by type |
| "This month" counts an unpaid or free case in the month it was added | Yes, that is right |

**Repository**

| Question | Answer |
|---|---|
| Is the local folder `sql/` ignored by Git? | Yes |

## Answers of 25 December 2026

| Question | Answer |
|---|---|
| Can a citizen report the same lawyer again? | Yes, once the administrator has closed the first report |
| Where does a lawyer see declined and cancelled requests? | In the third list on Requests, called "Closed" |
| Are the notices that the server writes shown in the app? | Yes, in a simple list |
| The old "City location preview" in the filter | Removed |
| The unused question history files | Deleted, with their test and texts |
| Does "Choose your city" save the city in the profile? | Yes, and it says so |
| The design's line "Reminder: Hearing in 2 hours" | Built, for hearings in the next 24 hours |
| May the test lawyer be suspended, to try "Reinstate" for real? | Yes, once, on the dev project, and reinstated right away |

## Answers of 28 December 2026

| Question | Answer |
|---|---|
| Admin Content: build it, or review outside the app? (FR-39) | Review outside the app, and ship only reviewed articles |
| Are "nearby", "top lawyers" and "available now" still wanted? (FR-30, FR-31) | No. The citizen's city already comes first, only available lawyers are listed, and there are no ratings |
| Should "Explain simply" be built? (FR-11, optional) | No |

**Job 10: sign-up and the three sides**

| Question | Answer |
|---|---|
| Do Ask Rights and the Emergency Guide need an account? | No |
| What does sending a request need? | A name. The lawyer sees the name and city with the request |
| How many open requests can a citizen have with one lawyer? | One. A request that has no answer yet can be cancelled |
| What happens to an applicant's own requests when the application is approved? | They end, unless there is a case |
| A Facebook button in the first version? | No |


**Job 9: getting ready for Google Play**

| Question | Answer |
|---|---|
| Should the privacy text change? | Yes. Write the next version as a draft in English and Urdu: a lawyer sees your name and city with a request, Google delivers the alerts, and what deleting an account removes and keeps. No "nearby discovery". The current text stays in use until a lawyer has approved the new one |
| Phone alerts? | With Firebase, after the phone checks. Not built yet |
| Who reviews the legal texts? | A lawyer, still to be found |
| Can people delete their account? | Yes. A citizen's profile, numbers, requests, notices and consent records go. A lawyer's public profile, licence details, private cases, notes and fees go; clients keep what was shared with them. Reports and admin actions stay 2 years without the name; for a suspended lawyer also the licence number and reason. The last admin cannot delete |
| App ID and name? | `com.huzaifawaheed.haqsathi`, HaqSathi |
| The security SQL? | Not applied yet. Its tests run again in the private repository on top of the newest migration |
| "About you" while no name is saved, and the rule for "Available" (job 10 choices)? | Both stay |

## Job 11 answers (28 December 2026)

| Question | Decision |
|---|---|
| Temporary files | Delete the session's folder on C: after checking that nothing is the only copy. Keep the emulator on D: until the phone checks are done. |
| Account deletion SQL | Apply it to the dev project. |
| Web address | https://huzaifawaheed10.github.io. The owner makes the repository. Publish nothing yet. |
| Developer name | HaqSathi. The email stays a placeholder until the owner sends it. |
| Google's reviewers | The owner makes two Google accounts when the project for real users exists. |
| Age | An account is for people aged 18 or older. Anyone may read Ask Rights and the Emergency Guide. |
| Terms, reporting, blocking | All three are built. |
| Limit of 3 waiting requests | Removed from the security SQL. |
| Old records | A daily task erases what is older than 2 years. |

## Job 12 answers (28 December 2026)

| Question | Decision |
|---|---|
| Can a suspended citizen delete the account and start again clean? | No. When a suspended citizen's account is deleted, a fingerprint of the Google sign-in stays for 2 years. It is made from the id that Google gives the person, not from the email, with a secret key that exists only in the database, never in this repository |
| And somebody who had been blocked? | The same fingerprint is kept, and the blocks are put back |
| Is the new sign-up refused? | No. The new account starts as suspended with the old reason, so that the person can read why and an administrator can reinstate it |
| What if this step fails? | It must never stop anyone else from signing up. The database tests cover a missing table, a broken function and a locked table |
| How long is the fingerprint kept? | 2 years. A daily task erases it. The privacy policy says all of this |
| What does the other person learn when an account is suspended or deleted? | One notice, and a sentence on the request and the case: not available, never that it was a suspension or why. Accepted requests and shared cases stay, so that a wrong suspension can be undone |
| Temporary test folders | Delete only the `flutter_tools.*` folders in %TEMP%, and only while no build or test is running |
| Paper 4 for the lawyer | Make it again with the new Urdu texts. It has not been sent |
| "This cannot be sent or shared between you and this person." | Keep it |

The key is in every full copy of the database. Keep such copies private: with the key, somebody who already knows a Google id could find out whether that person is in the list.

## Job 13: the design decides (28 December 2026)

The app is only a semester project now, so nothing goes to Google Play, and all work for a release and for a lawyer's review stops. [The design file](../design/haqsathi_design_reference_final.html) is the goal: 25 screens with the same parts, order and buttons. Where an older decision above leaves out something that the design shows, the design wins. These answers replace the older ones:

| Older decision | Now |
|---|---|
| No voice notes (decision 1) | A lawyer records up to one minute for the client of a case. Only the lawyer and the client can hear it |
| Openings of an article are counted (decision 3) | The articles that a question matched are counted, together with the questions. The card is called "Most searched articles (counts only)". An article still shows from five on. The counter of openings is deleted |
| Questions are not saved in History | They are, for signed-in citizens. "Delete my history" deletes them. The two numbers for the administrator are back, without names or words |
| No review checklist | It is back. The application asks for the city, the main practice area and the education, and a photo of the bar card can be added |
| "Location is off" removed, no "nearby", "top lawyers" or "available now", and no ratings | All built. The location is read only after a tap, stays on the phone and is never saved |
| A phone number can be shared only after the lawyer accepted | The citizen can also choose it while sending, with a switch that is off at first. The number is shared from the moment the lawyer accepts, never before |
| "Location link not included." | The family SMS has a link to the place, if the person adds it |
| "Open a request to see the situation…" removed | It is back |
| The third list on Requests is called "Closed" | It is called "Declined", as in the design. Cancelled requests are in it too, marked as cancelled |
| Content is reviewed outside the app | The Content tab changes the helplines, and records who reviewed an article and when |

What stays as it was:

- No phone code and no Facebook button.
- No "Explain simply", so the offline screen does not name AI.
- "Reviewed" and "Verified" are shown only where that is true. A review counts only for the text that was reviewed: if the text changes, it is a draft again.

How some things work:

| Question | Answer |
|---|---|
| Who can rate a lawyer? | A citizen whose request the lawyer accepted, once, from 1 to 5 stars. The rating goes when either account is deleted. The lawyer sees the average, not who rated |
| What is "Cases handled"? | The number of cases that the lawyer keeps in HaqSathi |
| When is a lawyer flagged in red? | When three or more people reported the lawyer. Dismissed reports do not count |
| Where is a lawyer without an office pin? | In the centre of the city, for the distance |
| What if GPS finds nothing, for example in a building? | "Near Me" and the message to the family then use the place that the phone knows from its network, which can be some hundred metres off. The office pin of a lawyer uses GPS alone when it is on |
| Where are voice notes and photos of bar cards? | In two private buckets of the file storage. A bar card is seen by the lawyer and the administrators. The server does not delete an account that still has files. It says so, and the app deletes the files then |
| What is not in the design but works | It stays, in a menu or in Settings: notices, blocking, reporting a citizen, ending a request, stopping to share a case, the terms, the note that this is not a government app, and deleting the account |

Where a screen still differs from the design, and why:

| Screen | Difference |
|---|---|
| All | No drawn phone frame and no clock. Buttons, chips and switches have 48 dp to tap, so rows of them are a little higher. Small text is about one dp larger, and gold letters are darker, so that they can be read. The icons are the ones that come with Flutter. A long page scrolls |
| 01 | Only "Continue with Google", so no fields for a name, a phone number and a code. The first two lines under "Why HaqSathi" open Ask Rights and the Emergency Guide, because both work without an account. The terms and the privacy policy are links |
| 02 | "Articles of the Constitution and short summaries" in place of "Verified Constitution summaries", because no lawyer has reviewed them. The full privacy text opens from a link. Ask Rights, the Emergency Guide, signing out and deleting the account are behind the three dots |
| 05 | Behind the three dots: every payment with "Mark Paid", the average fee and the cases by court. A month alone has no "Money by month", because there is nothing to compare it with. The practice area is the type of the case |
| 06 | The button says "Edit Profile" until the fields are open, then "Save Profile Changes". "Cases" counts the cases that the lawyer keeps in HaqSathi. The card "Office hours" needs lines such as "Sunday: Closed", because the hours are free text |
| 07 | "Speak" uses the phone's own speech recognition. On a phone without one it says so |
| 08 | The number of the police is called "Police emergency", because the design's name says more than the source does. "Your rights" and "What to avoid" are behind the three dots. The line "This guide is a draft" stays until somebody has reviewed it |
| 22 | The field for a question and the list of articles stay, because both work without internet. "Fresh AI explanations" is left out, because the app has none; the list names "Updates on your case" instead |
| 09 | While a filter is on, it is shown as a third chip that opens the filters. A lawyer without an office pin counts from the centre of the city and is shown as "about 3 km". Without "Near Me" the lawyers of the city come first, then the others. A lawyer who takes no requests has no fee on the card, but says so |
| 14 | The title "Nearby lawyers" opens the whole list. The bell for notices moved to Settings |
| 15 | "20 years or more" is added, because such lawyers would be in no group. The fee goes up to Rs. 5,000 and then to "Any fee". A saved filter is one of the last three that were applied; they are only on the phone and go at sign-out |
| 24 | For a citizen without a city this is the first page. The city that they choose is saved in their profile |
| 17 | Blocking is behind the three dots. "The phone number appears after the lawyer accepts your request and shares it", because a lawyer decides that alone. Without a shared office pin there is no "Get Directions" |
| 18, 25 | The note also says that the lawyer sees the name and the city. If the number should be shared and none is saved, the form asks for it and saves it in My Profile. For "Emergency" the form still names 15 and the Emergency Guide. The steps say "If they accept and share their number", because the lawyer decides that alone |
| 10 | Requests without an answer and declined ones are listed too, under the accepted ones. Behind the three dots of a card: all updates, my request, rating the lawyer (once), sharing or stopping to share the own number, ending or cancelling a request, blocking. "Call Lawyer" and "WhatsApp" come when the lawyer has shared a number. The file goes straight to the app that the person chooses; HaqSathi does not read or keep it |
| 16 | A pencil beside the name opens a field for it, because a lawyer sees the name. The emergency contact is only a number, without "(Brother)". "More settings" in the card leads to the page with everything that the design does not show; the number of new notices stands there and on the name on History. "Delete my history" deletes the saved questions, from the account and the phone. Requests and cases stay, and the question before it says so |
| 03, 21 | Behind the three dots of a request: report this person, block, end the request. A request that its citizen cancelled is listed under "Declined". An emergency is shown as a red chip, and the purpose of a request without articles as a chip. The page without requests has the same switches as the full one |
| 04 | Behind the three dots of a case: view updates, the reminder on this phone, stop sharing, report, block. With more than one open case, "Quick Case Update" asks which one. "Notify client automatically" is ticked at first for a shared case, as in the design, and a line under it says that the update cannot be taken back. A finished case has no buttons |
| 19 | "Notify client" lists the accepted requests and "Nobody", which is chosen at first. A client can only be chosen when the case is made. A voice note needs a client, because nobody else would hear it |
| 11 | "Requests by status" has a fourth line, "Cancelled", because the numbers must add up. The number under "Pending review" is the length of the list under "Lawyers". An article is listed once five questions led to it in the last 30 days, so that nobody can be recognised by a rare question. "Super Admin" is the only kind of administrator |
| 12 | A photo in place of the PDF, because the phone takes one. The first and the last line of the checklist are filled in from the application. The two in the middle are ticked by the administrator, and nothing can be approved before that, because the app cannot look at the list of the bar council. The tab "Lawyers" shows who waits, and the verified and suspended lawyers |
| 13 | The tabs stay, so that the page can be left. "3 of 25 reviewed" in place of "Verified", because the app only knows whose review was recorded and when. A review counts only for the text that was reviewed. The log names no lawyers, because its rows hold none. "Suspend Lawyer" and "Dismiss" ask for a reason first. A closed report opens with its reason. Reports about citizens stay at the end of the page |
| Content | The design has the tab but no page for it. The administrator adds, changes and removes helplines, and records who reviewed an article and when |
| 20 | "Repeated reports about a lawyer are flagged." The design says "Serious or repeated", but nothing in the app knows which report is serious |

## Job 14: the 3D design (30 December 2026)

[The 3D design](../design/haqsathi-3d-design.html) decides the look of the whole app. It is built on the branch `feature/3d-design`; `feature/authentication` stays as it was for the teacher. Every page is a sheet of paper on a lawyer's desk, with one object on its edge. What can be pressed is thick, what is only read is flat. The objects are pictures, not a 3D engine.

Three things are new. Everything else kept its texts, buttons, menus and rules:

| New | Decision |
|---|---|
| Sign up | With a name, a phone number and a code from an SMS, or with Google or Facebook. This replaces "No phone code and no Facebook button" of job 13. Both are not switched on in Supabase yet, so the page says "Not set up yet. Use Google." |
| The profile button | A brass button at the top of every citizen page with the four tabs opens My Profile. My Profile belongs to no tab |
| The book | On Ask Rights the articles that fit are an open book, English on the left page and Urdu on the right. The articles stand on a shelf above it. A tap on one takes it out |

How they work, where the design leaves it open:

- "Why HaqSathi" is gone from Sign Up, as in the design. The headline opens Ask Rights now, which needs no account.
- "Sign in" opens Google at once, as long as Google is the only way that is switched on.
- The app never says whether a phone number has an account.
- The name that was typed goes into the profile after the consent. The number does not: My Profile asks for one that a lawyer may get.
- After a suspended or blocked account was deleted, a person is recognised by Google, by Facebook or by a confirmed phone number. A number counts only after its code was typed, because anybody can ask for a code for any number. The times and the rest are as decided in job 12.
- The privacy policy speaks of all three ways. The consent text did not change.

Where the phone is smaller or the letters are larger than in the design, which is drawn for 390 dp:

- A title gets smaller, and a label comes closer to the edges of its button, before it breaks into a second line.
- In Urdu, buttons and labels are a little higher than in the design, because Urdu letters are drawn further up and down than their lines reach.
- An amount such as "Rs. 45,000" and the example of a phone number never break. A large amount gets smaller first.
- The object gets smaller and leaves the text at least 55 % of the width. From text size 1.6 on it is not shown.
- One page fills the whole book with large letters or on a phone narrower than 340 dp.
- On a phone narrower than 360 dp, the time of a hearing is chosen on the clock alone, without a field to type it.
- With "Remove animations" switched on, nothing moves.
- While somebody types on Ask Rights, the shelf moves to the book that fits, because a phone shows only seven of the 25 books.
- The keyboard goes away when a book, a menu, a window or a sheet opens, and does not come back by itself.

Rows that can be tapped are 48 dp high, also where the design draws them lower. The frames of the book and of the plates are drawn in one piece, because light lines showed between nine pieces on a real phone, and only there. The icons are a font of our own, drawn by [a small tool](../design/icons/make_haq_icons.py) from the lines in the design.

## One app and one database (2 January 2027)

`main` and `feature/3d-design` were two versions of the same app. The 3D app is the base now, with these parts of the other one:

| Part | Decision |
|---|---|
| The look | Peshawar: Islamia College on Sign Up and behind the pages of citizens, Bab-e-Khyber behind those of lawyers and administrators, and a border of Swati embroidery on the sheet of a green page. The main button is brass. This replaces the scales on Sign Up and the green main button of the 3D design |
| Urdu | Noto Sans Arabic in place of Noto Nastaliq Urdu, with lines of 1.65 |
| Sign up | Also with an email address and a password, at once and without a confirmation by email. It is shown first where it is switched on. The ways that are switched off are not shown then |
| The database | Everybody uses the Supabase project `haqsathi`. It has the migrations of this app since 2 January 2027; the databases from before are not used any more. See [the database](SUPABASE.md) |
| Google Play | The app is meant for Google Play again. This replaces the first sentence of job 13. What a release needs is still open: a lawyer's review of the articles, a support address and a service that sends emails |

## The bell and a forgotten password (2 January 2027)

| Part | Decision |
|---|---|
| The bell | A brass button beside the profile button, and at the top of the four tabs of lawyers and administrators. It alone shows the number of new notices, in red. For an administrator it counts waiting applications and open reports |
| Forgotten password | Email, code, new password, on one page. The app never says whether an address has an account |
| Test release | `--dart-define=SHOW_DRAFTS=true` shows the unreviewed articles, marked as drafts. Only a build with `haqsathi.notForUpload=true` accepts it |
