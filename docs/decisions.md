# Open product decisions

Four features wait for the project owner. Each one has what exists today, the options, and a recommendation. None of them is built. When one is decided, write the answer and the date under it.

| # | Decision | Recommendation |
|---|---|---|
| 1 | Voice notes on a case | Leave them out of this version |
| 2 | Withdrawing a shared case | Build it together with sharing, never sharing alone |
| 3 | "Most searched articles" for the administrator | Count openings of an article, without a person or a question |
| 4 | Lifting a suspension | Build a list of suspended lawyers with a "Reinstate" button |

## 1. Voice notes

**The question:** can a lawyer add a recording to a case, and can the client hear it?

**Today:** the PRD lists it as optional (FR-20). New Case and Cases show "Voice note" with "Not connected yet". The server has no place for files, and the consent text says nothing about recordings.

| Option | Good | Bad |
|---|---|---|
| **A. Leave it out** | No cost, no new risk | The design shows it, so the lines have to go |
| **B. Keep it on the lawyer's phone only** | Private, no server cost | Lost with the phone. The client cannot hear it. Needs a new package and the microphone permission |
| **C. Upload it and share it with the client** | What the design shows | Voices are very personal. Needs file storage with its own access rules, rules for deleting, a new consent text, a new package, the microphone permission, and possibly a paid plan |

**Recommendation: A.** A lawyer who does not want to type can already use the microphone on the phone's keyboard in the update field. That gives a text, which is easier to search, translate and delete. Remove the two "Voice note" lines, and look at C again after the first release.

**Decision:** open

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

**Decision:** open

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

**Decision:** open

## 4. Lifting a suspension

**The question:** how does a suspended lawyer come back?

**Today:** an administrator can suspend a lawyer from a report. The app has no way back, and the confirmation says so. The server has the function (`admin_reinstate_lawyer`). It asks for a reason, asks whether to list the lawyer again, and writes both the action and the reason to the activity log. The function works only for a signed-in administrator, so it cannot simply be run in the database editor.

| Option | Good | Bad |
|---|---|---|
| **A. Change the database by hand** | Nothing to build | Two tables have to change together, a mistake is easy, and nothing appears in the activity log |
| **B. A "Suspended" list with "Reinstate"** | Uses functions that exist. The reason is recorded. No new SQL | One new screen, with English and Urdu texts |
| **C. As B, but a second administrator has to agree** | Protects against one person's mistake or favour | Needs new SQL and at least two administrators |

**Recommendation: B.** Put the list next to the licence applications. Each entry shows the name, the licence number and the reason for the suspension. "Reinstate" asks for a reason and has the switch "Show in Find a lawyer again", off at first. The confirmation says that cancelled requests do not come back. A lawyer who has not accepted the current consent text can be reinstated, but not listed. Move to C when there is more than one administrator.

**Decision:** open
