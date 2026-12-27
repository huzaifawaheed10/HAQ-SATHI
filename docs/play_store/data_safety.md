# Data safety form: draft answers

Draft, 28 December 2026, from what the app stores ([privacy policy](../../assets/content/privacy_policy.json)). Check each answer against Play Console's current wording before sending. Update it when alerts are built (a device token is then collected).

## Overview

| Question | Answer |
|---|---|
| Does the app collect or share user data? | Yes, collects |
| Is all data encrypted in transit? | Yes (https only) |
| Can users ask for their data to be deleted? | Yes: in the app, and by the web page |
| Account creation methods | Google sign-in (OAuth) |
| Account deletion web address | `<web address>/delete-account.html` |

"Sharing" in Google's sense: none. A lawyer seeing a citizen's name, city, description and (by choice) phone number is a transfer the user starts, which Google does not count as sharing. Supabase processes data for the app only.

## Collected data

| Play category | What it is here | Required? | Purpose |
|---|---|---|---|
| Name | Profile name; lawyer's name | Optional for citizens until they send a request | App functionality, account management |
| Email address | From Google sign-in | Required for an account | Account management |
| Phone number | Own number, emergency contact number | Optional | App functionality |
| Address | City; a lawyer's office address | Optional for citizens | App functionality |
| User IDs | Account id | Required for an account | Account management |
| Precise location | A lawyer's office pin, only when the lawyer chooses to share it | Optional | App functionality |
| Photos | The link to the Google account picture, kept by the sign-in service; the app does not show it | With sign-in | Account management |
| Other user-generated content | Request descriptions, reports, case details and notes, lawyer profile texts | Optional | App functionality |
| Other info | Lawyer licence number, bar council, fees, education, experience | Required for lawyers | App functionality, fraud prevention |
| App interactions | Count of article openings, not linked to a person | | Analytics |

Not collected: financial info (fees a lawyer types are case notes, not payments; declare them under "Other user-generated content"), health, messages, contacts list, files, audio, calendar, browsing history, crash logs, advertising ID.

## To check

- `ACCESS_FINE_LOCATION` and `ACCESS_COARSE_LOCATION` are used only for the lawyer's office pin.
- A case can hold sensitive facts. It is private to the lawyer, and the form has no separate legal category.
