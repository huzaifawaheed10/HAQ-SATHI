# Letting Google's reviewers sign in

Reviewers need sign-in details that work at any time and from any country, with no code by SMS or second step ([Play Console help](https://support.google.com/googleplay/android-developer/answer/15748846)). The app has only Google sign-in.

## Suggested: two Google accounts made only for review

1. Make two new Google accounts that are used for nothing else, one for a citizen and one for a lawyer. No 2-Step Verification, a long password of their own, and no recovery contact that belongs to someone else.
2. In the production project, sign each in once, accept the privacy text, and fill it with made-up data. Approve the lawyer one with a made-up licence. Leave neither as admin.
3. Enter them in Play Console under App content, App access, with the steps in English.

This is the safest way: the app gets no second way to sign in, and the accounts hold nothing real. Delete them or change their passwords when a review is over.

**The risk:** Google may ask a new account for extra verification when the sign-in comes from an unfamiliar place, and the review then fails.

**If that happens:** add a sign-in by email and password for review accounts only. It needs a new screen, the email provider switched on in the production project and public sign-up refused for it. It is more code and one more thing to protect, so not as the first choice.

## What to write for the reviewer

> HaqSathi gives general legal information and connects citizens with lawyers. Ask Rights and the Emergency Guide need no account. To see the signed-in screens, tap "Sign in or create account", then "Already registered? Sign in", then "Continue with Google", and use one of the accounts above. The first is a citizen, the second a lawyer.

## The made-up lawyer

It appears in the real directory. Keep its "Available" switch off except during a review.
