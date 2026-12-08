# FoodApp Manager Mobile

Flutter app for platform managers (`MANAGER`).

Venue owners use `apps/business_mobile`. Super-admins use `apps/control_mobile`.

## Features

- Phone or email + password login
- Orders across venues, courier assignment
- Restaurant and store lists, their menus
- Courier list

## Run locally

```bash
cd apps/manager_mobile
flutter pub get
flutter run \
  --dart-define=API_BASE_URL=https://your-api.example.com/api/v1
```

Android package: `com.foodapp.manager_mobile`.

Push notifications need a Firebase Android app with that package and `GOOGLE_SERVICES_JSON_MANAGER_B64` in GitHub secrets.
