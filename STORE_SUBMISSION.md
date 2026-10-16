# Wanderlust 1.0 store submission

This file is the release owner checklist and the source of truth for the first
public iOS and Android submission. Do not commit review-account credentials,
keystore passwords, API secrets, or store recovery codes.

## Release identity

- Marketing version: `1.0.0`
- Build number / Android version code: `1`
- iOS bundle identifier: `com.wanderlust.wanderlustMobile`
- iOS device family: iPhone only for version 1.0
- Android application ID: `com.wanderlust.wanderlust_mobile`
- Android minimum SDK: 24
- Android target SDK: 36

Every subsequent upload must increase the build number/version code, even when
the marketing version remains `1.0.0`.

## Public URLs

- Privacy policy: `https://wanderlusttravelguide.com/privacy.html`
- Account deletion: `https://wanderlusttravelguide.com/account-deletion.html`
- Support: `https://wanderlusttravelguide.com/support.html`
- Terms of use: `https://wanderlusttravelguide.com/terms.html`
- Marketing website: `https://wanderlusttravelguide.com/`

Deploy and open every URL over HTTPS before completing App Store Connect or
Play Console. The same privacy, terms, and support links are available from the
in-app Profile > Privacy & Security sheet.

## Review account and notes

A dedicated production review account has been prepared with sample favorites,
at least one visited place, one trip-plan day, and packing-list content. Keep it
active throughout review and provide its credentials only in App Store Connect
and Play Console review notes.

Suggested review notes:

> Wanderlust is a travel discovery and route-planning app. Location permission
> is optional and is requested only when the reviewer uses nearby places or
> selects the current position as a route start. The app remains usable with a
> manually selected location. Account deletion is available at Profile >
> Privacy & Security > Delete My Account. No purchases or subscriptions are
> present in version 1.0.

## Apple App Privacy source of truth

Declare the following data as collected. Nothing is used for third-party
advertising or cross-app tracking.

| Data type | Linked to user | Purpose |
| --- | --- | --- |
| Name | Yes | App functionality |
| Email address | Yes | App functionality |
| User ID | Yes | App functionality |
| Photos or videos | Yes | Optional profile photo |
| Other user content | Yes | Favorites, visits, trip plans, packing list |
| Precise location | Yes | Nearby discovery and route preview |
| Coarse location | Yes | Nearby discovery and route preview |
| Crash data | No | Analytics, app reliability, and diagnostics |

The privacy manifest in `ios/Runner/PrivacyInfo.xcprivacy` mirrors this list.
Recheck every dependency privacy manifest in the final archive before upload.

## Google Play Data safety source of truth

- Data is encrypted in transit with HTTPS.
- Users can request deletion in the app and through the public deletion URL.
- Name, email, user ID, optional profile photo, travel content, precise
  location, app diagnostics, IP address, and client/user-agent metadata are
  processed for account, app functionality, security, and reliability.
- Precise location is optional, not used in the background, and may be sent to
  the Wanderlust API and routing provider when road preview is requested.
- No data is sold and no data is used for advertising or cross-app tracking.
- Service providers listed in the privacy policy process data only to deliver
  hosting, maps, routing, email, and security functionality.

Confirm the Play Console form against the exact production providers and log
retention settings at submission time.

## Verified technical release checks (16 October 2026)

- `flutter analyze`: clean.
- `flutter test`: all tests pass.
- Android release AAB builds with Gradle 9.3.1 and AGP 9.1.0.
- AAB metadata: version `1.0.0` (1), target API 36, minimum API 24.
- AAB is signed with the configured upload key. Keep the upload key private and
  enroll the app in Play App Signing.
- The signed release AAB was rebuilt after the account-isolation fix and its
  JAR signature was verified successfully.
- All packaged native libraries have at least 16 KB ELF load-segment alignment.
- iOS release device build and unsigned archive succeed with Xcode 27 and the
  iOS 27 SDK; the archive settings validator reports no asset warnings.
- The iOS target supports iPhone only; version 1.0 does not advertise iPad
  compatibility and does not require iPad store screenshots.
- The release build declares that it does not use non-exempt encryption; the
  app uses standard HTTPS/TLS supplied by the operating system.
- iOS `Info.plist` and privacy manifest pass `plutil -lint`.
- Seven real iPhone 18 Pro Max screenshots are prepared at `1320 x 2868`.
- Seven real Pixel 9 Pro screenshots, a `512 x 512` Play icon, and a
  `1024 x 500` Play feature graphic are prepared under `store_assets/`.
- The seven Play phone screenshots are opaque 24-bit PNG files with no alpha
  channel, as required by the Play Store listing.
- Turkish and English store names, subtitles/short descriptions, full
  descriptions, keywords, categories, copyright, and version 1.0 release notes
  are prepared in `STORE_LISTING_COPY.md`.

## Current external blockers (verified 16 October 2026)

### Google Play developer account

- Identity documents have been uploaded and are under review by Google.
- Access to a physical Android device has been verified through the Google Play
  Console mobile app.
- Contact phone verification is still pending. Play Console currently requires
  the preceding account-verification tasks to be completed first.
- Publishing remains blocked until the developer-account setup is complete.

### Apple Developer Program

- The Apple Developer Program membership purchase has been completed and the
  enrollment status is still `Pending` while Apple processes the payment.
- Apple states that processing may take up to 48 hours.
- Until the membership becomes active, the Distribution certificate, App Store
  provisioning profile, App Store Connect build upload, and TestFlight steps
  cannot be completed. The local iOS archive itself builds successfully.

## Final account-owner actions

- Wait for the Google Play identity review, verify the contact phone number,
  and accept current developer agreements.
- Wait until the paid Apple Developer Program membership becomes active.
- Restrict the production Google Maps API key by Android application ID and
  the Play App Signing certificate SHA-1 for Play-distributed builds. Keep the
  upload-certificate SHA-1 only if directly installed release builds also need
  map access; restrict enabled APIs and set quotas.
- Enable Play App Signing and upload the signed AAB to Internal testing first.
- Because this is a new personal Play developer account, complete app setup,
  run a closed test with at least 12 testers opted in continuously for 14 days,
  and then apply for production access. Follow `PLAY_CLOSED_TEST_PLAN.md`.
- Create a signed Xcode Archive, run Validate App, and upload to TestFlight.
- Complete age/content ratings, export compliance, App Privacy, and Data safety.
- Copy the prepared localized metadata from `STORE_LISTING_COPY.md`, then add
  the support/privacy URLs and private review notes in each store console.
- Upload screenshots for every device class enabled in the store listing.
- Test onboarding, sign-up/login, password reset email, denied/permanently
  denied location, map loading, profile-photo selection, offline/error states,
  route planning, external navigation, and account deletion on real devices.
- Promote only the exact TestFlight/Internal testing builds that passed smoke
  testing; do not rebuild different binaries for production.
