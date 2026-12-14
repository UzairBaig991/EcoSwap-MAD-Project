# Firebase setup

EcoSwap uses the Firebase project **`ecoswap-cf004`**. The app configuration is already included
(`lib/firebase_options.dart`, `android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`).
You only need to check the console settings below once.

## 1. Authentication

Firebase console → **Authentication → Sign-in method**, enable:

- **Email/Password**
- **Google**

Under **Authentication → Settings → Authorized domains**, make sure `localhost` is listed (it is by
default) so Google Sign-In works with `flutter run -d chrome`.

## 2. Cloud Firestore

1. Firebase console → **Firestore Database** → create the database if it does not exist yet.
2. Open the **Rules** tab, replace everything with the contents of [`firestore.rules`](firestore.rules)
   and click **Publish**.

   Or with the Firebase CLI:

   ```bash
   npm install -g firebase-tools
   firebase login
   firebase deploy --only firestore:rules
   ```

No composite indexes are needed: every query uses a single field, and the rest of the filtering
happens in the app.

### Collections

| Path | Contents |
|---|---|
| `users/{uid}` | profile, `ecoScore`, `totalCo2Saved`, `swapsCompleted` |
| `listings/{id}` | item details, photos (JPEG data URLs), `status`: Active / Reserved / Completed / Deleted |
| `favorites/{uid}/listings/{listingId}` | saved items |
| `chats/{listingId_uidA_uidB}` | conversation summary and unread counters |
| `chats/{id}/messages/{id}` | messages |
| `reviews/{listingId_fromUid}` | one rating per person per swap |

## 3. Google Sign-In on Android

Google Sign-In on Android only works when the SHA-1 fingerprint of the signing key is registered.

```bash
cd android
./gradlew signingReport        # copy the SHA1 of the "debug" variant
```

Firebase console → **Project settings → Your apps → Android app (com.ecoswap.app) → Add fingerprint**,
paste the SHA-1, then download the new `google-services.json` into `android/app/`.

Each computer has its own debug key, so every developer has to add theirs.

## 4. Web app (recommended)

The web build currently re-uses the Android app id, which works for Auth and Firestore. For a cleaner
setup, add a **Web app** in Project settings and copy its `appId` into `DefaultFirebaseOptions.web`
in `lib/firebase_options.dart`.

## Troubleshooting

| Message in the app | Fix |
|---|---|
| "Permission denied by the database…" | Publish `firestore.rules` (step 2). |
| "This sign-in method is not enabled…" | Enable the provider (step 1). |
| Google sign-in fails on Android | Add your SHA-1 (step 3). |
| "Daily database quota reached" | The free Spark plan has daily limits; wait until the next day. |
