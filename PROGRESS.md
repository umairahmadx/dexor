# Dexor — Implementation Status

> **Status:** All registered tools implemented and wired.
> **Tool count:** 58 tools across 8 categories.

---

## ✅ Completed

### Core Infrastructure
- [x] **Theme System** — Material 3, light/dark modes, accent color selection (5 swatches)
- [x] **Persistent Settings** — saved to `dexor_settings.json` in the app support directory:
  - Theme mode (System/Light/Dark)
  - Accent color (Cyan, Blue, Green, Amber, Pink)
  - Font scale (0.9–1.2)
  - Compact mode density
  - Editor line numbers, word wrap, and font size
  - Recent tools and favorites
- [x] **Routing System** — named routes for every tool + home + preferences
- [x] **Tool Registry** — metadata for 58 tools with search, category filtering, descriptions, favorites
- [x] **Command Palette** — searchable tool lookup via `SearchDelegate`; Ctrl/Cmd + K shortcut
- [x] **Home Dashboard** — categories, recent tools, favorites, featured tools
- [x] **Preferences Screen** — appearance, editor settings, history, export/import, about, licenses
- [x] **Shared Widgets** — ThemedCodeEditor (line numbers, wrap, font size), SplitPane, ToolStatusBar, CopyButton

### Tool Implementations (58 / 58)
- **Dev Tools (9):** JSON Formatter, Base64 Encoder/Decoder, URL Parser, HTML Entities, Regex Tester, JWT Decoder, Diff Viewer, YAML ↔ JSON, UUID Generator
- **Text / Data (8):** String Hasher, Token Generator, Lorem Ipsum, Markdown Preview, Text Diff, Word Counter, Case Converter, Unicode Inspector
- **Image (16):** Image Resizer, SVG Optimizer, Color Picker, Image Converter, EXIF Viewer, QR Generator, Image Compressor, Background Remover, Image Rotator, OCR, Social Media Resizer, Batch Processor, Image Cropper, Image Splitter, Passport Photo Maker, Transparent PNG Maker
- **PDF (9 routes):** PDF Toolkit with 31 operations (create, merge, split, delete, rotate, rearrange, crop, text/image, watermark, page numbers, annotate, eSign, protect, unlock, redact, remove watermark, compress, extract text/images, PDF ↔ images, PDF → text, OCR, compare, fill form, metadata, flatten, viewer, share)
- **Security (4):** Crypto Hasher, Password Generator, Password Strength, Certificate Inspector
- **Encoding (4):** Hex Converter, Unicode Escape, Morse Code, Binary Converter
- **Colors (4):** Palette Generator, Contrast Checker, Gradient Builder, Tailwind Colors
- **Date / Time (4):** Unix Timestamp, Cron Parser, Timezone Converter, Duration Calculator

---

## 🎨 UI/UX Features

- Responsive layout — desktop sidebar, mobile drawer
- Command palette with keyboard shortcut (Ctrl/Cmd + K)
- Status bars on tool screens
- Instant theme/accent updates
- Compact mode and font scaling
- Favorites and recent-tool history
- Material 3 styling with dark-first design

---

## 🧪 Testing

```bash
flutter test
```

- App smoke test
- Route/title consistency test for all registered tools
- PDF operations service tests
- Utility unit tests (YAML, SVG optimizer, EXIF parser)

---

## 🔐 Offline-First

- No network calls in any tool logic
- All processing is pure Dart or on-device platform code
- No external APIs or CDNs required at runtime
- Settings and history stored locally on device
