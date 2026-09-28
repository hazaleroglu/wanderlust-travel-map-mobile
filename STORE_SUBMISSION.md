# Wanderlust store submission

## Public URLs

- Privacy policy: `https://wanderlusttravelguide.com/privacy.html`
- Account deletion: `https://wanderlusttravelguide.com/account-deletion.html`
- Support website: `https://wanderlusttravelguide.com/`

## Review account

Create a dedicated production account containing sample favorites and one trip
plan. Provide its credentials only in App Store Connect and Play Console review
notes. Never commit them.

## App privacy / Data safety source of truth

The app processes account name and email, an optional profile photo, favorites,
visited places, trip plans and packing-list content. Location is accessed only
with permission for nearby places and route starting points. It is not used for
advertising or cross-app tracking. Diagnostic API logs are retained for security
and reliability. Validate these declarations against the submitted binary and
all third-party SDK disclosures before publishing.

## Remaining account-owner actions

- Accept current Apple and Google developer agreements.
- Complete age/content ratings, export-compliance, App Privacy and Data Safety.
- Upload localized screenshots and store descriptions.
- Add the review account and review notes.
- Upload an Xcode Archive to TestFlight and a signed Android App Bundle to the
  Play internal-testing track before production rollout.
