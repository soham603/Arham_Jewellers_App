# AGENTS.md

Instructions for AI coding agents working in this repository.

## Project Overview

**Brand name: Shree Arham Gold & Ratnesh Gold** — use this branding across UI, metadata, and content.

Shree Arham Gold & Ratnesh Gold mobile app — Flutter e-commerce application for the jewellery business, containing both:

- **Storefront** — customer-facing shopping experience (products, search, cart, checkout, orders, wishlist, profile)
- **Admin panel** — internal dashboard for managing products, orders, users, gold rates, and content

The customer/admin split is driven at runtime by `AuthController.isAdmin` (`lib/presentation/pages/main_shell_view.dart`), which swaps the bottom-nav pages and routes.

### Sibling Projects

This repo is part of a larger system. Two sibling directories sit alongside it:

| Directory | Stack | Notes |
|---|---|---|
| `../Arham_Jewellers_Web-App` | Next.js, React, TypeScript, Tailwind, shadcn/ui | Web storefront + admin. Reference for features, UI, API usage |
| `../arhamBackend` | Node.js, TypeScript, Express 5, Prisma, PostgreSQL | REST API backend |

- Never modify files in sibling directories from this repo.
- This repo is the authoritative **API endpoint reference** — the live base URL and all endpoints live in `lib/core/constants/ApiUrlConstants.dart`.

## Tech Stack

- **Framework:** Flutter (Dart SDK ^3.10.8), targeting Android, iOS, web, macOS, Windows, Linux
- **State management:** GetX (`Get.put` / `Get.find` / `.obs` / `Rx*`)
- **Networking:** dio via a central client in `lib/core/restServices/apiService.dart` (`BaseHttpService`)
- **Auth/storage:** `flutter_secure_storage` (tokens/user) + `shared_preferences` (UI prefs)
- **Notifications:** Firebase Cloud Messaging + `flutter_local_notifications`
- **Other:** `cached_network_image`, `pdf`/`share_plus`, `mobile_scanner`, `no_screenshot`, `fl_chart`

## Commands

```bash
flutter pub get   # install/resolve dependencies
flutter analyze   # static analysis (flutter_lints)
flutter test      # run widget/unit tests
dart format .     # format code (Formatter uses single quotes)
flutter build apk # / ios / web / etc. — build a release target
```

Before considering any task complete, run `flutter analyze` and `flutter test`. Fix all errors you introduced.

## Directory Conventions

```
lib/
  app/                  # GetMaterialApp, routes (app_routes.dart, app_pages.dart)
  core/
    constants/          # ApiUrlConstants.dart, admin/karat/image/timeout constants
    restServices/       # apiService.dart — the central dio client + interceptors
    theme/              # app_theme.dart, app_colors.dart
    widgets/            # shared UI widgets
    utils/              # formatters, error helpers, etc.
  data/repositories/    # repository implementations extending BaseRepository
  domain/
    entities/           # models (ProductModel, UserModel, ...)
    repositories/       # abstract interfaces (i_product_repository.dart, ...)
  presentation/
    controllers/        # GetX controllers (auth, cart, admin/*, ...)
    pages/              # screens (home, search, product, cart, checkout, admin, ...)
    shimmers/           # loading placeholders
  services/             # Dependencies.dart, deviceIdService.dart, notification_service.dart
  utils/                # legacy helpers (SessionManager, ToastUtil, ColorPallete, ...)
```

- Layer pattern: `presentation` → `domain` (interfaces) ← `data/repositories` (dio calls). Repositories share the singleton `httpClient` exposed by `lib/services/Dependencies.dart`.
- Every API call goes through the `BaseHttpService` interceptor in `lib/core/restServices/apiService.dart`, which: injects `Authorization: Bearer <token>`, retries 502/503/504 once, refreshes tokens on 401 (deduplicated via a shared completer), and redirects to `/login` when the session is unrecoverable. Requests that must skip auth pass `Options(extra: {"requiresAuth": false})`.
- Sessions are device-bound. Logins must send `deviceId` from `getDeviceId()` (`lib/services/deviceIdService.dart`); admin login also sends `deviceName` and `client: "app"`. Tokens, expiry, user data, and the admin flag are persisted via `SessionManager` (`lib/utils/SessionManager.dart`). Non-developer Super Admins are bound like customers (a different handset gives `DEVICE_CHANGED`); the developer Super Admin (`UserModel.isDeveloperSuperAdmin`) is exempt and may hold several concurrent sessions.
- `getDeviceId()` persists a stable id on first use (secure storage + SharedPreferences mirror, seeded from Android `Build.ID`) so OS updates no longer change the device identity; never read `Build.ID` directly elsewhere.
- A refresh answered with `DEVICE_CHANGED` clears tokens and routes to `/change-handset`; `TOKEN_MISMATCH`/`REFRESH_TOKEN_EXPIRED` still log out to `/login`.
- Controllers use observable state (`CurrentAppState`, `.obs`) and expose getters rather than mutating `Rx` fields externally. Match that pattern in new controllers.

## Environment

- Secrets/config live in `.env*` files, `android/key.properties`, and keystores — all gitignored. Never commit them.
- `android/app/google-services.json` (Firebase config) is committed and required for push notifications; avoid unnecessary churn to it.
- Never hardcode API keys, tokens, or credentials in code.

## Test Credentials (live backend)

For verifying flows against `https://api.ratneshgold.com/`. Test accounts only — never use in production code or commit anywhere else.

| Role | Phone | Password |
|---|---|---|
| Super Admin (owner) | +919408451986 | Admin@1234 |
| Super Admin (owner) | +919638944002 | Admin@1234 |
| Super Admin (developer) | +919879879870 | Admin@1234 |
| Customer | +918097137041 | Parth@1234 |

Notes:

- `Admin@1234` is a temporary launch password for all three Super Admins — verify flows with it, then change it.
- The app normalizes 10-digit numbers to `+91XXXXXXXXXX`; the raw API requires the international format.
- Customer accounts are device-bound on the backend. The app sends the real device id from `getDeviceId()`; for direct API logins outside the app (e.g. curling `+918097137041`), pass that account's registered `deviceId` (`SP1A.210812.016`) — otherwise login fails with `Device mismatch`.
- Admin and customer use separate endpoints (`user-login` vs `admin-login`); the app chooses based on account type and stores the result in the `isAdmin` flag. Super Admin owners are handset-bound through `admin-login`; a `DEVICE_CHANGED` on refresh routes them to `/change-handset`, where another Super Admin must approve the new device.

## Roles & Admin management

- Roles are `USER`, `ADMIN`, `SUPERADMIN`; `AuthController.isAdmin` only distinguishes admin vs customer. The Super Admin panel is `SuperAdminPanelScreen`; `profileScreen.dart` picks it over `AdminPanelScreen` when `user.role == 'SUPERADMIN'`.
- **Two kinds of Super Admin.** `UserModel.isDeveloperSuperAdmin` marks the single developer Super Admin (`+919879879870`). The two owners are device-bound like customers; the developer has no device restriction and can hold multiple concurrent sessions.
- **Self password change (all roles):** shared `ChangePasswordPage` (`lib/presentation/pages/auth/change_password_page.dart`) calling `AuthController.changePassword` → `PUT /api/v1/auth/change-password`. Reachable for customers via Profile → Security, and for admins via the Super Admin panel. Requires the current password; a plain admin can never reset a Super Admin. Backend does not invalidate sessions, so the user stays signed in after changing.
- **Super Admin recovery is peer-approved.** Forgot-password accepts a Super Admin phone and raises a request that the *other* Super Admins approve from **User Management → that Super Admin's row → Reset Password** (the action appears when the row has `pendingSuperAdminReset`); the approver re-enters their own password, self-approval is blocked, and approval revokes the target's sessions.
- **Developer account controls** live in `developer_devices_screen.dart` (`GET/DELETE /admin-access/developer-sessions`, `PATCH /admin-access/developer-account`): Super Admins can revoke the developer's sessions and disable/enable the account. The developer cannot change its own status, and at least one active Super Admin must remain.
- **Admins list:** `UserManagementScreen` filter `ADMIN` shows both `SUPERADMIN` and `ADMIN`. The backend `get-all-users` returns super admins to a super admin, so they are visible here.
- **No UI can create a `SUPERADMIN`.** `create/remove-admin` are gated to `role == 'SUPERADMIN'` and operate on `ADMIN` only. The fixed set (two owners + one developer) is provisioned by the backend `src/scripts/provisionSuperAdmins.ts`.

## Code Style

- Match existing style in the repo; use idiomatic Flutter/Dart conventions.
- No code comments unless explicitly requested.
- Prefer GetX patterns already in use (`Get.put` in `main.dart`/controllers, `Obx`/`GetBuilder` in widgets). Register long-lived controllers in `lib/main.dart` `_registerControllers()` or on demand with `Get.put`.
- Keep models' `fromJson`/`toJson` in `lib/domain/entities` and model them from actual backend JSON responses, not assumptions.
- Ask before adding any new dependency to `pubspec.yaml`.

## Git Rules

- Never commit unless explicitly asked.
- Never commit secrets, `.env*`, lockfile churn without cause, or unrelated files.