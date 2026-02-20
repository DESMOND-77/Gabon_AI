Please add Noto fonts here to cover missing glyphs。

Recommended files to add (place into `assets/fonts/`):

- NotoSans-Regular.ttf
- NotoSans-Bold.ttf (optional, weight 700)

Where to get them:
- Google Fonts (Noto Sans): https://fonts.google.com/specimen/Noto+Sans
- Noto project (all languages): https://www.google.com/get/noto/

After placing the files, run:

```bash
flutter pub get
flutter clean
flutter run
```

Notes:
- `pubspec.yaml` is already configured to register `NotoSans` as a font family.
- The app typography uses Inter as the primary font and will fall back to `NotoSans` for missing characters.
- If you need additional Noto families (e.g., `NotoSansSymbols` or language-specific Noto fonts), add them to this directory and update `pubspec.yaml` fonts list accordingly.
