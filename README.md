# EcoSwap ♻️

A community marketplace for **giving away, swapping and selling pre-loved items** with your neighbours.
Built with Flutter and Firebase as a Mobile Application Development (MAD) project.

## Features

| | |
|---|---|
| **Accounts** | Email/password sign-up with email verification, Google Sign-In, password reset |
| **Marketplace** | Live feed of items with search, category and type filters (Free / Swap / Sell) and sorting |
| **Listings** | Post items with up to 4 photos, edit them, mark as reserved, mark as swapped, delete |
| **Chat** | Real-time one-to-one messaging per item, unread badges, quick replies |
| **Saved items** | Heart any item to save it for later |
| **Trust** | Public profiles, star ratings and reviews after a completed swap |
| **Eco impact** | CO₂ saved per item, eco points, and a community leaderboard |
| **Personalisation** | Light / dark / system theme, editable profile with photo |

## Tech stack

- **Flutter** (Material 3) for Android, iOS and Web
- **Riverpod 3** for state management
- **go_router** for navigation
- **Firebase Authentication** and **Cloud Firestore** (real-time streams)

## Project structure

```
lib/
├── main.dart                 # Firebase + app start-up
├── app.dart                  # MaterialApp, themes
├── firebase_options.dart     # Firebase configuration
├── core/                     # constants, theme, utilities, shared widgets
├── data/
│   ├── models/               # User, Listing, Chat, Message, Review
│   ├── repositories/         # all Firestore / Auth access
│   └── providers.dart        # Riverpod providers exposing the data
├── features/                 # one folder per screen area
│   ├── auth/  onboarding/  splash/  shell/
│   ├── home/  listing/  favorites/  chat/
│   └── profile/  settings/
└── routing/app_router.dart   # routes and sign-in redirects
```

## Getting started

```bash
flutter pub get
flutter run -d chrome --dart-define-from-file=.env   # web (copy .env.example to .env first)
flutter run                # connected Android device / emulator
flutter test               # unit & widget tests
```

Before the app can read or write data, publish the Firestore security rules. See
**[FIREBASE_SETUP.md](FIREBASE_SETUP.md)**; it takes two minutes.

## How photos are stored

Photos are resized and compressed on the device (≈100–170 KB each) and stored inside the Firestore
document. This keeps the project on Firebase's free **Spark** plan, because Cloud Storage for new
projects requires the paid Blaze plan.
