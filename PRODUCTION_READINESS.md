# Production readiness

## Automated release gates

- Flutter formatting, static analysis, unit/widget tests and secret scanning must pass.
- Android release builds require a non-debug upload keystore and a restricted Maps key.
- iOS release compilation runs without code signing in CI; an App Store archive must additionally pass Xcode signing.
- Production builds must define an HTTPS `API_BASE_URL` and `APP_VERSION`.

## Required GitHub secrets

- `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`
- `MAPS_API_KEY`: restricted to the production Android package and SHA-256 signing certificate.
- `PRODUCTION_API_BASE_URL`

## Manual store gates

- Rotate the previously exposed Google Maps key. Restrict the replacement Android key by package/certificate and the iOS key by bundle identifier.
- Run smoke tests on at least one physical Android device and one physical iPhone: registration, login, avatar selection/upload, location permission states, map marker selection, route opening, offline launch and session refresh.
- Complete App Store privacy nutrition labels and Google Play Data safety from the actual production data flow.
- Verify camera/photo and location purpose strings against the submitted build.
- Validate screenshots at small phone, large phone and tablet widths with text size 100%, 150% and 200%.
- Configure log collection/alerting for backend JSON logs and verify a synthetic mobile crash reaches the collector.

No checklist can replace Apple/Google account actions, signing certificates, physical devices or store review. A release must not be promoted while any manual gate is incomplete.
