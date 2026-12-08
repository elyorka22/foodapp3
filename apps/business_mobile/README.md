# FoodApp Business Mobile

Flutter app for venue owners (`BUSINESS`) and their staff.

## Features

- Phone or email + password login (same `/auth/login` API as web staff panel)
- Orders, menu, statistics, and the venue cabinet
- Platform managers use `apps/manager_mobile`

## Run locally

```bash
cd apps/business_mobile
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

## Build release APK

```bash
flutter build apk --release \
  --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

## Test accounts

Use staff accounts from backend seed (`Admin123!`):

- Restaurant: `owner@foodapp.local` or `+998900000003`
