# Admin Content (FR-39): plan, not built

FR-39: the admin manages helplines (name and number), edits an article's simple
English or Urdu summary, and records the reviewer's name and date.

## What exists now

- Tables `article_versions` and `helplines` are in the database, with read rules:
  the public reads only published and reviewed articles and verified, active
  helplines. Neither has a function to write to it, and no migration adds rows.
- The app reads neither table. Articles come from the draft file in the app, in
  debug builds only, so **a release build shows no rights at all**.
- The Emergency Guide has its two numbers (15 and 1099) written in the code.

## Option A: build it as written

1. Database: functions for the admin to save a new version of an article, publish
   it with the reviewer's name and date, and add, change or switch off a
   helpline. Each writes to the activity log (FR-40). Private database tests.
2. A migration applied to the dev project, with your approval.
3. Admin screens: the list of 25 articles, an editor with English and Urdu, a
   publish confirmation, and the helpline list. English and Urdu texts, tests,
   layout checks, phone checks.
4. The app downloads published articles and helplines, keeps a copy for use
   offline, and falls back to a reviewed copy inside the app. Without this step
   an edit by the admin changes nothing for citizens.
5. Putting the 25 reviewed articles into the database.

This is the largest piece of work still open. It touches the database, the offline
behaviour and three or four new screens.

## Option B: review outside the app (recommended)

1. The legal reviewer marks up [legal_review.md](review/legal_review.md).
2. The approved text goes into a reviewed content file inside the app, with the
   reviewer's name and date on each article. Release builds show only articles
   that have both.
3. Helplines stay in the code, checked against
   [helplines.md](review/helplines.md).
4. FR-39 is recorded as changed by you. FR-40 then has no content edits to log.

## Why B

- The reviewer is needed in both options; A only adds a screen to type their
  changes into.
- B fixes the larger fault first: a release build with no rights content.
- The Constitution changes rarely, and an app update is enough for that.
- A helpline number that changes needs a new version of the app under B. If that
  matters to you, A for helplines only is a reasonable middle way.
