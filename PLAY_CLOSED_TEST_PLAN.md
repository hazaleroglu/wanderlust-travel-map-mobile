# Wanderlust Google Play closed-test plan

Google Play requires personal developer accounts created after 13 November
2023 to run a closed test before applying for production access. At least 12
testers must remain opted in continuously for 14 days.

Official reference:
https://support.google.com/googleplay/android-developer/answer/14151465

## Prepare while account verification is pending

- Recruit 15 to 18 willing testers so the test remains above the 12-person
  minimum if someone leaves.
- Each tester needs their own Google account and a compatible physical Android
  device. Never request their passwords.
- Keep a private list of tester email addresses, opt-in dates, device models,
  Android versions, and feedback. Do not commit personal email addresses to the
  repository.
- Tell testers that they must stay opted in for the full 14-day period and
  should report real usability or stability feedback.

## Start after Play account approval

1. Create the app record in Play Console.
2. Complete the store listing and all App content declarations.
3. Enable Play App Signing.
4. Upload `build/app/outputs/bundle/release/app-release.aab` to Internal testing
   and perform a smoke test.
5. Create a Closed testing track named `1.0 closed test`.
6. Add the tester email list or a dedicated Google Group.
7. Publish the closed-test release and share Play Console's opt-in link.
8. Ask every tester to open the link with the listed Google account, opt in,
   install from Google Play, and remain opted in continuously for 14 days.
9. Keep at least 12 testers opted in throughout the entire period. Do not apply
   for production access early.
10. Record the feedback received and the changes or validation performed.
11. After Play Console marks the requirement complete, apply for production
    access and answer its testing questions truthfully.

## Suggested feature coverage

- Account creation, login, logout, and password reset
- Optional location permission allowed, denied, and permanently denied
- Discover map, search, filters, and place details
- Favorite and visited-state isolation between two accounts
- Route suggestions, starting-point selection, and route map
- Trip days, stop ordering, and external navigation
- Smart packing list
- Profile photo selection
- Turkish and English localization
- Light, dark, and system themes
- Offline, slow-network, and API error states
- In-app account deletion

## Copy-ready tester invitation

> Wanderlust Android kapalı testine katıldığın için teşekkürler. Sana gönderilen
> Google Play katılım bağlantısını, test listesine eklenen Google hesabınla açıp
> teste katıl ve uygulamayı Play Store üzerinden yükle. En az 14 gün boyunca
> testten ayrılma. Bu süre içinde keşif haritası, favoriler, ziyaret edilen
> yerler, rota planlama, gezi planı, bavul listesi ve hesap silme akışlarını
> dene. Hata, çökme veya anlaşılmayan bir ekran görürsen ekran görüntüsü, cihaz
> modeli, Android sürümü ve yaptığın adımlarla birlikte bana bildir.
