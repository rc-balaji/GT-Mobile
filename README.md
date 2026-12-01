# FORM — GYM TRACKER (Flutter Android only)

This is the **standalone Flutter mobile repository**. Upload the contents of this ZIP directly to the root of a new GitHub repository named `gym-tracker-mobile`.

## Important: Flutter does NOT connect to Firebase

```text
Flutter app --HTTPS JSON API--> Next.js server on Vercel --Firebase Admin SDK--> Firebase
```

Flutter intentionally has:

- No `firebase_core`, `firebase_auth`, `cloud_firestore`, FlutterFire, Firebase config or Firebase SDK imports.
- No Firebase credentials or service-account keys.
- No direct Firebase REST, Authentication, Firestore or storage requests.
- Only `http` for requests to your Next.js server and `flutter_secure_storage` for the app's API tokens.

The mobile app uses Next.js API routes for login/register, token refresh, workout CRUD and weight CRUD. Next.js verifies the Firebase ID token, derives the member UID on the server, and reads/writes only that member's records using Firebase Admin SDK.

## Configure the API URL

First deploy the `gym-tracker-web` repository to Vercel and finish its Firebase Admin setup. Copy the deployed domain, for example `https://your-gym-tracker.vercel.app`.

Create the Android platform files once, then run locally:

```bash
flutter create --platforms=android --org com.form --project-name form_gym_tracker .
flutter pub get
flutter run --dart-define=API_BASE_URL=https://your-gym-tracker.vercel.app
```

Build release APK:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://your-gym-tracker.vercel.app
```

Do **not** paste Firebase config or service-account JSON into this repository. Only the public HTTPS URL of your Next.js API is required.

## GitHub Actions APK build

Add one repository secret:

- `API_BASE_URL` = `https://your-gym-tracker.vercel.app`

The workflow installs Flutter, creates the Android platform folder if needed, runs `flutter pub get`, runs `flutter analyze`, builds a release APK with that API URL, and uploads it as a workflow artifact. You can also trigger it manually under Actions → Build Android APK → Run workflow.

## Push this folder directly to GitHub

Create an empty repository named `gym-tracker-mobile`, then run these commands from this folder:

```bash
git init -b main
git add .
git commit -m "feat: Flutter client for Next.js gym tracker API"
git remote add origin https://github.com/YOUR_GITHUB_USERNAME/gym-tracker-mobile.git
git push -u origin main
git checkout -b develop
git push -u origin develop
git checkout main
```

Use `feature/*` branches from `develop`, merge tested changes into `develop`, and release to `main` through PRs.

## Included features

- Email/password login and registration through the Next.js server.
- Secure local token storage and automatic ID-token refresh through `/api/auth/refresh`.
- Personal KPI dashboard.
- Date-first workout entry; date defaults to today and a calendar lets you backfill missed sessions.
- Workout create/read/update/delete and copy-to-share summary.
- Body-weight history with create/read/update/delete.
- Same account data as the website; both clients refresh from the shared Next.js API periodically and on app resume.

## API contract

The mobile app calls these relative paths on `API_BASE_URL`:

- `POST /api/auth/register`
- `POST /api/auth/login`
- `POST /api/auth/refresh`
- `POST /api/auth/logout`
- `GET|POST /api/workouts`
- `PATCH|DELETE /api/workouts/{id}`
- `GET|POST /api/weights`
- `PATCH|DELETE /api/weights/{id}`

All workout and weight requests use an `Authorization: Bearer <ID token>` header. Never add Firebase SDKs to Flutter for this architecture; the Next.js API remains the only Firebase access layer.
