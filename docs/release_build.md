# Building the app for Google Play

The app ID is `com.huzaifawaheed.haqsathi`. A debug build is `...haqsathi.dev`, so both can be on one phone.

## Two files that are never committed

`android/key.properties`, the upload key:

```properties
storeFile=../../haqsathi-upload.jks
storePassword=...
keyAlias=upload
keyPassword=...
```

`storeFile` is read from the `android` folder. Keep the key file outside the project and keep a copy of it and its passwords somewhere safe. Make it once:

```sh
keytool -genkeypair -v -keystore haqsathi-upload.jks -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

`supabase.production.json`, in the project folder, the project for real users:

```json
{
  "SUPABASE_URL": "https://<project-ref>.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_...",
  "AUTH_LINK_HOST": "<web address, without https://>"
}
```

## Build

```sh
flutter build appbundle --release --dart-define-from-file=supabase.production.json
```

The build stops with a message if the key or a setting is missing, or if the address is the development project.

To prove that a release opens, without the upload key: add `--android-project-arg=haqsathi.notForUpload=true`. That build is signed with the debug key, is called `...haqsathi.notforupload`, and Google Play cannot take it for the real app.

## The sign-in link

A release comes back from Google sign-in by `https://<web address>/auth/callback`. Only an https link that Android has verified opens the app and no other.

The web address must serve, at its top level and without a redirect:

- `/.well-known/assetlinks.json`, from [web/.well-known/assetlinks.json](web/.well-known/assetlinks.json)
- `/auth/callback`, from [web/auth/callback.html](web/auth/callback.html), shown only if the link did not open the app

**A free address works:** a GitHub Pages user site, `https://<user>.github.io`. It needs a repository named exactly `<user>.github.io`, with an empty file `.nojekyll` so that `.well-known` is served. A project page (`<user>.github.io/<repository>`) does not work, because Android reads `assetlinks.json` only from the top level. A bought domain works too.

In `assetlinks.json`, put the SHA-256 of the **app signing key** that Play Console shows (Setup, App signing). For a build installed by hand, add the SHA-256 of the upload key as well.

In the Supabase project for real users, add `https://<web address>/auth/callback` to Authentication, URL configuration, Redirect URLs.
