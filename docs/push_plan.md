# Push alerts: plan (not built)

Prices and limits were looked up on 28 December 2026 in search results. Check the linked pages before deciding.

## What is wanted

- A lawyer gets an alert on the phone for a new request.
- A citizen gets an alert for an answer.

The server already records both: every such event adds a row to `public.notifications`, and the app shows it under Notices. Only the step "tell the phone while the app is closed" is missing.

## Options

| | A. Firebase Cloud Messaging | B. OneSignal | C. The phone asks every so often |
|---|---|---|---|
| How fast | Usually seconds | Usually seconds | 15 minutes at best, often hours |
| Outside companies | Google | OneSignal and Google | None |
| Newly stored | One device token per phone, in our database | Device token and a user ID, at OneSignal | Nothing new on the server |
| Money | No charge | Free up to 1,000 monthly users, then paid | No charge |
| New packages | `firebase_core`, `firebase_messaging` | `onesignal_flutter` | `workmanager` |
| Phones without Google services | No alert | No alert | Works |

Sources: [Firebase pricing](https://firebase.google.com/pricing), [OneSignal billing FAQ](https://documentation.onesignal.com/docs/en/billing-faq), [Android periodic work](https://developer.android.com/guide/background/persistent/getting-started/define-work), [Supabase pricing](https://supabase.com/pricing).

Option C is not reliable for this. Android delays background work, most for apps that are rarely opened. A background check also has to use the person's sign-in while the app is closed, which risks signing them out.

## Recommendation

**A, Firebase Cloud Messaging**, used only to deliver alerts. Sign-in and data stay in Supabase. The old design labels mention Firebase, but the approved stack is Supabase, so this needs your yes.

How it would work:

1. After sign-in the app asks for the notification permission (it already does for hearing reminders) and saves the phone's token in a new table, `device_tokens`. A person can read and write only their own rows.
2. A database webhook on `notifications` calls a Supabase Edge Function. The function reads the recipient's tokens and sends the message through Firebase. The free Supabase plan includes 500,000 function calls a month.
3. Signing out deletes the token, so the next person on the phone gets nothing meant for the last one.
4. The message names nobody: "You have a new request" or "A lawyer answered your request". The lock screen shows it.

A free Supabase project is paused after a week without use. While it is paused, nothing is sent.

## What you would have to set up

1. A Firebase project (free Spark plan, no card).
2. In it, an Android app with the package name of HaqSathi. Download `google-services.json` into `android/app/`. Do not commit it to the public repository.
3. A service account key from Firebase. Save it as a secret of the Edge Function in Supabase. Never put it in the app or the repository.
4. Permission to deploy the function and the migration to the dev project.
5. A decision on the privacy text: it should say that Google delivers the alerts. That changes the consent text, so everyone would be asked to accept it again.

## What I would build and test

- The migration for `device_tokens`, with tests and an undo script.
- The Edge Function, tested with a fake sender.
- The app: save and delete the token, ask for permission, open the right page from an alert.
- On two real phones: closed app, restart, sign-out, second person, no internet.
