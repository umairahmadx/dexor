# Dexor — Implementation Status

> **Status:** All registered tools implemented and wired.
> **Tool count:** 342 tools across 10 categories.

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
- [x] **Tool Registry** — metadata for 342 tools with search, category filtering, descriptions, favorites
- [x] **Command Palette** — searchable tool lookup via `SearchDelegate`; Ctrl/Cmd + K shortcut
- [x] **Home Dashboard** — categories, recent tools, favorites, featured tools
- [x] **Preferences Screen** — appearance, editor settings, history, export/import, about, licenses
- [x] **Shared Widgets** — ThemedCodeEditor (line numbers, wrap, font size), SplitPane, ToolStatusBar, CopyButton

### Tool Implementations (342 / 342)
- **Dev Tools (69):** JSON Formatter, JSON Diff, JSON Lines Converter, XML Formatter, SQL Formatter, XML ↔ JSON, TOML ↔ JSON, JSONPath Tester, JSON Schema Validator, CSS Formatter, HTML Formatter, String Escaper, Base64 Encoder/Decoder, URL Parser, URL Encoder/Decoder, HTML Entities, Regex Tester, JWT Builder, JWT Decoder, Diff Viewer, YAML ↔ JSON, CSV ↔ JSON, JSON to Models, UUID Generator, IPv4 Subnet Calculator, HTTP Status Codes, JSON Schema Generator, CSV to SQL Generator, MIME Type Lookup, ULID Generator, Semantic Version Tool, cURL to Code Converter, .env ↔ JSON, SQL INSERT Extractor, NanoID Generator, HTTP Header Parser, YAML Formatter, IPv6 Subnet Calculator, GraphQL Formatter, User-Agent Parser, Chmod Calculator, Gitignore Generator, Plist ↔ JSON, INI ↔ JSON, JSON5 to JSON, CRC32 Calculator, JSON Flatten & Unflatten, JSON Deep Merge, JSON Patch Applier, Line Ending Converter, Query String ↔ JSON, Shell Quote Converter, HTML Meta Tag Generator, Glob Pattern Tester, JSON Pointer Evaluator, Robots.txt Generator, HTML to JSX Converter, CSS Box Shadow Generator, Conventional Commit Builder, EditorConfig Generator, .htaccess Redirect Generator, CSS Flexbox Generator, CSS Text Shadow Generator, ASCII Table, CSS Grid Generator, CSS Filter Generator, Sitemap Generator, CSS Keyframes Generator, Docker Run Generator
- **Text / Data (45):** String Hasher, Token Generator, Lorem Ipsum, Markdown Preview, Text Diff, Word Counter, Case Converter, Unicode Inspector, Line Sorter, Markdown to HTML, HTML to Markdown, Find & Replace, Data Extractor, Markdown Table Generator, Markdown TOC Generator, Word Frequency Analyzer, Slug Generator, Markdown Lint, Text Chunker, Markdown Table to CSV, Text Readability Analyzer, HTML Table ↔ CSV, NATO Phonetic Converter, CSV Profiler, Bionic Reading Converter, CSV Deduplicator, Text Redactor, Fake Data Generator, CSV Filter & Sort, CSV Group & Aggregate, Markdown Table Formatter, CSV Transpose, Text Wrapper, Text Cleaner, CSV Merger, CSV Join, Markdown to Plain Text, Subtitle Converter, Text Summarizer, Markdown Link Extractor, Subtitle Time Shifter, Text Reverser, Smart Quotes Converter, Text Repeater, Random Picker
- **Image (63):** Image Resizer, SVG Optimizer, Color Picker, Image Converter, EXIF Viewer, QR Generator, Image Compressor, Background Remover, Image Rotator, OCR, Social Media Resizer, Batch Processor, Image Cropper, Image Splitter, Passport Photo Maker, Transparent PNG Maker, Image Effects, Favicon Generator, Image Collage, Image Blur & Pixelate, Color Vision Simulator, Image Watermark, Image Compare, Barcode Generator, Image Border & Corners, Image ASCII Art, Image Placeholder, Image Palette Extractor, Image Stitcher, Image Histogram, Image Levels, Image Sharpen, Image to Base64, Base64 to Image, Image Metadata Remover, Image Duotone, Image Meme Generator, Image Vignette, Image Posterize, Image Edge Detector, Image Hue Shift, Image Threshold, Image Emboss, Image Dither, Image Noise, Image Bloom, Image Chromatic Aberration, Image Oil Paint, Image Swirl, Image Color Replacer, Image Channel Mixer, Image Halftone, Image Invert, Image Color Balance, Image Channel Extractor, Image Histogram Equalizer, Image Color Tint, Image Curves, Image Median Filter, Image Gaussian Blur, Image Solarize, Image Color Quantizer, Image Channel Swap
- **PDF (10 routes):** PDF Toolkit with 74 operations (create, Markdown to PDF, merge, split, delete, remove blank pages, remove pages matching text/query, extract pages matching text/query, remove duplicate pages, split odd/even pages, interleave PDFs, split by text, split at blank pages, rotate, rearrange, reverse pages, crop, text/image, watermark, page numbers with custom format/position, headers & footers, Bates numbering, stamps, annotations incl. highlight/underline/strike/note/shapes/freehand, clickable links, auto-detect URLs/emails into links, annotation manager (list, export JSON/CSV, delete), eSign, protect with granular permissions, unlock, area redact, search & regex redact, remove watermark, sanitize PDF (metadata/annotations/attachments/forms/bookmarks), compress, compress to target size in KB, extract text/images, flatten forms only while keeping annotations editable, interactive fill form (per-field text/checkbox/dropdown), form data JSON/CSV export and JSON import, form field editor (properties incl. move/resize/read-only/tooltip/max length), PDF ↔ images, PDF → text, PDF → editable Word (.docx), PDF → Markdown, grayscale and high-contrast B&W PDF, auto-trim blank margins, OCR with script selection, searchable PDF, PDF/A export, batch operations (incl. PDF to Word, grayscale, trim margins, remove blank pages), nested bookmarks, flat print, insert/duplicate/extract pages, insert pages from another PDF, N-up imposition (2-up/4-up/9-up/booklet), page resize/scale, poster tile pages, split to multiple files ZIP, split by bookmarks ZIP, merge with nested source bookmarks, auto-generate bookmarks from headings, clickable table of contents page, metadata, attachments (list/add/extract), PDF inspector report, compare, flatten, flatten annotations only, viewer, share, print) + standalone **Scan to PDF** Office Lens-style scanner (camera capture, multi-page, auto/manual perspective flattening, book double-page split, two-sided ID card merge, QR/barcode detection, auto/manual crop, rotate, filters, OCR scripts, searchable PDF, PDF/JPG ZIP export); OCR tool supports searchable PDF with invisible text layer
- **Audio (51):** MP3 Cutter, MP3 Merger, MP3 Splitter, MP3 Tag Remover, MP3 Info Viewer, MP3 Tag Editor, MP3 Cover Art, MP3 Looper, WAV Cutter, WAV Merger, WAV Splitter, WAV Reverser, WAV Normalizer, WAV Channel Converter, WAV Silence Trimmer, WAV Fader, WAV Bit Depth Converter, WAV Resampler, WAV Info Viewer, WAV Looper, WAV Mixer, WAV Tone Generator, WAV Volume Changer, WAV DC Offset Remover, WAV Waveform Visualizer, WAV Echo, WAV Speed Changer, WAV Tremolo, WAV Noise Gate, WAV Compressor, WAV Noise Generator, WAV Bitcrusher, WAV Ring Modulator, WAV Distortion, WAV Chorus, WAV Stereo Widener, WAV Limiter, WAV Flanger, WAV Filter, WAV Reverb, WAV Vocal Remover, WAV Phaser, WAV Vibrato, WAV Auto Pan, WAV 3-Band EQ, WAV Ping-Pong Delay, WAV Phase Inverter, WAV Stereo Balance, WAV Frequency Sweep, WAV Reverse Reverb, WAV Stereo Analyzer
- **Security (23):** Crypto Hasher, Password Generator, Passphrase Generator, Password Strength, Certificate Inspector, SSH Public Key Inspector, File Checksum, TOTP Generator, OAuth PKCE Generator, PBKDF2 Key Derivation, HOTP Generator, HMAC Calculator, Shamir Secret Sharing, Secure Random Bytes Generator, Basic Auth Header Generator, CSP Header Generator, Secret Scanner, URL Safety Analyzer, Password Policy Checker, SRI Hash Generator, Recovery Code Generator, Security Headers Generator, CORS Header Generator
- **Encoding (27):** Hex Converter, Unicode Escape, Morse Code, Binary Converter, Number Base Converter, Base32 Encoder/Decoder, Text Cipher, Base58 Encoder/Decoder, Base85 Encoder/Decoder, Punycode Converter, Quoted-Printable Encoder/Decoder, Base62 Encoder/Decoder, Data URI Codec, Vigenère Cipher, Base45 Encoder/Decoder, Base91 Encoder/Decoder, Rail Fence Cipher, Playfair Cipher, Bacon Cipher, Gray Code Converter, Polybius Square Cipher, Braille Converter, A1Z26 Converter, Crockford Base32, Tap Code, IEEE 754 Converter, Base36 Encoder/Decoder
- **Colors (12):** Palette Generator, Contrast Checker, Gradient Builder, Tailwind Colors, Color Name Finder, Color Converter, Color Mixer, Color Temperature Converter, Color Difference Calculator, APCA Contrast Calculator, Color Shades Generator, OKLCH Color Converter
- **Converters (24):** Unit Converter, Roman Numeral Converter, Number to Words Converter, Scientific Notation Converter, CSS Unit Converter, Aspect Ratio Calculator, Download Time Calculator, PPI Calculator, Cooking Measurement Converter, Fuel Economy Converter, Frequency Converter, Power Converter, Torque Converter, Data Rate Converter, Data Size Converter, Speed Converter, Pressure Converter, Energy Converter, Angle Converter, Temperature Converter, Paper Size Converter, Time Unit Converter, Flow Rate Converter, Density Converter
- **Date / Time (18):** Unix Timestamp, Cron Parser, Timezone Converter, Duration Calculator, Date Calculator, Cron Expression Builder, Age Calculator, Week Number Calculator, Date Formatter, Business Days Calculator, Work Hours Calculator, Moon Phase Calculator, Sleep Cycle Calculator, Julian Date Converter, Timezone Meeting Planner, Sunrise & Sunset Calculator, Zodiac Sign Calculator, Countdown Calculator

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
- PDF operations service tests (including annotations, stamps, headers/footers, search & redact, batch, bookmarks, page tools, form editor, permissions, scan exports)
- Scan processor tests (auto-crop, perspective quad detection/homography warp, book split, ID card merge, filters, rotation, normalized crop)
- PDF layout tests (N-up, booklet, resize pages, split to files ZIP)
- PDF document tool tests (attachments, annotation manager, form properties, Bates numbering, links, auto-detected links, insert PDF pages, PDF/A export, nested bookmarks, page numbering, flatten annotations, PDF-to-Word DOCX, Markdown-to-PDF generation, target-size compression, margin trimming, grayscale/B&W, split by bookmarks, merge with bookmarks, auto bookmarks, clickable table of contents, sanitization, inspector report, blank page removal, text-page removal/extraction, duplicate-page removal, odd/even page split, PDF interleaving, split-by-text and blank-page segmentation, page reversal, poster tiling, Markdown conversion, form data export/import, flatten forms only, expanded batch operations)
- Searchable OCR PDF invisible text-layer tests
- MP3 tools unit tests (frame parsing, inspection, VBR header detection, frame-aligned cutting, merging, splitting, looping, ID3 tag stripping, timestamp parsing/formatting)
- ID3 and cover art unit tests (v2.2/v2.3/v2.4 tag reading, text tag writing, UTF-16 values, unknown-frame preservation, APIC extraction/embedding/removal, MIME detection)
- WAV tools unit tests (PCM/float parsing, info, sample-accurate cutting, format-checked merging, segment splitting, frame reversal, peak normalization, channel conversion, silence trimming, fading, bit-depth/float conversion, linear-interpolation resampling, frame looping, info reporting, multi-track mixing, tone generation, decibel gain adjustment, invalid-file rejection)
- Base45 RFC 9285 vector and invalid-input tests
- .env ↔ JSON parsing/writing tests (comments, export, quotes, escapes, multiline, JSON types, errors)
- SQL INSERT extraction tests (multi-row values, quoted identifiers, escapes, NULL/number/boolean values, CSV/JSON output, multi-table selection, invalid SQL)
- Text readability tests (counts, syllables, Flesch/Flesch-Kincaid/Gunning Fog/SMOG/ARI/Coleman-Liau, difficulty labels)
- Color converter tests (HEX/RGB/HSL/HSV/CMYK parsing, formatting, invalid input)
- Base91 vector/binary/invalid-input tests
- NanoID tests (presets, custom and Unicode alphabets, deterministic random, sizes, validation)
- HTTP header parser tests (requests, responses, folded headers, cookies, query params, JSON output, errors)
- Date formatter tests (ISO/Unix/fractional/YYYYMMDD parsing, custom pattern tokens, RFC 2822, invalid dates)
- YAML formatter tests (validation, canonical output, key sorting, invalid input)
- IPv6 subnet tests (compression/expansion, classification, IPv4-mapped, zones, prefix networks/ranges/counts, invalid inputs)
- HTML table ↔ CSV tests (entities, attributes, multiple tables, delimiters, round-trips, errors)
- NATO phonetic converter tests (letters, digits, punctuation, multi-line, empty input)
- GraphQL formatter tests (queries, fragments, aliases, directives, comments, minification, malformed input)
- User-Agent parser tests (browser/engine/OS detection, Android devices, bots, clients, empty input)
- Scientific notation converter tests (decimal/scientific/engineering/E-notation, zero, grouping, invalid input)
- Image to Base64 tests (PNG/JPEG/GIF/WebP/BMP/ICO/TIFF/HEIC/SVG magic detection, extension fallback, data URI, errors)
- WAV resampler tests (up/downsampling interpolation, stereo, float WAV, duration preservation, invalid targets)
- Chmod calculator tests (octal/symbolic parsing, setuid/setgid/sticky bits, ls strings, commands, invalid modes)
- CSV profiler tests (type detection, empty/unique/most common stats, numeric min/max/mean/median, delimiters, headerless/duplicate headers, errors)
- Business days tests (inclusive weekday counts, weekends, holidays, add/subtract offsets, holiday list parsing, invalid ranges)
- WAV loop and info report tests (frame repetition, stereo/24-bit, odd 8-bit padding, format preservation, report fields, invalid repetitions)
- OAuth PKCE tests (RFC 7636 S256 vector, plain method, verifier/state generation, deterministic random, validation)
- CSS unit converter tests (px/rem/em/%/pt/pc/in/cm/mm conversions, root/parent scaling, formatting, invalid units/sizes)
- WAV mixer tests (sample mixing, shorter-track padding, per-track gain, peak normalization, clipping, stereo, float, compatibility errors)
- Bionic reading tests (fixation lengths, Markdown/HTML output, punctuation and contractions, HTML escaping)
- Base64 to Image tests (raw/data URI/URL-safe/whitespace input, MIME detection, extensions, invalid Base64 and non-image rejection)
- Gitignore generator tests (template combination/order, shared-pattern deduplication, custom patterns/comments, blank output, unknown template errors)
- Aspect ratio tests (GCD simplification, decimal ratio formatting, missing-dimension calculations, validation errors)
- Color mixer tests (weighted RGB blending, boundary weights, hues/formatting, tints/shades, invalid weights)
- WAV tone generator tests (sine/square/triangle/sawtooth output, stereo channels, 8-bit encoding, waveform labels, parameter validation)
- Rail fence cipher tests (encryption/decryption vectors, punctuation/spacing/case preservation, Unicode preservation, invalid rail counts)
- Plist ↔ JSON tests (plist types, entities, comments, data/date mapping, JSON-to-plist round-trips, malformed XML/JSON errors)
- Download time tests (file-size and speed unit conversion, transfer time formatting, calculations, validation errors)
- Image metadata remover tests (EXIF injection and stripping, PNG/JPEG re-encoding, dimensions, invalid inputs/formats/quality)
- WAV volume changer tests (dB gain/attenuation, clipping, stereo, float WAV, invalid gain/files)
- CSV deduplicator tests (duplicate removal, headers/quoting, headerless input, delimiters, ignore-case/trim options, malformed CSV)
- Text redactor tests (emails, URLs with trailing punctuation, IPv4 validation, phone formats, Luhn-valid cards, UUIDs, overlap resolution, generic/masked styles, category toggles)
- Color temperature converter tests (Kelvin-to-RGB endpoints and midpoints, approximate Kelvin round-trips, validation errors)
- INI ↔ JSON tests (comments, dotted sections, quoted/escaped values, type coercion, duplicate keys/sections, JSON serialization round-trips, malformed inputs)
- WAV DC offset tests (per-channel measurement/removal for 8/16-bit PCM and float WAV, stereo offsets, zero-offset preservation, invalid/unsupported files)
- Image duotone tests (weighted luminance mapping, custom shadow/highlight blending, alpha preservation, PNG/JPEG encoding, validation errors)
- Image meme generator tests (outlined top/bottom captions, independent caption placement, color styling, PNG/JPEG encoding, parameter validation)
- WAV waveform visualizer tests (PNG dimensions, style colors, min/max wave rendering, float WAV, invalid sizes/files)
- PBKDF2 key derivation tests (RFC 6070 SHA-1 vectors, SHA-256/SHA-512 vectors, multi-block keys, invalid parameters)
- Fake data generator tests (deterministic seeded output, field selection, JSON/CSV output and escaping, validation)
- Work hours calculator tests (break subtraction, regular/overtime split, pay estimation, overnight shifts, duration formatting, validation)
- JSON5 to JSON tests (comments, unquoted keys, single/double quotes, escapes, hex numbers, trailing commas, line continuations, malformed input)
- CSV filter and sort tests (column filters and operators, numeric/string sorting, projection, case sensitivity, headerless and custom delimiters, validation)
- Color difference calculator tests (sRGB-to-Lab conversion, CIE76, CIEDE2000 Sharma vectors, symmetry, interpretation labels)
- WAV echo tests (feedback echo impulse response, stereo channels, float WAV, zero mix, long delays, validation)
- Image vignette tests (radial blending, tint colors, alpha preservation, radius behavior, PNG/JPEG encoding, validation)
- CRC32 calculator tests (IEEE 802.3 reference vectors, empty input, binary bytes, hex formatting)
- CSV group and aggregate tests (count/sum/average/min/max, non-numeric values, headerless CSV, delimiters, validation)
- Playfair cipher tests (key square construction, Wikipedia and MONARCHY vectors, decryption, filler handling, validation)
- WAV speed changer tests (2x/0.5x interpolation, stereo, float WAV, validation and errors)
- Image posterize tests (channel quantization levels, alpha preservation, PNG/JPEG encoding, validation)
- JSON flatten and unflatten tests (nested objects/arrays, empty containers, custom separators, root values, conflict validation)
- HOTP generator tests (RFC 4226 vectors, 8-digit and SHA-256 codes, invalid counter/digits/secrets)
- Moon phase calculator tests (reference new moon epoch, known 2024 phase dates, illumination, future moon dates)
- Image edge detector tests (Sobel edge response, sketch/outline styles, alpha preservation, uniform images, validation)
- WAV tremolo tests (sine/square modulation, stereo, float WAV, zero depth, validation)
- JSON deep merge tests (recursive object merge, array replace/concat/index strategies, null/type overrides, root arrays, invalid JSON)
- Markdown table formatter tests (column alignment, separator markers, escaped pipes, padded rows, alignment overrides, validation)
- Image hue shift tests (primary/secondary hue rotations, grayscale preservation, alpha preservation, PNG/JPEG encoding, validation)
- WAV noise gate tests (threshold gating, stereo frames, attack/release smoothing, float WAV, validation)
- PPI calculator tests (screen PPI, physical dimensions, print sizes, megapixels, aspect ratios, validation)
- CSV transpose tests (basic transpose, ragged rows, quoted fields, custom delimiters, validation)
- Image threshold tests (luminance cutoff, exact boundary values, inversion, alpha preservation, PNG/JPEG encoding, validation)
- HMAC calculator tests (RFC 4231 SHA-1/256/384/512 vectors, Base64 output, digest lengths, invalid keys)
- JSON Patch tests (add/remove/replace/move/copy/test operations, JSON Pointer escapes, root operations, invalid patches)
- WAV compressor tests (threshold/ratio compression, makeup gain, stereo linking, PCM/float processing, validation)
- Sleep cycle calculator tests (bedtimes/wake times, cycle labels, fall-asleep buffer, validation)
- Cooking measurement converter tests (volume/weight density conversion, unit ratios, formatting, validation)
- Image emboss tests (uniform offset, edge response, alpha preservation, PNG/JPEG encoding, validation)
- WAV noise generator tests (white/pink/brown noise, deterministic seeds, amplitude bounds, bit depths, validation)
- Line ending converter tests (mixed detection, LF/CRLF/CR conversion, idempotence, style labels)
- Fuel economy converter tests (L/100 km, km/L, US/UK mpg, mi/L conversions, formatting, validation)
- Bacon cipher tests (classic and 26-letter encode/decode, J/V folding, separators, invalid codes)
- Image dither tests (threshold, Floyd–Steinberg, Bayer 4×4, inversion, alpha preservation, PNG/JPEG, validation)
- WAV bitcrusher tests (bit quantization, sample hold, stereo, wet/dry mix, float WAV, validation)
- Text wrapper tests (column wrapping, reflow, long-word breaking, line ending normalization, validation)
- Text cleaner tests (trimming, space/tab collapse, blank-line strategies, CRLF/CR normalization)
- APCA contrast tests (reference Lc values, polarity, soft black clamping, guidance bands, validation)
- Julian date tests (Gregorian to JDN/JD/MJD, inverse conversion, round-trips, leap dates, validation)
- Image noise tests (Gaussian and salt-and-pepper modes, deterministic seeds, monochrome/color, alpha, PNG/JPEG, validation)
- WAV ring modulator tests (carrier modulation, stereo, mix, float WAV, validation)
- Shamir secret sharing tests (GF(256) split/combine, threshold subsets, unicode secrets, share parsing, validation)
- Gray code tests (binary/Gray string conversion with leading zeros, integer round-trips, validation)
- Image bloom tests (bright-pixel extraction, box blur spread, screen blend, threshold/radius/intensity, alpha, PNG/JPEG, validation)
- WAV distortion tests (soft/hard clipping, drive, mix, stereo, float WAV, validation)
- Query string/JSON tests (parsing, repeated-key arrays, percent/plus decoding, JSON encoding, round-trips, validation)
- Frequency converter tests (Hz/kHz/MHz/GHz/rpm conversions, period formatting, validation)
- Polybius square tests (coordinate encode/decode, I/J mapping, separators, validation)
- Image chromatic aberration tests (horizontal/vertical RGB offsets, alpha preservation, offset zero, PNG/JPEG, validation)
- WAV chorus tests (modulated delay, dry mix, stereo, float WAV, validation)
- Shell quote tests (POSIX quoting, shell word splitting, quote/backslash escapes, line continuation, validation)
- Braille converter tests (letter/digit/punctuation cells, capital and number signs, letter signs, round-trips, validation)
- Image oil paint tests (Kuwahara quadrant selection, isolated pixel blending, radius zero, alpha preservation, PNG/JPEG, validation)
- WAV stereo widener tests (mid/side width, mono collapse, dry width, float WAV, mono rejection, validation)
- HTML meta tag tests (SEO tags, Open Graph, Twitter cards, attribute escaping, optional field omission)
- CSV merger tests (header union, reordered columns, headerless padding, empty-row filtering, trimming, quoted cells, delimiters, validation)
- Glob pattern tester tests (wildcards, double-star segments, character classes, case sensitivity, escapes, invalid patterns)
- Image swirl tests (center invariance, radial falloff, bilinear sampling, alpha preservation, zero angle/radius, PNG/JPEG, validation)
- WAV limiter tests (ceiling limiting, stereo linking, release recovery, instant release, float WAV, validation)
- Power converter tests (W/kW/MW/GW, mechanical/metric horsepower, BTU/h, ft·lb/s conversions, formatting, validation)
- Random bytes generator tests (injected deterministic randomness, lengths, hex/Base64/URL-safe Base64 formatting, validation)
- JSON Pointer tests (RFC 6901 examples, array indexes, ~0/~1 escapes, nested roots, missing paths, invalid pointers)
- A1Z26 converter tests (letter/number encoding and decoding, separators, leading zeros, ignored characters, validation)
- Image color replacer tests (exact/near match tolerance, RGB distance, alpha preservation, PNG/JPEG, validation)
- WAV flanger tests (delay line, feedback echoes, modulation, stereo, float WAV, validation)
- Torque converter tests (N·m, kN·m, kgf·m, lbf·ft, lbf·in, dyn·cm conversions, formatting, validation)
- Robots.txt generator tests (user agents, allow/disallow normalization, crawl-delay validation, sitemap/host sections)
- Timezone meeting planner tests (timezone offsets/DST, base conversion, participant local times, business-hour flags and boundaries)
- Image channel mixer tests (weighted grayscale, custom weights, clamping, alpha preservation, PNG/JPEG, validation)
- WAV filter tests (low-pass/high-pass DC response, alternating-signal attenuation, stereo, float WAV, cutoff validation)
- CSV join tests (inner/left joins, key matching, reordered columns, duplicate matches, header renaming, quoted cells, delimiters, validation)
- Basic auth header tests (RFC 7617 vectors, UTF-8 credentials, empty password, invalid usernames)
- Image halftone tests (white/black/split/gray dot rendering, alpha preservation, PNG/JPEG encoding, option validation)
- WAV reverb tests (impulse response timing, dry mix copy, stereo isolation, float WAV, parameter and format validation)
- Data rate converter tests (decimal/binary rates, unit round-trips, formatting, validation)
- Markdown to plain text tests (headings, emphasis, links/images, lists/tasks, quotes, tables, fences, escapes, references)
- HTML to JSX tests (attribute camelCasing, inline style objects, event handlers, comments, self-closing tags, SVG, style/script raw content)
- Subtitle converter tests (SRT/WebVTT round-trips, timestamp normalization, headers/notes/styles/settings, markup stripping, malformed input)
- Image invert tests (RGB inversion, alpha preservation/inversion, PNG/JPEG encoding, option validation)
- WAV vocal remover tests (center removal/isolation math, strength blending, stereo duplication, float WAV, validation)
- Data size converter tests (decimal/binary size units, bit/byte conversions, formatting, validation)
- CSS box shadow tests (length formatting, inset ordering, trimming, validation)
- Text summarizer tests (sentence splitting with abbreviations/newlines, frequency scoring and order, stopword fallback, validation)
- Image color balance tests (channel gain shifts, clamping, alpha preservation, PNG/JPEG encoding, validation)
- WAV phaser tests (allpass tail, silence, rate/depth sweep differences, stereo isolation, float WAV, validation)
- Speed converter tests (metric/imperial/nautical/Mach conversions, formatting, validation)
- Sunrise & sunset tests (NOAA solar equations, timezone offsets, polar day/night, exact poles, formatting, validation)
- Color shades tests (50–900 tint/shade scale, RGB/hex inputs, black/white edge cases, invalid colors)
- CSP header tests (directive building, upgrade-insecure-requests, meta tag escaping, invalid names/line breaks)
- Conventional commit tests (types, scopes, body/footer layout, breaking markers, trimming, validation)
- Pressure converter tests (SI/metric/imperial conversions, formatting, validation)
- Secret scanner tests (AWS keys, GitHub/Google/Slack/Stripe/npm/GitLab/SendGrid tokens, JWTs, bearer tokens, private keys, database passwords, generic assignments, masking, line/column offsets, report formatting)
- Markdown link extractor tests (inline links/images, reference links/definitions, autolinks, titles, angle URLs, code-block ignoring, unique URLs)
- WAV vibrato tests (dry copy, zero depth, silence, modulated delay tail, depth differences, stereo isolation, float WAV, validation)
- Crockford Base32 tests (encoding vectors, padding, lowercase/hyphens/aliases, round-trips, invalid characters and padding bits)
- EditorConfig generator tests (root settings, global options, max line length, overrides, trimming, validation)
- .htaccess redirect tests (HTTPS, www/non-www canonicalization, custom redirects, status codes, trimming, validation)
- Image channel extractor tests (R/G/B/alpha extraction, alpha handling, PNG/JPEG encoding, validation)
- Tap Code tests (encoding/decoding vectors, K→C mapping, separator tolerance, invalid input)
- Energy converter tests (joule/calorie/Wh/kWh/BTU/eV/ft·lb conversions, formatting, validation)
- WAV auto pan tests (equal-power LFO panning positions, dry copies, float WAV, stereo requirement, validation)
- Image histogram equalizer tests (LUT mapping, strength blending, constant channels, alpha preservation, PNG/JPEG, validation)
- CSS flexbox generator tests (default and custom CSS output, gap formatting, option validation)
- URL safety analyzer tests (clean URLs, credentials, HTTP, IP hosts, shorteners, punycode, TLD, ports, executables, subdomains, keywords, long URLs, report formatting, malformed input)
- Zodiac sign calculator tests (all cusp boundaries, leap day, sign attributes)
- CSS text shadow tests (length formatting, color trimming, validation)
- Subtitle time shifter tests (SRT/WebVTT shifts, fractional offsets, clamping, dropped cues, CRLF, invalid input)
- IEEE 754 converter tests (single/double encoding vectors, infinities, hex/binary decoding, whitespace/0x input, invalid input)
- OKLCH color converter tests (sRGB→OKLCH reference values, OKLCH→sRGB round-trips, gamut clipping, parsing and validation)
- Angle converter tests (angular unit conversions, negative angles, formatting, validation)
- ASCII table tests (full character set, control display, numeric bases, search by decimal/hex/binary/char/name)
- Image color tint tests (normal/multiply/screen/overlay modes, strength blending, alpha preservation, PNG/JPEG, validation)
- Password policy checker tests (policy rules, common-password blocking, reporting, length validation)
- WAV ping-pong delay tests (alternating stereo echoes, dry copy, zero feedback, float WAV, stereo requirement, validation)
- Temperature converter tests (C/F/K/R conversions, absolute zero, signed formatting, validation)
- CSS grid generator tests (default/custom CSS output, fractional gaps, option validation)
- Text reverser tests (character/word/line reversal, whitespace preservation, CRLF, Unicode, emoji)
- Image curves tests (LUT interpolation, control point parsing/formatting, channel targeting, alpha preservation, PNG/JPEG, validation)
- WAV phase inverter tests (mono/stereo left/right polarity, float WAV, stereo requirement, validation)
- Paper size converter tests (A/B/C/US dimensions, orientation, mm/cm/in/pt/px conversion at DPI, area, formatting, validation)
- CSS filter generator tests (default/custom filter rules, effect ordering, formatting, range validation)
- SRI hash generator tests (SHA-256/384/512 integrity values, text and binary inputs, algorithm validation)
- Image median filter tests (noise removal, alpha preservation, radius 1–2 windows, PNG/JPEG encoding, validation)
- WAV stereo balance tests (center/left/right/half balance, float WAV, stereo requirement, validation)
- Time unit converter tests (ns through years, average month/year factors, signed values, formatting, validation)
- Sitemap generator tests (line parsing, optional metadata, XML escaping, priority formatting, URL/date/frequency validation)
- Base36 encoder/decoder tests (BigInt and byte vectors, leading zeros, case-insensitive decoding, round-trips, invalid input)
- Image Gaussian blur tests (symmetric impulse response, constant-image preservation, alpha preservation, radius limits, PNG/JPEG encoding, validation)
- WAV frequency sweep tests (constant-tone equivalence, linear and logarithmic phase, down sweeps, bit depths/channels, validation)
- Recovery code generator tests (grouped format, unambiguous alphabet, uniqueness, deterministic RNG, separators, option validation)
- CSS keyframes generator tests (default/custom animation output, preset set, transform formatting, option validation)
- Smart quotes converter tests (quotes, apostrophes, dashes, ellipses, option toggles, straightening round-trips)
- Image solarize tests (threshold boundaries, all-inverted/high-threshold cases, alpha preservation, PNG/JPEG, validation)
- WAV reverse reverb tests (dry bypass, pre-echo before transient, forward-reverb comparison, float WAV, validation)
- Flow rate converter tests (m³/s, m³/h, L/s, L/min, L/h, ft³/s, CFM, GPM, GPH conversions, formatting, validation)
- Security headers generator tests (default/custom headers, HSTS preload/disabled, permissions policy, validation)
- Text repeater tests (newline/custom/empty separators, multiline input, count bounds, size guard)
- Image color quantizer tests (palette reduction, alpha preservation, dithering, PNG/JPEG encoding, validation)
- WAV stereo analyzer tests (correlated/inverted/uncorrelated/silent stereo, mid/side RMS, float WAV, validation)
- Density converter tests (kg/m³, g/cm³, g/L, kg/L, lb/ft³, lb/in³ conversions, formatting, validation)
- Docker run generator tests (default/full commands, flags, quoting, ports/volumes/env validation)
- Countdown calculator tests (date/time parsing, future/past/zero durations, weeks/hours/minutes/seconds breakdown, validation)
- CORS header generator tests (default/wildcard/minimal headers, method/header normalization, validation)
- Image channel swap tests (all RGB permutations, alpha preservation, PNG/JPEG encoding, validation)
- Random picker tests (line parsing, deterministic seeded picks, uniqueness, duplicates, validation)
- Utility unit tests (YAML, SVG optimizer, EXIF parser, CSV ↔ JSON, line sorter, JSON model generator, image effects, favicon generator, XML formatter, number base converter, image collage, image blur/pixelate, file checksum, Markdown to HTML, SQL formatter, color vision simulator, find & replace, XML ↔ JSON, image watermark, Base32, TOTP, TOML ↔ JSON, CSS formatter, image compare, barcode generator, data extractor, text cipher, image frame, HTML formatter, JSONPath, JSON Schema, Base58, Markdown table, image ASCII art, date calculator, JSON diff, JWT builder, image placeholder, Markdown TOC, word frequency, URL codec, IPv4 subnet calculator, HTML to Markdown, image palette, PDF text-page removal, JSON Lines, string escaper, image stitcher, passphrase generator, Markdown to PDF, Base85/Ascii85/Z85, HTTP status codes, cron builder, image histograms, JSON Schema inference, Punycode/IDN conversion, slug generation, SSH public key parsing/fingerprints, CSV-to-SQL conversion, Markdown linting, Quoted-Printable encoding/decoding, CSS color name matching, unit conversions, Roman numerals, text chunking, MIME type lookup, number-to-words, age calculations, Base62, ULID generation/inspection, image levels, Markdown table parsing, data URIs, semantic version parsing/comparison, cURL parsing/code generation, image sharpening, ISO week calculations, Vigenère cipher, annotation export)

---

## 🔐 Offline-First

- No network calls in any tool logic
- All processing is pure Dart or on-device platform code
- No external APIs or CDNs required at runtime
- Settings and history stored locally on device
