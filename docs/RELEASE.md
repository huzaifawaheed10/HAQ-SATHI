# Releasing HaqSathi on Google Play

Run `python tool/release_check.py` at any time to see what is still missing.

## 1. Tools

The project needs Flutter 3.50.4 (Dart 3.14.4). It is installed beside the older global copy at `C:\Users\AnasKhan\flutter-sdks\3.50.4\flutter`. Use its `bin\flutter`.

## 2. Signing key: back it up now

- Key: `C:\Users\AnasKhan\haqsathi-signing\upload-keystore.jks`
- Passwords: `android\key.properties` (ignored by git)

Copy both to a safe place outside this computer. Never commit or send them. Use Play App Signing when asked, so a lost upload key can be replaced by Google.

The application ID `com.haqsathi.app` can never change after the first upload. Change it before then if you want another one. It appears in `android/app/build.gradle.kts`, `AndroidManifest.xml`, the Kotlin folder, `lib/core/config/app_config.dart` and the Supabase redirect URL.

## 3. Supabase settings (dashboard)

1. **Authentication > URL Configuration > Redirect URLs:** add `com.haqsathi.app://login-callback`. Without it, email and social sign-in links do not return to the app.
2. **Authentication > SMTP:** connect an email service. The built-in sender delivers only to your own team, so the public could not reset a forgotten password. Email confirmation is off by owner decision: switch off **Authentication > Sign In / Providers > Email > Confirm email**.
3. **Authentication > Providers:** set up Google and Facebook with your own developer accounts. Their buttons appear in the app once they are on.
4. **First admin:** sign up in the app, accept the terms, then run this in the SQL editor with your email:

   ```sql
   update app_private.account_roles set role = 'admin'
   where user_id = (select id from auth.users where email = 'YOUR_EMAIL');
   ```

   Use a separate account for this. An admin account cannot act as a citizen or lawyer, and cannot delete itself in the app.
5. The Free plan pauses inactive projects and has no automatic backups. Consider both before real people depend on the app.

## 4. Legal content

Nothing is shown to the public until a named person has reviewed it.

1. Paste `supabase/content/import_drafts.sql` into the SQL editor and run it. It adds 25 article drafts (Articles 8 to 28) and the arrest guide as drafts only.
2. In the app, open Admin > Content. A qualified lawyer compares each official text with the PDF, corrects the English and Urdu, then publishes with their name and review date.
3. Add helplines from official sources, and tick "I checked this number" only after checking.
4. Have the consent text, privacy policy and all Urdu wording reviewed. English consent is approved for development only. Edit `tool/strings.txt`, then run `python tool/build_strings.py`. If the meaning of the consent changes, the version must change in the database and in `app_config.dart`.
5. Run `python tool/bundle_content.py` so that the first launch works without internet.

## 5. Web pages

```
python tool/build_web_pages.py --email YOUR_SUPPORT_EMAIL --developer "YOUR NAME" --date "D Month YYYY"
```

Host both files in `store/web/` on any public https address. Then add to `supabase.local.json`:

```json
"PRIVACY_POLICY_URL": "https://…/privacy.html",
"SUPPORT_EMAIL": "…"
```

## 6. Build

Raise the number after `+` in `pubspec.yaml` for every upload, then:

```
flutter analyze
flutter test
flutter build appbundle --release --dart-define-from-file=supabase.local.json
```

Upload `build\app\outputs\bundle\release\app-release.aab`.

## 7. Play Console

1. Create the app and use the answers in `store/LISTING.md` for the listing, data safety, permissions and reviewer access.
2. Add the privacy policy and account deletion web addresses.
3. New personal developer accounts must first run a closed test with at least 12 testers for 14 days in a row.
4. Take store screenshots from the installed app, after content is published.

## 8. Test on a real phone before the public release

- Email sign-up (signs in at once) and password reset; Google and Facebook
- Location allowed, refused and switched off; Speak and Listen in English and Urdu
- Family SMS preview; call and WhatsApp after both sides agree
- A hearing reminder, also after restarting the phone
- Airplane mode: Rights and Emergency still open
- Account deletion for a citizen and for a lawyer

## Database changes

The live migration versions have different timestamps from the file names, although the contents match. Do not run `supabase db push` against the live project: it would try to apply everything again.
