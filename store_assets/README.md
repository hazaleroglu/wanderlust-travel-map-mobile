# Wanderlust 1.0 store assets

These files are ready to upload with the first iPhone and Android release.
All screenshots are direct captures of the real app; no UI was recreated or
placed inside a device mockup.

## App Store

Upload the seven files in `app_store/iphone_6_9/tr/` in filename order.

- Device: iPhone 18 Pro Max
- Dimensions: `1320 x 2868` portrait PNG
- Locale represented in the UI: Turkish
- iPad assets are intentionally omitted because version 1.0 is iPhone-only.

The same screenshots can be reused for another localization when appropriate,
or replaced later with captures of the corresponding in-app language.

## Google Play

Upload the seven files in `google_play/phone/tr/` in filename order.

- Device: Pixel 9 Pro
- Dimensions: `1280 x 2856` portrait PNG
- Locale represented in the UI: Turkish

Additional Play listing assets:

- `google_play/graphics/app-icon-512.png`: `512 x 512` RGBA PNG
- `google_play/graphics/feature-graphic-1024x500.png`: `1024 x 500` PNG

The feature graphic was generated with the built-in image generation tool from
the existing Wanderlust brand mark. Final prompt: premium travel-tech Google
Play feature graphic, midnight navy background, cyan/teal aurora, subtle route
line and coastal mountains, no text, badges, borders, device mockups, or
watermarks; preserve the supplied Wanderlust symbol and palette.

## Recommended screenshot order

1. Discover map
2. Place detail
3. Smart route suggestions
4. Route map
5. Trip plan
6. Smart packing list
7. Travel passport

## Social media assets

Instagram feed posts and the seven-slide feature carousel are stored under
`social/instagram/`. The final exports use the `1080 x 1350` portrait format.
Reusable backgrounds and real app captures are kept in `sources/`, while the
iPhone frame source is kept in `mockups/`.

The generation scripts are available in `tooling/` and use the existing store
screenshots and Wanderlust branding assets. They require Node.js and the
`sharp` package.
