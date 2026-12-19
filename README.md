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

- The server is set in one place, `lib/core/config/app_environment.dart`:
  - `development`: the API on this computer (`http://localhost:4000`, or
    `http://10.0.2.2:4000` from the Android emulator)
  - `testing`: `http://192.168.1.44:4000`
  - `production`: the live server (fill in `_productionUrl`)

  Change `AppEnvironment.selected` to switch, or pick one per run with
  `--dart-define=APP_ENV=development|testing|production`. Every request goes
  through `ApiConfig.baseUrl` (server + `/api/v1`), so no other file names a
  server. `--dart-define=API_BASE_URL=…` still forces one exact address.
- Sign-in is by one-time code (`/auth/register`, `/auth/login`,
  `/auth/verify-otp`). The access token is sent as a bearer token; the refresh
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
fvm flutter run                                   # selected environment
fvm flutter run --dart-define=APP_ENV=development  # another one, this run only
fvm flutter test
```

Tests run against an in-memory fake of the API (`test/support/fake_backend.dart`),
so they need no server.
