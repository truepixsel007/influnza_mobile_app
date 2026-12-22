# INFLUNZA

Flutter app for creators and brands on the INFLUNZA marketplace, backed by the
Influenzaa API (`Influenzaa.postman_collection.json` is the reference).

## Structure (MVVM)

| Folder | Holds |
| --- | --- |
| `lib/core` | Theme, assets, navigation, formatters, validators, `AppScope`, API client (`core/network`) and config |
| `lib/models` | Data classes, each parsed from the API's JSON with `fromJson` |
| `lib/services` | One class per API area (`/auth`, `/catalog`, `/creators`, `/orders`, …) over `ApiClient` |
| `lib/viewmodels` | Screen state as `ChangeNotifier`s, with no widget code |
| `lib/views` | Screens by flow: `splash`, `onboarding`, `auth`, `verification`, `creator`, `buyer`, `orders`, `earnings`, `support` |
| `lib/widgets` | Reusable UI |

## Campaigns

Brands post campaigns; the admin team approves them before creators see them.
Listed creators apply with a pitch, price, delivery time and revisions. Brands
shortlist, pass or hire; hiring pays the booking amount and creates an order.
Creators stay masked to brands until paid.

## Text styles

The app uses Plus Jakarta Sans, bundled as a variable font. A `FontWeight` alone
has no effect on it: take styles from `context.text`, and change a weight with
`.weight(...)` from `lib/core/theme/app_typography.dart`.

## Connecting the API

`ApiClient` (`lib/core/network/api_client.dart`) talks to the API:

- The server is set in one file, `lib/core/config/api_config.dart` (its
  comments are in Hindi):
  - STEP 1: uncomment the one `activeEnvironment` line you want and keep the
    others commented out (`local`, `development`, `testing`, `production`).
  - STEP 2: each environment's address. `development` is
    `https://influnza-api.onrender.com`, `testing` is `http://192.168.1.44:4000`,
    `local` is this computer (`10.0.2.2` from the Android emulator), and
    `productionUrl` stays empty until the live server exists.

  Every request goes through `ApiConfig.baseUrl` (server + `/api/v1`), so no
  other file names a server. On start the app prints the active environment and
  base URL to the terminal. For one run only, `--dart-define=APP_ENV=…` picks
  another environment and `--dart-define=API_BASE_URL=…` forces one address.
- Debug builds print every API call to the terminal
  (`lib/core/network/api_logger.dart`): method, URL, headers, the real token,
  body or file details, a cURL command to import into Postman, then the status,
  time and a short summary of the answer. Profile and release builds, and the
  production server, never log. STEP 3 in `api_config.dart` turns the log off or
  prints whole responses (`--dart-define=API_LOG_FULL=true` for one run).
  Each call also names its screen, what the API is for, how often it was
  called on that screen and in total, and warns when it needlessly repeats an
  identical call (`screen_tracker.dart`). `--dart-define=API_LOG_SHORT=true`
  prints one line per call. Describe a new endpoint in `api_directory.dart`; a
  test fails until it is there.
  Phones cut log lines at about 1000 bytes, so a longer one is printed in
  parts marked `[1/3]`. To join a copied one on a Mac:
  `pbpaste | sed -E 's/^.*\[[0-9]+\/[0-9]+\] //' | tr -d '\n' | pbcopy`
- Sign-in and sign-up share one entry: `/auth/login` texts a code to any
  number. `/auth/verify-otp` then signs in a known number, or returns a
  30-minute sign-up token for a new one, which `/auth/complete-signup` trades
  for an account with a role and a name. The access token is sent as a bearer token; the refresh
  token from the `inf_rt` cookie is kept in the platform's secure storage. A
  401 refreshes once and retries; if the refresh fails the app returns to
  sign-in.
- Errors arrive as `{ "error": { "code", "message" } }` and surface as
  `ApiException`, whose message the screens show.
- A development server returns the OTP in the response; the app shows it on the
  code screen. Payments use Razorpay Checkout, or `/checkout/{id}/mock-pay` when
  the server runs the mock gateway.
- Debug builds may use plain http to a local server (Android
  `usesCleartextTraffic` in the debug manifest, iOS `NSAllowsLocalNetworking`).
  Use https in release.

## Run and test

```bash
fvm flutter run                                   # active environment
fvm flutter run --dart-define=APP_ENV=testing      # another one, this run only
fvm flutter test
```

Tests run against an in-memory fake of the API (`test/support/fake_backend.dart`),
so they need no server.
