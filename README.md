# CARVOO — Peer-to-Peer Ride-Sharing Platform

CARVOO is a cross-platform ride-sharing application for coordinating journeys between drivers with spare seats and riders travelling along compatible routes. The Flutter client communicates with a Node.js/Express API, MongoDB, and Socket.IO. Its examples are localized for Pakistan and display fares in Pakistani Rupees.

> **Implementation note:** The repository implements route-based carpooling, not an AI/ML prediction system. It does not include a payment gateway. Payments are recorded as a ride workflow state, and users arrange settlement directly.

## Project overview

Informal ride coordination can leave pickup details, seat availability, requests, and trip status scattered across messages. CARVOO provides structured ride records, route-aware search, controlled booking states, and a shared view of an active trip. Server-side checks protect seat capacity and lifecycle transitions rather than trusting client-supplied state.

## Problem statement

Drivers may have unused seats while other travellers are going in the same direction. Without a common system, it is difficult to discover compatible trips, coordinate pickup and drop-off, calculate a passenger's share, or keep the driver and riders informed. CARVOO provides a digital workflow for these tasks while keeping the driver’s original journey as the basis for matching.

## Project objectives

- Let drivers publish planned rides and let riders search compatible routes.
- Support booking requests and driver-controlled acceptance or decline.
- Enforce ride and passenger state transitions on the backend.
- Check seat capacity over each overlapping route segment.
- Calculate passenger fare shares from travelled route distance.
- Provide authenticated ride chat and scoped live-location events.
- Support account OTP, profile and identity-document review, ride history, and administration.
- Provide Pakistan-oriented location examples and PKR fare displays.

## Features

- Email OTP registration/login, password authentication, JWT access/refresh sessions, and bcrypt password hashing.
- Driver ride publishing and route-aware ride search using map coordinates and route geometry.
- Booking requests, driver acceptance/decline, passenger arrival/boarding/drop-off, and trip completion/cancellation.
- Sweep-line capacity validation across passenger pickup-to-drop-off segments.
- Distance-proportional passenger fares, displayed as Rs.
- Live ride updates, ride-scoped chat, and permission-checked GPS events through Socket.IO.
- Driver statistics, ride history, profiles, identity-document upload, and admin moderation.
- Light/dark themes and Flutter Android, iOS, and web clients.

## Technology stack

| Area | Technologies |
|---|---|
| Client applications | Flutter, Dart, Provider |
| HTTP API | Node.js, Express 5 |
| Persistence | MongoDB, Mongoose |
| Real-time communication | Socket.IO |
| Authentication/security | JWT, bcrypt, Helmet, CORS, rate limiting, sanitize-html |
| Maps and geospatial | OpenStreetMap tiles, OSRM, Nominatim, Turf.js |
| Email OTP | EmailJS |
| Identity-document storage | Configurable Google Apps Script endpoint |
| Deployment configuration | Render blueprint in `render.yaml` |

## Architecture

```text
Flutter mobile/web client
    ├── REST requests ───────────────┐
    └── Authenticated Socket.IO ─────┤
                                     v
                         Node.js + Express API
                         ├── Auth, ride, admin routes
                         ├── Server-side state/capacity/fare checks
                         └── Socket.IO room/event authorization
                                     |
                                     v
                              MongoDB / Mongoose

External integrations: EmailJS, Apps Script, OSM, OSRM, Nominatim
```

The admin tools are part of the Flutter client and are protected by backend authorization. `web-app/` contains the isolated Flutter web build configuration; it is not a separate JavaScript admin application.

## Project structure

```text
CARVOO/
├── backend/                 Express API, Socket.IO server, models and tests
│   ├── config/              MongoDB and Socket.IO setup
│   ├── controllers/         Authentication, ride, and admin handlers
│   ├── middleware/          Authentication and admin authorization
│   ├── models/              MongoDB/Mongoose models
│   ├── routes/              Auth, ride, and admin route declarations
│   ├── scripts/             Environment validation
│   ├── utils/               Fare/ride helpers, OTP/email, logging
│   └── __tests__/           Jest tests
├── frontend/                Flutter Android, iOS, and web client
│   ├── lib/core/            Providers, constants, socket and theme
│   ├── lib/screens/         User, ride, tracking, chat, and admin screens
│   ├── lib/services/        API, auth, ride, location and search services
│   └── test/                Flutter widget/service tests
├── web-app/                 Isolated web build script and web bootstrap
├── assets/                  Application, documentation, and actual screenshots
├── .github/workflows/       Release and security workflows
├── render.yaml              Render service blueprint
├── README.md
├── USER_MANUAL.md
└── LICENSE
```

## Requirements

- Node.js 20 or newer and npm.
- Flutter SDK with Dart satisfying `^3.11.4` (check `frontend/pubspec.yaml`).
- A reachable MongoDB instance, local or MongoDB Atlas.
- EmailJS service/template/API keys if email OTP is to be used.
- Android Studio/Xcode only for building/running their respective native platforms.

## Setup

### 1. Configure the backend

From the repository root in PowerShell:

```powershell
Set-Location backend
Copy-Item .env.example .env
```

Edit `backend/.env` locally. Set the required values listed below; do not commit this file.

| Variable | Required | Purpose |
|---|---:|---|
| `PORT` | Yes for `npm run validate-env` | Local API port; use `5001` for the examples below. |
| `NODE_ENV` | Yes for `npm run validate-env` | Use `development` locally. |
| `MONGO_URI` | Yes | Reachable MongoDB connection string. |
| `JWT_SECRET` | Yes | Random secret of at least 32 characters. |
| `JWT_REFRESH_SECRET` | Yes | Separate random secret for refresh tokens. |
| `ADMIN_SECRET` | Yes | Required by startup validation; the current admin authorization middleware uses authenticated user emails in `ADMIN_EMAILS` instead. |
| `ADMIN_EMAILS` | Yes | Comma-separated admin email allowlist. |
| `ALLOWED_ORIGIN` | For browser clients | Comma-separated allowed origins, e.g. `http://localhost:5000`. |
| `EMAILJS_SERVICE_ID` | For OTP | EmailJS service ID. |
| `EMAILJS_TEMPLATE_ID` | For OTP | EmailJS template ID. |
| `EMAILJS_PUBLIC_KEY` | For OTP | EmailJS public key. |
| `EMAILJS_PRIVATE_KEY` | For OTP | EmailJS private key; keep server-side only. |
| `GOOGLE_APPS_SCRIPT_URL` | For document upload | Apps Script web-app endpoint used by KYC upload. |

The OTP template must accept the `otp_code` parameter. The backend validates the core server variables at startup; EmailJS and Apps Script settings are integration-specific and missing values prevent their respective operations.

Generate secrets locally (do not reuse these commands' outputs in source files):

```powershell
node -e "console.log(require('crypto').randomBytes(64).toString('hex'))"
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

Install and start:

```powershell
npm ci
npm run validate-env
npm start
```

`npm start` validates the environment before launching. The API listens on port `5001` by default if `PORT` is omitted by the server, but the validation script currently requires `PORT` and `NODE_ENV`.

Verify the service:

```powershell
Invoke-RestMethod http://localhost:5001/health
```

The health endpoint returns HTTP 200 only while MongoDB is connected.

### 2. Configure and run Flutter

In another PowerShell window:

```powershell
Set-Location frontend
Copy-Item .env.example .env
```

Set `BACKEND_URL` in `frontend/.env` to the backend address reachable by the device. Then:

```powershell
flutter pub get
flutter run
```

For Flutter web in Chrome:

```powershell
flutter run -d chrome --dart-define=BACKEND_URL=http://localhost:5001
```

For an Android emulator, use `http://10.0.2.2:5001`. For a physical device, use the computer’s LAN address and ensure the firewall permits the API port. Production builds should use HTTPS and a deployed backend URL.

### 3. Build the isolated web app

`web-app/build.sh` is a Bash script intended for Linux/macOS or a compatible Bash environment. It expects `BACKEND_URL`, uses a pinned Flutter SDK when the SDK is not on PATH, builds in a temporary directory, runs the web tests, and publishes successful output to `web-app/dist/`.

```bash
BACKEND_URL=https://your-api.example.com bash web-app/build.sh
```

`web-app/dist/` is generated output and is not source-controlled.

## API overview

All application APIs are rooted at `/api`. Protected routes require a valid bearer access token; admin routes require authenticated admin authorization.

| Group | Methods and paths | Purpose |
|---|---|---|
| Health/config | `GET /health`, `GET /api/config` | Service/database health and client limits. |
| Authentication | `POST /api/auth/signup-otp-request`, `/register`, `/login-otp-request`, `/login`, `/refresh`, `/logout`; `PATCH /api/auth/change-password` | OTP, account, and session operations. |
| Profile/KYC | `GET /api/auth/user/:email/profile`, `PATCH /api/auth/user/:email`, `POST /api/auth/user/:email/upload-id` | Profile and identity-document operations. |
| Rides | `GET /api/rides/search`, `/api/rides`, `/api/rides/:id`, `/api/rides/stats/driver`; `POST /api/rides`; `POST /api/rides/:id/chat` | Search, view, create rides, driver stats, and chat. |
| Ride lifecycle | `PATCH /api/rides/request/:id`, `/accept/:id/:passengerEmail`, `/decline/:id/:passengerEmail`, `/kick/:id/:passengerEmail`, `/arrive/:id/:passengerEmail`, `/board/:id/:passengerEmail`, `/dropoff/:id/:passengerEmail`, `/pay/:id/:passengerEmail`, `/start/:id`, `/end/:id`, `/cancel/:id` | Server-validated booking and trip actions. |
| Admin | `/api/admin/users`, `/rides`, `/verifications/pending`, `/stats`, `/settings/signup-domains` | User/ride moderation, verification review, statistics, and signup-domain settings. |

See `backend/routes/` for the authoritative route declarations and `USER_MANUAL.md` for the full endpoint reference.

## Admin panel

The admin interface is available inside the Flutter application for accounts authorized by the backend. It supports user and ride moderation, identity-document review, signup-domain settings, and platform statistics. There is no separate standalone admin web application.

## Testing and verification

From `backend/`:

```powershell
npm test -- --testTimeout=300000
```

From `frontend/`:

```powershell
Copy-Item .env.example .env
flutter analyze
flutter test test/ride_status_panel_test.dart test/no_rides_found_test.dart test/health_service_test.dart
```

The MongoDB-backed tests may require a MongoDB Memory Server binary download. Tests requiring external services, a real email provider, GPS hardware, or deployed configuration need separate integration/field verification. Do not treat an unexecuted or environment-blocked test as passing.

## Screenshots

Existing local screenshots are excluded from public distribution because they contain account names/emails and pre-rebrand UI. Replace them with sanitized CARVOO captures before publishing screenshots.

## Known limitations

- No payment gateway or automatic money transfer is implemented.
- OTP delivery depends on correctly configured EmailJS credentials and template.
- KYC document upload depends on the configured Apps Script endpoint.
- Mapping, routing, and address search depend on external providers and network access.
- GPS quality and background behavior depend on device permissions and require real-device testing.
- The repository does not provide verified large-scale performance or production-uptime measurements.

## Future enhancements

- Add end-to-end testing against a stable test database and controlled external-service mocks.
- Conduct load, field GPS, route-matching, and independent security testing.
- Add notifications and emergency workflows after requirements and safety review.
- Evaluate a licensed Pakistani payment provider if online payment becomes a project requirement.
- Add Urdu localization and deployment/monitoring documentation.

## Contributors

The existing license and backend package metadata credit Priyanshu Sharan as the original source author. The full university project team and individual roles are not identified in this source tree; add them only after the team confirms the names and contributions.

## License

This project is distributed under the MIT License. See [LICENSE](LICENSE).
