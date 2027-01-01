# Google Play listing

Check every sentence against the version you upload.

**App name (max 30):** HaqSathi: Know Your Rights

**Short description (max 80):** Know your constitutional rights in English and Urdu. Find a checked lawyer.

**Full description:**

HaqSathi helps people in Pakistan understand their constitutional rights and contact a lawyer.

FOR CITIZENS
• Describe what happened in English or Urdu and see related articles of the Constitution
• Read a simple summary, listen to it, or open the exact official text
• Use the arrest guide and helplines without internet once they are saved on your phone
• Prepare an SMS to your family, with your location only if you choose
• Find lawyers by city, distance, type of case, fee, experience and language
• Send a request. Your phone number stays hidden until you allow it and the lawyer accepts

FOR LAWYERS
• A public profile after your license details are checked
• Accept or decline requests
• Track cases, stages, hearings and reminders
• Record fees. HaqSathi does not handle payments

YOUR PRIVACY
• No ads and no tracking
• A citizen's location is used on the phone and is not sent to us
• Voice recordings and documents are not stored by us
• You can delete your account in the app

IMPORTANT
HaqSathi is not a government app and is not linked to any government body. It gives general legal information, not legal advice. Article text comes from the Constitution of Pakistan published by the National Assembly: https://na.gov.pk. A checked license does not guarantee a lawyer's advice or the result of a case.

**Category:** Books & Reference (or Education)  
**Ads:** No  
**Content rating:** answer that users can contact each other; the app shares user text with a chosen lawyer, not publicly  
**Target age:** 18 and over

## Graphics

- `graphics/icon-512.png`, `graphics/feature-1024x500.png`
- Screenshots: take them from the installed app after reviewed content is published. `flutter test --update-goldens tool/screenshots_test.dart` renders previews with sample data into `build/screenshots/`; do not upload those, because their people, text and figures are invented.

## Data safety answers

Collected data is encrypted in transit, and people can ask for deletion. Nothing is used for ads or analytics, and nothing is sold.

| Play data type | Collected | Optional | Why |
|---|---|---|---|
| Name | Yes | No | Account, app functions |
| Email address | Yes | No | Account |
| User IDs | Yes | No | Account |
| Phone number | Yes | Yes | App functions |
| Address | Yes | Yes | Lawyers' public office address |
| Precise location | Yes | Yes | Only a lawyer who publishes an office location. Citizens' location stays on the phone |
| Other financial info | Yes | Yes | Fees a lawyer records for their own cases |
| Other user-generated content | Yes | Yes | Questions, requests, reports, cases |

- **Shared:** No. A person sends their own request to a lawyer they pick, and Supabase only processes data for the app.
- **Not collected:** voice or sound recordings (the phone's own speech service turns speech into text), files, contacts, SMS content, device identifiers, crash logs.

## Permissions, if Google asks

| Permission | When it is used |
|---|---|
| Location | The person taps "Lawyers near me", adds location to the family SMS, or publishes an office location. Never in the background |
| Microphone | The person taps Speak |
| Notifications, start after reboot | Hearing reminders a lawyer sets |

The app has no SMS permission. It opens the phone's SMS app, and the person presses Send.

## App access for Google's reviewers

Google must be able to sign in. Create one citizen and one approved lawyer test account with email and password, and enter them under App content > App access. Do not give an admin account.
