# Dexor

> Offline-first, 100% local-processing developer utility suite for Android, iOS, desktop, and web.

Dexor bundles 58 developer utilities across Dev Tools, Text/Data, Encoding, Image, PDF, Security, Colors, and Date/Time. Everything runs on-device with no network requests.

## Highlights

- **58 implemented tools** — every route in `ToolRegistry` opens a working screen.
- **Persistent preferences** — theme mode, accent color, font scale, compact mode, editor options, favorites, and recent tools are saved locally.
- **Editor controls** — line numbers, word wrap, and editor font size apply to every code editor.
- **Command palette** — search any tool by name, description, category, or tag. Open with the search icon or **Ctrl/Cmd + K**.
- **Favorites and history** — star tools from the dashboard or palette; recently opened tools appear automatically.
- **Responsive layout** — desktop sidebar, mobile drawer, resizable split panes.
- **100% offline** — no external APIs, CDNs, or network calls at runtime.

## Tool categories

- **Dev Tools** — JSON Formatter, Base64 Encoder/Decoder (text + files), URL Parser, HTML Entities, Regex Tester (groups + replacement), JWT Decoder (HS verification), Diff Viewer, YAML ↔ JSON, UUID Generator (v1/v4/v7).
- **Text / Data** — String Hasher (MD5/SHA-1/SHA-224/SHA-256/SHA-384/SHA-512 + HMAC + compare), Token Generator, Lorem Ipsum, Markdown Preview (tables, task lists, links, images, strikethrough), Text Diff, Word Counter, Case Converter, Unicode Inspector (grapheme clusters).
- **Encoding** — Hex, Binary, Unicode Escape, Morse Code.
- **Image** — Resizer, Compressor, Converter (JPG/PNG/WebP/BMP/GIF/TIFF/ICO + HEIC input), Cropper, Splitter, Color Picker (image palette sampler), SVG Optimizer, EXIF Viewer (+ metadata stripping), QR Generator, Background Remover, Image Rotator, OCR, Social Media Resizer, Batch Processor, Passport Photo Maker, Transparent PNG Maker.
- **PDF** — Full offline PDF Toolkit: create, merge, split, delete/rotate/crop/rearrange, annotate, watermark, eSign, protect/unlock, redact, compress, extract text/images, PDF ↔ images, OCR, fill/flatten forms, metadata, compare, viewer, share.
- **Security** — Crypto Hasher, Password Generator, Password Strength, Certificate Inspector.
- **Colors** — Palette Generator, Contrast Checker, Gradient Builder, Tailwind Colors.
- **Date / Time** — Unix Timestamp (both directions), Cron Parser (macros + named months/days), Timezone Converter (with DST rules for US/EU/AU/NZ), Duration Calculator.

## Quick Start

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter test
```

## CI/CD

`.github/workflows/ci.yml` runs on every push and pull request:

1. **Analyze and test** — formats `lib` and `test`, runs `flutter analyze`, and runs `flutter test`.
2. **Build signed Android release** — runs for pushes to `main`, tags, and manual dispatches. Produces a signed APK and AAB.
3. **Publish GitHub release** — pushing a `v*` tag (for example `v1.0.0`) publishes the APK and AAB as a GitHub release.

### Release signing

CI expects these repository secrets:

| Secret | Purpose |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | Base64-encoded `upload-keystore.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | Keystore password |
| `ANDROID_KEY_PASSWORD` | Key password |
| `ANDROID_KEY_ALIAS` | Key alias (`upload`) |

Generate the keystore and publish the secrets with:

```powershell
pwsh ./tool/setup_android_signing.ps1 -PushSecrets
```

The script writes `android/app/upload-keystore.jks` and `android/key.properties`; both are
git-ignored. Back them up — losing the upload key requires a Google Play key reset.

For local release builds without `key.properties`, Gradle falls back to the debug keystore.
