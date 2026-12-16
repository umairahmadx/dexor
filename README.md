# DevTools Hub

> Offline-first, 100% local-processing developer utility suite for iOS, Android, Web, macOS, Windows, and Linux.

## ✅ What's Working Now

### 15 Production-Ready Tools
- **JSON Formatter** — Format, minify, validate JSON
- **Base64 Encoder/Decoder** — Text ↔ Base64 conversion
- **URL Parser** — Decompose and reconstruct URLs
- **HTML Entities** — Escape/unescape markup
- **Regex Tester** — Pattern matching with live feedback
- **JWT Decoder** — Decode tokens into header/payload/signature
- **YAML ↔ JSON** — Format conversion
- **String Hasher** — MD5, SHA-1, SHA-256, SHA-512 hashing
- **Password Generator** — Cryptographically secure password generation
- **Case Converter** — 7 case styles (camelCase, snake_case, etc.)
- **Word Counter** — Character, word, line, sentence, paragraph counting
- **Lorem Ipsum** — Configurable placeholder text generator
- **Hex Converter** — Text ↔ Hex encoding
- **Binary Converter** — Text ↔ Binary encoding

### Features
- 🎨 **Themeable** — Light/Dark mode, 5 accent colors, font scaling, compact mode
- 🔍 **Command Palette** — Search any tool by name or category
- ⚡ **Responsive** — Desktop sidebar, tablet drawer, mobile navigation
- 🔐 **100% Offline** — Zero network calls, all processing on-device
- 🧬 **Extensible** — 51 tool routes with placeholder scaffolds for remaining implementations

## Quick Start

```bash
flutter pub get
flutter run
```

## Navigation

- **Home** — Browse tools by category or search
- **Command Palette** — Click search icon or use keyboard (future: ⌘K/Ctrl+K)
- **Preferences** — Settings icon in top bar

## Status

- ✅ **29% complete** (15/51 tools)
- ✅ **All 51 routes wired** and accessible via placeholder shells
- ✅ **Architecture proven** for rapid tool addition
- ✅ **Tests passing**

See `PROGRESS.md` for detailed implementation status.

## CI/CD

`.github/workflows/ci.yml` runs on every push and pull request:

1. **Analyze and test** — verifies formatting, runs `flutter analyze`, and runs `flutter test`.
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
Publishing to Google Play additionally requires a Play service-account credential and a
`flutter build appbundle` upload step, which is not configured here.

