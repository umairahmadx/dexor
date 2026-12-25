# Dexor

[![CI](https://github.com/umairahmadx/dexor/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/umairahmadx/dexor/actions/workflows/ci.yml)
[![Flutter](https://img.shields.io/badge/Flutter-3.38%2B-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Desktop%20%7C%20Web-1f6feb)](#platform-support)
[![Offline](https://img.shields.io/badge/processing-100%25%20offline-success)](#privacy--offline-first)
[![License: MIT](https://img.shields.io/badge/license-MIT-yellow.svg)](LICENSE)

> **Dexor** is an offline-first, 100% local-processing developer utility suite for
> Android, iOS, desktop, and web. It bundles **662 practical tools** for developers,
> designers, and everyday file tasks in one fast, privacy-friendly Flutter app.

No accounts. No telemetry. No network calls. Everything you type, open, or process
stays on your device.

## Table of Contents

- [Why Dexor](#why-dexor)
- [Features](#features)
- [Tool Catalog](#tool-catalog)
- [Platform Support](#platform-support)
- [Getting Started](#getting-started)
- [Building Releases](#building-releases)
- [Testing & Quality](#testing--quality)
- [Project Structure](#project-structure)
- [Privacy & Offline First](#privacy--offline-first)
- [Contributing](#contributing)
- [License](#license)

## Why Dexor

- **One toolbox, 662 utilities** — developer tools, text utilities, encoding
  converters, image editors, a full PDF toolkit, security helpers, color tools,
  and date/time calculators.
- **Local by design** — files and text are processed on-device. There are no
  external APIs, analytics, or runtime network dependencies.
- **Fast, keyboard-friendly UI** — command palette (**Ctrl/Cmd + K**), favorites,
  recent tools, responsive desktop sidebar/mobile drawer, and resizable split panes.
- **Personalizable** — persistent theme mode, accent color, compact density, font
  scale, editor line numbers, word wrap, and editor font size.
- **Cross-platform Flutter app** — Android, iOS, web, Windows, macOS, and Linux
  project targets with Material 3 theming.

## Features

- **Command palette** — search tools by name, description, category, or tag.
- **Favorites & history** — star tools from the dashboard or palette; recent tools
  are recorded automatically.
- **Persistent settings** — settings are saved locally to
  `dexor_settings.json` in the app support directory, with JSON export/import.
- **Editor experience** — line-number gutter, word wrap, configurable font size,
  copy buttons, and status bars across tool screens.
- **File workflows** — pick, preview, save, share, and open results using native
  platform integrations.
- **Audio toolkit** — cut, merge, split, loop, tag, and inspect MP3 files; edit
  ID3 metadata and cover art; trim, split, reverse, loop, inspect, normalize,
  fade, resample, mix, adjust volume, generate test tones, convert channels/formats, trim silence, and merge WAV recordings offline.
- **Offline privacy** — no network permissions or remote requests are required by
  any utility.

## Tool Catalog

Dexor currently ships **662 tools across 10 categories**.

### Dev Tools (138)

| Tool | What it does |
| --- | --- |
| JSON Formatter | Format, minify, validate, sort keys, and count UTF-8 bytes/lines. |
| XML Formatter | Format, minify, and validate XML with indentation and balanced-tag checks. |
| SQL Formatter | Format and minify SQL queries with keyword casing, clause layout, CTEs, joins, strings, and comments. |
| CSS Formatter | Format or minify CSS with selector normalization, comment handling, and validation. |
| HTML Formatter | Format or minify HTML with indentation, attribute cleanup, inline spacing preservation, raw blocks, and validation. |
| XML ↔ JSON | Convert XML to JSON and JSON/XML back with attributes, repeated elements, mixed text, comments, CDATA, and pretty printing. |
| TOML ↔ JSON | Convert TOML configuration (tables, arrays of tables, inline tables, dotted keys) to JSON and back. |
| JSONPath Tester | Query JSON with properties, indexes, slices, wildcards, unions, recursive descent, and comparison filters. |
| JSON Schema Validator | Validate JSON instances against draft-07 style schemas with types, refs, combinators, conditions, and detailed error paths. |
| JSON Schema Generator | Infer a draft-07 JSON Schema with nested properties, required keys, array item schemas, and detected string formats from a JSON sample. |
| CSV to SQL Generator | Convert CSV rows into quoted SQL INSERT statements with delimiter, batching, header, NULL, and numeric-inference options. |
| JSON Diff | Compare two JSON documents structurally with path-based added, removed, and changed values. |
| JSON Lines Converter | Convert JSON arrays to newline-delimited JSON (NDJSON) and back with line-numbered validation. |
| Base64 Encoder/Decoder | Encode/decode text and files, URL-safe mode, binary preview, save output. |
| URL Parser | Inspect scheme, host, port, path segments, query parameters, and fragments. |
| URL Encoder/Decoder | Percent-encode and decode URL components, query/form values, and full URIs. |
| IPv4 Subnet Calculator | Compute network/broadcast addresses, masks, usable host ranges, classes, and scopes from CIDR. |
| IPv6 Subnet Calculator | Inspect IPv6 addresses and compute prefix networks, masks, address ranges, counts, types, reverse DNS, and IPv4-mapped forms. |
| Chmod Calculator | Convert between octal chmod modes, symbolic rwx permissions (including setuid/setgid/sticky bits), ls-style strings, and chmod commands. |
| Gitignore Generator | Combine project templates (Flutter, Node, Python, Java, Android, Go, Rust, and more) with custom patterns into a deduplicated `.gitignore`. |
| HTML Entities | Escape/unescape named and numeric entities with optional non-ASCII encoding. |
| String Escaper | Escape and unescape strings for JSON, JavaScript, SQL, XML, and CSV contexts. |
| Regex Tester | Live matches, flags, capture groups/offsets, and `$1`/`$&`/`$$` replacement preview. |
| JWT Decoder | Decode header/payload, inspect claims, and verify HS256/384/512 signatures. |
| JWT Builder | Create and sign HS256/384/512 JSON Web Tokens with custom payloads and headers. |
| Diff Viewer | Line-based diff with ignore-whitespace/case and swap sides. |
| YAML ↔ JSON | Convert between YAML and JSON with mappings, sequences, flow values, and block scalars. |
| YAML Formatter | Validate YAML and format it with consistent 2-space indentation and optional recursive key sorting. |
| GraphQL Formatter | Format and minify GraphQL queries, mutations, fragments, aliases, directives, and input objects. |
| Plist ↔ JSON | Convert Apple XML property lists (plists) to JSON and JSON back to plist XML with typed values and pretty output. |
| CSV ↔ JSON | Convert CSV tables to JSON and JSON arrays to CSV with delimiter, header, type detection, and quoting controls. |
| JSON to Models | Generate nested TypeScript interfaces or Dart data classes with `fromJson`/`toJson` from JSON samples. |
| UUID Generator | Generate v1, v4, and v7 UUIDs in bulk with formatting options. |
| ULID Generator | Generate sortable 26-character ULIDs and inspect their timestamp and randomness. |
| Semantic Version Tool | Parse, validate, compare, and bump semver versions with prerelease and build metadata. |
| cURL to Code Converter | Convert cURL commands into JavaScript fetch, Python requests, Dart http, or Go net/http code. |
| .env ↔ JSON | Convert dotenv configuration files to/from JSON with comments, export prefixes, quoting, escapes, and multiline values. |
| SQL INSERT Extractor | Extract rows from SQL INSERT statements into CSV or JSON with quoted values, escaped strings, NULLs, numbers, booleans, and multi-table selection. |
| NanoID Generator | Generate compact URL-friendly IDs with configurable size, count, alphabet presets, or a custom alphabet. |
| HTTP Header Parser | Parse raw HTTP requests, responses, or header blocks into structured JSON with headers, cookies, and query parameters. |
| User-Agent Parser | Detect browser, engine, operating system, device type, vendor/model, and bot clients from User-Agent strings. |
| HTTP Status Codes | Searchable offline reference of 1xx–5xx HTTP status codes with descriptions and class filters. |
| MIME Type Lookup | Search 90+ common MIME types by media type, file extension, or description. |
| INI ↔ JSON | Convert INI configuration files to JSON objects and back, with comments, dotted sections, quoted values, and typed values. |
| JSON5 to JSON | Convert JSON5 configs with comments, unquoted keys, single quotes, trailing commas, and hex numbers into strict JSON. |
| CRC32 Calculator | Compute IEEE 802.3 CRC-32 checksums for UTF-8 text or hex bytes with hex, decimal, little-endian, and byte-count output. |
| JSON Flatten & Unflatten | Flatten nested JSON into separator-delimited path keys and rebuild nested objects and arrays back. |
| JSON Deep Merge | Deep-merge two JSON documents with recursive object merging and replace, concatenate, or index-merge array strategies. |
| JSON Patch Applier | Apply RFC 6902 JSON Patch operations (add, remove, replace, move, copy, test) to JSON documents with JSON Pointer paths. |
| Line Ending Converter | Detect mixed LF, CRLF, and CR line endings and normalise text to one consistent style. |
| Query String ↔ JSON | Convert URL query strings and JSON objects in both directions with repeated-key arrays and percent encoding. |
| Shell Quote Converter | Quote POSIX shell arguments safely or split shell-like command text with quote and backslash handling. |
| HTML Meta Tag Generator | Generate HTML SEO meta tags, Open Graph tags, and Twitter card tags with attribute escaping. |
| Glob Pattern Tester | Test glob patterns with `*`, `**`, `?`, and character classes against a list of paths. |
| JSON Pointer Evaluator | Resolve RFC 6901 JSON Pointer paths with object keys, array indexes, and `~0`/`~1` escapes. |
| Robots.txt Generator | Build robots.txt files with user-agent rules, allow/disallow paths, crawl-delay, sitemap, and host directives. |
| HTML to JSX Converter | Convert HTML markup to JSX with camelCase attributes, inline style objects, event handlers, and comments. |
| CSS Box Shadow Generator | Build CSS box-shadow values with live preview, inset, blur, spread, and color controls. |
| Conventional Commit Builder | Format Conventional Commits messages with scope, body, footers, and breaking-change markers. |
| EditorConfig Generator | Build .editorconfig files with root settings, indentation, charset, and per-file overrides. |
| .htaccess Redirect Generator | Generate Apache .htaccess HTTPS, canonical-host, and custom redirect rules. |
| CSS Flexbox Generator | Generate flexbox container CSS with direction, alignment, wrap, and gap controls. |
| CSS Text Shadow Generator | Build CSS text-shadow values with live preview, offsets, blur, and color controls. |
| ASCII Table | Browse all 128 ASCII characters with decimal, hex, octal, binary, HTML entity, and name lookup. |
| CSS Grid Generator | Generate CSS grid container rules with columns, alignment, auto-flow, and gap controls. |
| CSS Filter Generator | Generate CSS filter rules with blur, brightness, contrast, hue rotation, color effects, and opacity controls. |
| Sitemap Generator | Generate sitemap.xml documents from URL lists with optional lastmod, changefreq, and priority metadata. |
| CSS Keyframes Generator | Build CSS animation rules and @keyframes blocks with transforms, opacity, timing, and looping controls. |
| Docker Run Generator | Build copy-ready docker run commands with ports, volumes, environment variables, restart policies, and flags. |
| Nginx Config Generator | Generate reverse-proxy nginx server blocks with upstream settings, WebSocket headers, and optional HTTPS redirect. |
| Gitattributes Generator | Generate .gitattributes files with line-ending rules, binary markers, Git LFS patterns, and GitHub linguist hints. |
| Systemd Service Generator | Generate systemd .service unit files with exec commands, environment variables, restart policies, and install targets. |
| SSH Config Generator | Generate ~/.ssh/config host blocks with identity files, ports, keep-alive, agent forwarding, and extra directives. |
| Dockerignore Generator | Generate .dockerignore files with version-control, dependency, cache, build, IDE, Docker, and custom patterns. |
| Dockerfile Generator | Generate Dockerfiles with base image, dependency install layer, source copy, exposed port, user, and exec-form CMD. |
| GitHub Badge Generator | Generate shields.io badge URLs, Markdown, and HTML snippets with label, message, color, style, logo, and link controls. |
| Docker Compose Generator | Generate Docker Compose v2 service definitions with image, container name, ports, volumes, environment variables, and restart policy. |
| Makefile Generator | Generate Makefiles with .PHONY targets and tab-indented install, build, test, lint, and clean recipes. |
| Git Config Generator | Generate a .gitconfig with identity, default branch, pull strategy, editor, colors, and aliases. |
| Database Connection URI Builder | Build PostgreSQL, MySQL, or SQLite connection URIs with encoded credentials and SSL modes. |
| Git Hook Generator | Generate POSIX shell Git hook scripts that run commands in order and stop on failure. |
| Comment Stripper | Strip C-style, hash, SQL, or HTML comments while preserving string literals. |
| Systemd Timer Generator | Generate systemd .timer units with OnCalendar schedules, persistence, delay, and target service. |
| Kubernetes Manifest Generator | Generate Kubernetes Deployment and ClusterIP Service YAML with ports, replicas, env vars, and namespace. |
| License Generator | Generate standard MIT, BSD 3-Clause, or ISC license text with holder and year. |
| Conventional Commit Validator | Validate Conventional Commits messages and parse type, scope, breaking changes, and footers. |
| SQL SELECT Generator | Build SQL SELECT queries with column aliases, typed WHERE conditions, ordering, DISTINCT, and LIMIT. |
| Changelog Generator | Build a Markdown changelog from conventional commit lines grouped by type with breaking-change sections. |
| package.json Generator | Generate a valid npm package.json with metadata, module type, keywords, scripts, and dependencies. |
| tsconfig.json Generator | Generate a TypeScript tsconfig.json with compiler target, module, JSX, strictness, and include/exclude globs. |
| Mermaid Flowchart Generator | Turn simple connection lines into Mermaid flowchart markup with labels, shapes, and direction. |
| Kubernetes Secret Generator | Generate a Kubernetes v1 Secret manifest with base64-encoded data entries and metadata. |
| SQL CREATE TABLE Generator | Infer SQL column types from JSON objects and generate a quoted CREATE TABLE statement. |
| JSON to Go Struct | Generate Go structs from JSON objects with nested types, merged array fields, and json tags. |
| CSV to XML Converter | Convert CSV, TSV, or delimited rows into readable XML elements with configurable names and escaping. |
| OpenAPI Endpoint Extractor | Extract paths, HTTP methods, summaries, operation IDs, and tags from OpenAPI/Swagger JSON. |
| Dockerfile Linter | Lint Dockerfiles for unpinned base images, ADD usage, root users, risky apt commands, duplicate CMD/ENTRYPOINT, and hardcoded secrets. |
| MAC Address Toolkit | Normalize MAC addresses, inspect multicast/local bits, and derive EUI-64 and IPv6 link-local addresses. |
| Shell Script Linter | Lint shell scripts for missing shebangs, unsafe rm commands, remote pipe-to-shell, sudo, eval, chmod 777, and bashisms. |
| JSON to Rust Struct | Generate Rust structs with serde derives from JSON objects or arrays. |
| JSON to Python Dataclass | Generate Python dataclasses from JSON objects or arrays with nested types and Optional fields. |
| OpenAPI Markdown Docs | Generate readable Markdown API documentation from OpenAPI 3 or Swagger 2 JSON definitions. |
| JSON to Kotlin Data Class | Generate Kotlin data classes from JSON objects or arrays with nested types, nullability, and SerialName mappings. |
| OpenAPI to cURL | Generate cURL commands from OpenAPI 3 or Swagger 2 docs with parameters and JSON request bodies. |
| JSON to C# Class | Generate C# sealed record classes from JSON objects or arrays with nested types, lists, and JsonPropertyName mappings. |
| JSON to Java Record | Generate Java 17 record classes from JSON objects or arrays with nested types, lists, and Jackson JsonProperty mappings. |
| JSON to SQL INSERT | Generate a SQL INSERT statement from JSON objects or arrays with unioned columns, nested flattening, escaping, and identifier quoting. |
| OpenAPI to TypeScript Types | Generate TypeScript interfaces and type aliases from OpenAPI 3 component schemas or Swagger 2 definitions. |
| Regex Explainer | Break a regular expression into tokens with plain-English explanations for anchors, classes, groups, quantifiers, and escapes. |
| JSON Schema to TypeScript | Generate TypeScript interfaces and type aliases from JSON Schema documents, resolving local `$defs` and `definitions` references. |
| UUID Inspector | Decode UUID version, variant, embedded timestamp, node, and clock sequence fields from canonical, compact, braced, or URN input. |
| CIDR Merge Calculator | Merge overlapping and adjacent IPv4 networks into minimal CIDR blocks with host-bit normalization, address totals, and overlap savings. |
| Protobuf Wire Decoder | Decode schema-less Protocol Buffers wire bytes from hex into field numbers, varints, fixed values, strings, and nested messages. |
| JSON to Zod Schema | Generate a Zod schema from a JSON sample with inferred types, nested objects, arrays, optional fields, and string formats. |
| GraphQL to TypeScript Types | Generate TypeScript interfaces and type aliases from GraphQL SDL definitions including enums, inputs, interfaces, unions, and scalars. |
| JSON Schema to Zod | Generate Zod schemas from JSON Schema documents with constraints, formats, unions, objects, arrays, and local definitions. |
| Java Properties ↔ JSON | Convert Java .properties files to JSON and JSON objects back to properties with escapes, continuations, comments, and nested keys. |
| CSS Clamp Generator | Generate responsive CSS clamp() font-size rules that scale linearly between minimum and maximum sizes across a viewport range. |
| JSON to Swift Codable | Generate Swift Codable structs from JSON objects or arrays with nested types, lists, optionals, and CodingKeys mappings. |
| JSON to PHP Class | Generate typed PHP 8 data-transfer classes with constructors from JSON sample data. |
| JSON to GraphQL Schema | Generate GraphQL SDL object types from JSON sample data with nested types, lists, nullables, and a JSON scalar. |
| JSON to C++ Struct | Generate C++17 structs with nested types, vectors, optionals, and includes from JSON sample data. |
| JSON to Ruby Class | Generate Ruby classes with attr_accessor fields, nested types, and keyword initializers from JSON sample data. |
| Snowflake ID Generator & Decoder | Generate and decode Twitter-style 64-bit Snowflake IDs with timestamp, datacenter, worker, and sequence fields. |
| TOML Formatter | Format TOML configuration with normalized key/value spacing, inline comma spacing, and preserved comments and tables. |
| TAR Archive Inspector | Inspect TAR archives from Base64 with entry names, types, sizes, modes, owners, timestamps, links, PAX headers, and GNU long names. |
| ZIP Archive Inspector | Inspect ZIP archives from Base64: EOCD comments, central directory entries, methods, CRCs, timestamps, extra fields, and ZIP64. |
| ELF Binary Inspector | Inspect ELF32/ELF64 files from Base64: headers, program headers, sections, flags, and symbol tables. |
| PE Executable Inspector | Inspect Windows PE32/PE32+ executables from Base64: COFF headers, optional header, data directories, and sections. |
| Java Class File Inspector | Inspect JVM .class files from Base64: constant pool, access flags, interfaces, fields, methods, bytecode metadata, and attributes. |
| SQLite Database Inspector | Inspect SQLite files from Base64: header metadata, page types, WAL and freelist fields, and schema records with overflow payloads. |
| Mach-O Binary Inspector | Inspect thin Mach-O 32/64-bit binaries from Base64: load commands, segments, sections, dylibs, UUID, entry point, and symbols. |
| WebAssembly Module Inspector | Inspect .wasm modules from Base64: section order, type signatures, imports, exports, memories, globals, code, data, and custom sections. |
| DEX File Inspector | Inspect Android DEX files from Base64: header checksum/signature, identifier tables, class definitions, class data, code metadata, and map list. |
| AXML Binary XML Inspector | Inspect Android binary XML (AXML) from Base64: string pool, resource IDs, namespaces, element tree, typed attributes, line numbers, and chunks. |
| OLE2 Compound File Inspector | Inspect OLE2 / Compound File Binary containers from Base64: header, DIFAT/FAT, directory tree, MiniFAT, streams, chains, CLSIDs, and timestamps. |
| Binary Plist Inspector | Inspect Apple binary property lists (bplist00) from Base64: trailer, offset table, object references, and decoded values as JSON. |
| PCAP Capture Inspector | Inspect classic libpcap captures from Base64: header, packet timestamps, link layers, IPv4/IPv6, TCP/UDP/ARP, and DNS summaries. |

### Text / Data (100)

| Tool | What it does |
| --- | --- |
| String Hasher | MD5, SHA-1/224/256/384/512, HMAC, and digest comparison. |
| Token Generator | Secure random tokens with character-set controls and entropy estimate. |
| Lorem Ipsum | Configurable placeholder paragraphs/sentences with optional Lorem opening. |
| Markdown Preview | Local preview with headings, lists, tables, task lists, links, code, and inline formatting. |
| Text Diff | Word- or character-level diff with whitespace/case options. |
| Word Counter | Words, characters, lines, sentences, paragraphs, UTF-8 bytes, and reading time. |
| Case Converter | 12 casing styles including camel, Pascal, snake, kebab, constant, and toggle. |
| Unicode Inspector | Grapheme-cluster breakdown with code points, UTF-8/UTF-16 details. |
| Line Sorter | Sort, deduplicate, trim, remove empty lines, reverse, numeric-aware sort, and number lines. |
| Markdown to HTML | Convert Markdown blocks, lists, tables, blockquotes, code fences, and inline formatting into safe HTML fragments or standalone documents. |
| HTML to Markdown | Convert HTML headings, paragraphs, links, lists, tables, blockquotes, and code blocks into clean Markdown. |
| Find & Replace | Replace literal or regex matches with case-sensitive, whole-word, and `$1`/`$&`/`$$` regex replacement support. |
| Data Extractor | Extract unique emails, URLs, domains, IPv4 addresses, UUIDs, and hex colors from text with one-click copy. |
| Markdown Table Generator | Convert CSV, TSV, or semicolon-delimited rows into aligned Markdown tables with escaping and alignment options. |
| Markdown Table to CSV | Parse Markdown tables into CSV, TSV, or semicolon-delimited text with escaped pipes, code spans, and alignments. |
| HTML Table ↔ CSV | Convert HTML tables to CSV/TSV or generate a clean HTML table from CSV rows. |
| HTML Table ↔ JSON | Convert HTML tables into JSON arrays of row objects, or render JSON arrays of objects as HTML tables. |
| Subtitle Merger | Merge two SRT or WebVTT subtitle tracks with an optional offset for the second track. |
| Text Banner Generator | Render uppercase text as a 5×7 block-character banner with adjustable scale and fill characters. |
| Unified Diff Applier | Apply a unified diff patch to original text with context validation and change statistics. |
| CSV Validator | Validate CSV structure, quoted fields, headers, and inconsistent row column counts. |
| HTML to Plain Text | Strip HTML tags, scripts, styles, and entities into clean readable plain text. |
| Markdown to LaTeX | Convert Markdown headings, emphasis, code, links, lists, quotes, and tables into LaTeX source. |
| CSV to Markdown Table | Convert CSV or delimited rows into GitHub-flavored Markdown tables with quoted fields, escaping, and alignment. |
| Markdown to BBCode | Convert Markdown headings, emphasis, code, links, lists, quotes, and tables into forum-friendly BBCode. |
| Subtitle Cue Splitter | Split long SRT or WebVTT cues by maximum characters and duration, dividing timing proportionally and renumbering. |
| CSV to YAML Converter | Convert CSV or delimited rows into YAML mappings with safe quoting and optional number, boolean, and null inference. |
| Markdown to AsciiDoc | Convert Markdown headings, emphasis, code, links, lists, quotes, and tables into AsciiDoc markup. |
| YAML to CSV Converter | Convert YAML mappings or lists of mappings into CSV rows with unioned columns, quoting, and delimiter options. |
| YAML ↔ TOML | Convert YAML configuration mappings to TOML and TOML tables/arrays of tables back to YAML. |
| Mojibake Fixer | Repair UTF-8 text decoded as Windows-1252 or ISO-8859-1, including repeated encoding damage and BOM stripping. |
| Git Conflict Resolver | Resolve Git conflict markers with ours, theirs, both, or reverse-both strategies, including diff3 base sections. |
| Markdown to reStructuredText | Convert Markdown headings, emphasis, code, links, images, lists, quotes, and tables into reStructuredText. |
| CSV Profiler | Profile CSV tables with column type detection, empty/unique counts, most common values, numeric summaries, and text length stats. |
| CSV Deduplicator | Remove duplicate CSV rows while keeping the first occurrence, with optional case-insensitive and whitespace-trimming comparison. |
| Text Readability Analyzer | Measure word/syllable counts, reading time, Flesch, Flesch-Kincaid, Gunning Fog, SMOG, ARI, Coleman-Liau, and difficulty. |
| Bionic Reading Converter | Bold the leading letters of words to produce bionic reading output in Markdown or HTML. |
| NATO Phonetic Converter | Spell letters and digits with NATO phonetic words and word separators. |
| Markdown TOC Generator | Generate nested GitHub-style table of contents links from Markdown headings with duplicate-safe slugs. |
| Word Frequency Analyzer | Count top words, percentages, and unique coverage with stop-word, case, length, and limit controls. |
| Slug Generator | Convert titles and text into URL-friendly slugs with transliteration, separators, case, Unicode, and max-length controls. |
| Markdown Lint | Check Markdown for heading jumps, spacing, trailing whitespace, tabs, duplicate blank lines, code fences, line length, and newline endings. |
| Text Chunker | Split long text into numbered chunks by characters, words, or lines with configurable size and overlap. |
| Text Redactor | Redact emails, URLs, IPv4 addresses, phone numbers, Luhn-valid credit cards, and UUIDs with labeled, generic, or asterisk-masked placeholders. |
| Fake Data Generator | Generate deterministic fake names, emails, phones, addresses, companies, usernames, websites, and UUIDs as JSON or CSV. |
| CSV Filter & Sort | Filter CSV rows by column, sort by one or more columns, and keep selected columns with custom delimiters. |
| CSV Group & Aggregate | Group CSV rows by a column and compute count, sum, average, minimum, or maximum values. |
| Markdown Table Formatter | Reformats GitHub-flavored Markdown tables with aligned padded columns and preserved or overridden alignment. |
| CSV Transpose | Swap CSV rows and columns, padding ragged rows while preserving quoted fields and custom delimiters. |
| Text Wrapper | Wrap text to a fixed column width with paragraph reflow and long-word breaking options. |
| Text Cleaner | Trim lines, collapse repeated spaces/tabs, collapse blank lines, and remove empty lines. |
| CSV Merger | Merge two CSV tables vertically, matching columns by unioned headers or concatenating and padding headerless rows. |
| CSV Join | Join two CSV tables horizontally on a key column with inner or left joins. |
| Markdown to Plain Text | Strip Markdown headings, emphasis, links, lists, tables, and code fences into readable plain text. |
| Subtitle Converter | Convert subtitles between SubRip (SRT) and WebVTT formats with timestamp normalization. |
| Text Summarizer | Extract a frequency-based summary of the most important sentences from text. |
| Markdown Link Extractor | Extract inline links, images, reference links, definitions, and autolinks from Markdown. |
| Text Reverser | Reverse text characters, word order, or lines while preserving whitespace. |
| Smart Quotes Converter | Convert straight quotes, dashes, and ellipses to smart typography or back to ASCII. |
| Text Repeater | Repeat text a chosen number of times with newline, space, comma, semicolon, pipe, or no separator. |
| Random Picker | Pick random unique items from a newline-separated list. |
| Text Aligner | Align text lines left, right, or center to a fixed width with a custom fill character. |
| Text Line Numberer | Prefix lines with sequential numbers using configurable start, step, padding, separator, and blank-line skipping. |
| Unicode Text Styler | Transform text into Unicode bold, italic, script, fraktur, circled, fullwidth, and other styled variants. |
| Text Truncator | Shorten text or individual lines to a maximum length with a custom suffix and optional word-boundary trimming. |
| Number Extractor | Extract signed integers and decimals from text with deduplication, sorting, and summary statistics. |
| Text Similarity Calculator | Compare two texts with Levenshtein edit distance and a normalized similarity percentage. |
| Character Frequency Analyzer | Count character frequencies, percentages, and letter/digit/whitespace/symbol totals in text. |
| Whitespace Visualizer | Reveal spaces, tabs, and line endings as visible symbols with configurable display toggles. |
| Markdown Escaper | Escape Markdown punctuation with backslashes or remove existing escapes so text renders literally. |
| Line Range Extractor | Extract or remove 1-based line ranges with step selection and optional line numbering. |
| Filename Sanitizer | Sanitize filenames and paths into safe portable names with replacements and length limits. |
| Unified Diff Generator | Generate standard line-based unified diffs with hunk headers and configurable context lines. |
| Template Renderer | Fill {{placeholder}} tokens in templates from KEY=value variables with strict missing-variable mode. |
| Line Length Checker | Find lines exceeding a visual character width with tab-stop support and length statistics. |
| Sentence Splitter | Split prose into one sentence per line while respecting abbreviations, decimals, and quotes. |
| Duplicate Word Finder | Find consecutive repeated words with line and column positions and optional case folding. |
| Leet Speak Translator | Translate text into leetspeak at light, heavy, or extreme levels and decode common leet symbols. |
| Zalgo Text Generator | Add reproducible stacked combining marks for glitch-style zalgo text with layer toggles and intensity. |
| Anagram Finder | Group words that use exactly the same letters, with optional case folding and minimum length. |
| Text Shuffler | Deterministically shuffle lines, words, or characters with a shareable seed. |
| vCard Generator | Create a vCard 3.0 contact card with name, organization, phone, email, website, address, and notes. |
| CSV Delimiter Converter | Detect or choose a CSV delimiter and convert delimited text between comma, tab, semicolon, and pipe with RFC 4180 quoting. |
| Markdown to Org Mode | Convert Markdown headings, inline markup, code, lists, quotes, images, and tables into Emacs Org mode markup. |
| Markdown to MediaWiki | Convert Markdown headings, emphasis, code, links, images, lists, quotes, and tables into MediaWiki wikitext. |
| Subtitle to Plain Text | Extract clean plain transcript text from SRT and WebVTT subtitles, stripping timings, cue numbers, tags, and entities. |
| Markdown to Typst | Convert Markdown headings, emphasis, code, links, images, lists, quotes, and tables into Typst markup. |
| Org Mode to Markdown | Convert Emacs Org mode headings, emphasis, links, lists, source blocks, quotes, and tables into Markdown. |
| AsciiDoc to Markdown | Convert AsciiDoc headings, inline markup, links, lists, tables, quotes, images, and delimited blocks into Markdown. |
| reStructuredText to Markdown | Convert reStructuredText headings, inline markup, links, images, lists, tables, quotes, and directives into Markdown. |
| Markdown ↔ Jira Wiki | Convert Markdown headings, emphasis, code, links, images, lists, quotes, tables, and fenced blocks to Jira wiki markup and back. |
| BBCode to Markdown | Convert BBCode bold, italic, underline, code, links, images, quotes, lists, and colors into Markdown. |
| LaTeX to Markdown | Convert LaTeX headings, inline markup, links, images, lists, quotes, tables, and code blocks into Markdown. |
| XML ↔ YAML Converter | Convert XML documents to YAML or YAML configuration to XML with configurable attribute prefix, text key, and root name. |
| RSS ↔ Atom Converter | Convert RSS 2.0 feeds to Atom 1.0 or Atom feeds back to RSS 2.0 with entries, dates, authors, categories, and enclosures. |
| ASS ↔ SRT Subtitle Converter | Convert ASS/SSA subtitle dialogue events to SRT or turn SRT cues into an ASS v4.00+ script with basic styling. |
| Markdown Front Matter Converter | Parse YAML, TOML, or JSON front matter from Markdown and convert it between YAML, TOML, and JSON, or strip it while preserving the body. |
| MIME Email Parser | Parse raw .eml/MIME messages: unfolded headers, encoded words, multipart trees, transfer decoding, bodies, and attachments. |
| MBOX Mailbox Analyzer | Analyze Unix mbox mailboxes: split From_ envelopes, unescape mboxrd lines, parse MIME messages and attachments, and report warnings. |

### Image (99)

| Tool | What it does |
| --- | --- |
| Image Resizer | Resize with aspect-ratio control, max dimensions, quality, and target size. |
| SVG Optimizer | Strip comments/metadata, shorten colors, round numbers, and minify whitespace. |
| Color Picker | Hex/RGB/HSL conversion, RGB sliders, and image palette sampling. |
| Image Converter | Convert between JPG, PNG, WebP, BMP, GIF, TIFF, and ICO; HEIC input support. |
| EXIF Viewer | Inspect JPEG/PNG metadata, GPS/orientation details, and strip metadata. |
| QR Generator | Custom QR codes with size/colors, save/share, and built-in scanner. |
| Image Compressor | Quality, output format, target size, and preview-size estimates. |
| Background Remover | ML Kit selfie segmentation with transparent PNG or solid-color backgrounds. |
| Image Rotator | Rotate arbitrary angles, 90°/180° presets, and horizontal/vertical flips. |
| OCR | On-device ML Kit text recognition with copy and text-file sharing. |
| Social Media Resizer | Presets for Instagram, Facebook, X, YouTube, LinkedIn, WhatsApp, Pinterest, TikTok. |
| Batch Processor | Resize/compress/convert multiple images with progress and result reporting. |
| Image Cropper | Interactive cropping with preset aspect ratios. |
| Image Splitter | Grid tiles, Instagram 3×3, and custom pixel cuts. |
| Passport Photo Maker | Print-ready photo sheets for standard passport/visa sizes. |
| Transparent PNG Maker | Remove a selected background color with tolerance and feathering. |
| Image Effects | Apply grayscale, sepia, invert, warm/cool presets with brightness, contrast, and saturation sliders. |
| Favicon Generator | Generate `favicon.ico`, standard PNG icon sizes (16–512 px), and `site.webmanifest` in a ZIP. |
| Image Collage | Combine multiple images into a configurable grid collage with spacing, background color, and JPG/PNG output. |
| Image Blur & Pixelate | Pixelate or box-blur images for quick privacy redaction. |
| Color Vision Simulator | Simulate protanopia, deuteranopia, tritanopia, and achromatopsia on images. |
| Image Watermark | Add positioned, sized, colored, semi-transparent text watermarks to JPG/PNG images. |
| Image Compare | Compare two images pixel-by-pixel with a configurable threshold and highlighted difference image. |
| Barcode Generator | Generate Code 39 and EAN-13 barcodes as downloadable PNG images. |
| Image Border & Corners | Add solid-color borders and rounded corners to images with hex color control and PNG/JPG output. |
| Image ASCII Art | Convert images to customizable ASCII art with width, character set, inversion, copy, and text export. |
| Image Placeholder | Generate solid-color placeholder images with custom dimensions, colors, and labels in PNG/JPG. |
| Image Palette Extractor | Extract dominant image colors with pixel percentages and CSS/JSON/CSV export. |
| Image Stitcher | Combine multiple images vertically or horizontally with spacing, alignment, background color, and PNG/JPG output. |
| Image Histogram | Inspect RGB and luminance histograms with channel statistics, clipping indicators, and sampled preview. |
| Image Levels | Adjust input/output black and white points and gamma for exposure and contrast correction. |
| Image Sharpen | Sharpen images with an adjustable 3×3 unsharp kernel and PNG/JPG output. |
| Image to Base64 | Encode an image as Base64 text and a data URI with magic-byte MIME detection and copyable preview. |
| Base64 to Image | Decode Base64 text or image data URIs into a previewed, savable image with MIME detection. |
| Image Metadata Remover | Strip EXIF, GPS, text metadata, and embedded color profiles by re-encoding pixels as PNG or JPEG. |
| Image Duotone | Map image luminance between custom shadow and highlight colors to create duotone images with PNG/JPEG output. |
| Image Meme Generator | Add classic outlined top and bottom captions with automatic wrapping, sizing, color styles, and PNG/JPEG output. |
| Image Vignette | Apply a smooth radial vignette to images with adjustable strength, inner radius, tint color, and PNG/JPEG output. |
| Image Posterize | Reduce tones per RGB channel to create flat posterized images with PNG/JPEG output while preserving alpha. |
| Image Edge Detector | Detect image edges with a 3×3 Sobel filter and render sketch or dark-outline styles as PNG or JPEG. |
| Image Hue Shift | Rotate image colors around the hue wheel while preserving saturation, lightness, and transparency. |
| Image Threshold | Convert images to pure black and white using luminance thresholding with optional inversion. |
| Image Emboss | Apply a directional 3×3 emboss convolution to create a raised gray bas-relief effect while preserving alpha. |
| Image Dither | Dither images to pure black and white using Floyd–Steinberg error diffusion, Bayer 4×4 ordering, or thresholding while preserving alpha. |
| Image Noise | Add deterministic Gaussian grain or salt-and-pepper noise to images while preserving transparency. |
| Image Bloom | Add a soft screen-blended glow around bright image highlights with threshold, blur radius, and intensity controls. |
| Image Chromatic Aberration | Offset red and blue channels horizontally or vertically to create RGB color fringing. |
| Image Oil Paint | Apply a Kuwahara oil-paint filter using lowest-variance quadrants with adjustable radius. |
| Image Swirl | Twist image pixels around the center with radial falloff and bilinear sampling. |
| Image Color Replacer | Replace a target color within an RGB tolerance while preserving transparency and other pixels. |
| Image Channel Mixer | Convert images to grayscale using custom red, green, and blue channel weights. |
| Image Halftone | Convert images to clustered-dot halftone patterns with configurable cell size. |
| Image Invert | Invert image RGB channels into a photographic negative while preserving or inverting alpha. |
| Image Color Balance | Shift red, green, and blue channel gains from -100% to +100% while preserving alpha. |
| Image Channel Extractor | Extract red, green, blue, or alpha channels as grayscale images. |
| Image Histogram Equalizer | Stretch image contrast with per-channel histogram equalization and blend strength. |
| Image Color Tint | Blend a chosen color into images with normal, multiply, screen, or overlay modes and adjustable strength. |
| Image Curves | Adjust image tones with piecewise-linear RGB curves or target a single color channel. |
| Image Median Filter | Reduce salt-and-pepper noise with a median filter while preserving edges and transparency. |
| Image Gaussian Blur | Apply a smooth separable Gaussian blur with adjustable radius and alpha preservation. |
| Image Solarize | Invert channel values at or above a threshold to create a solarized effect. |
| Image Color Quantizer | Reduce images to a limited palette with optional dithering and alpha preservation. |
| Image Channel Swap | Reorder red, green, and blue channels to convert between RGB and BGR layouts. |
| Image Circle Crop | Center-crop images to a square with a smooth anti-aliased circular alpha mask and PNG/JPEG output. |
| Image Reflection | Add a fading vertical mirror reflection below images with configurable height, gap, opacity, and PNG/JPEG output. |
| Image Drop Shadow | Add a soft black drop shadow behind images with configurable offset, blur radius, opacity, and padding. |
| Image Color Splash | Keep colors near a target color and convert the remaining image pixels to grayscale. |
| Image Motion Blur | Apply directional motion blur with adjustable angle, distance, and sample count. |
| Image Chroma Key | Remove a solid background color by making pixels within an RGB tolerance transparent. |
| Image Spotlight Blur | Keep an elliptical center area sharp while blurring the rest of the image with adjustable radius and feathering. |
| Image Aspect Pad | Pad images to a target aspect ratio with a solid background color and centered composition. |
| Image Pixel Sort | Create glitch-style pixel sorting effects by ordering rows or columns by luminance or color channel. |
| Image Tilt-Shift | Apply a miniature tilt-shift blur outside a horizontal or vertical focus band. |
| Image Pencil Sketch | Convert images into grayscale pencil sketches with adjustable blur and blend strength. |
| Image CRT Effect | Add retro CRT chroma shift, scanlines, and vignette effects to images. |
| Image Comic Filter | Turn images into comic-book panels with posterized colors, saturation boost, and Sobel ink outlines. |
| Image Pixel Art | Convert images into chunky pixel art with block averaging and quantized color levels. |
| Image Kaleidoscope | Fold an image into mirrored radial wedges with adjustable segments, rotation, and zoom. |
| Image Fisheye | Apply radial fisheye or barrel lens distortion with adjustable strength and PNG/JPEG output. |
| Image Wave Distortion | Displace image rows or columns with a sinusoidal wave for ripple effects with PNG/JPEG output. |
| Image Glitch Effect | Create glitch art with deterministic horizontal slice displacements and red/blue channel separation. |
| Image Grid Overlay | Overlay a configurable grid on an image with spacing, thickness, color, opacity, and PNG/JPEG output. |
| Image Tiler | Repeat an image across a grid of columns and rows to build patterns, textures, or wallpapers. |
| Image Trim Transparent Borders | Automatically crop transparent or uniform-color borders from images with tolerance, padding, and PNG export. |
| Image Flatten Background | Composite transparent and semi-transparent pixels over a solid background color and export opaque PNG or JPEG. |
| Image Convolution Matrix | Filter images with an editable 3×3 convolution kernel, divisor, bias, and sharpen, blur, edge, and emboss presets. |
| Image Overlay | Composite an overlay image onto a background image with position, offsets, scale, opacity, and PNG/JPEG output. |
| WiFi QR Code Generator | Generate an offline Wi-Fi QR code with escaped SSID and password, WPA/WEP/open security, hidden network flag, and PNG export. |
| PNG Chunk Inspector | Inspect PNG chunks, CRC validity, dimensions, color types, physical resolution, timestamps, and embedded text metadata. |
| GIF Frame Inspector | Inspect GIF logical screen, palettes, frame delays, disposal methods, transparency, loops, comments, and extensions. |
| WebP RIFF Chunk Inspector | Inspect WebP RIFF chunks, dimensions, alpha, animation frames, loop counts, ICC, EXIF, and XMP metadata from Base64. |
| TIFF IFD Inspector | Inspect classic TIFF files from Base64: byte order, IFD chains, tags, rational and ASCII values, dimensions, and metadata. |
| ICO / CUR Icon Inspector | Inspect Windows ICO and CUR files from Base64: directory entries, hotspots, embedded PNG headers, and DIB palettes and pixel layout. |
| BMP Image Inspector | Inspect Windows BMP/DIB files from Base64: header variants, dimensions, orientation, palette, compression, bit masks, and pixel layout. |
| JPEG Segment Inspector | Inspect JPEG markers from Base64: JFIF/Exif/XMP/ICC APP segments, comments, quantization and Huffman tables, frame components, and scans. |
| PSD Header Inspector | Inspect Photoshop PSD/PSB headers from Base64: dimensions, channels, depth, color mode, image resources, layer/mask length, and compression. |
| ICNS Icon Inspector | Inspect Apple ICNS icon files from Base64: entries, icon types, PNG/JPEG thumbnails, dimensions, scale factors, and raw layouts. |
| QOI Image Inspector | Inspect Quite OK Image (QOI) files from Base64: dimensions, channels, colorspace, pixel validation, and operation breakdown. |
| TGA Image Inspector | Inspect Truevision TGA/TARGA images from Base64: header, ID field, color map, origin, RLE stream, and TGA 2.0 extensions. |

### PDF (10 routes, full offline toolkit)

The PDF Toolkit bundles **74 operations** plus a dedicated full-screen **Scan to
PDF** scanner:

| Area | Capabilities |
| --- | --- |
| **Scan to PDF (Office Lens-style)** | Camera capture with document/whiteboard/ID card/photo modes, flash and camera switch, multi-page capture, gallery import, automatic **perspective flattening** with draggable 4-corner manual editor, **book double-page split** with gutter slider, **two-sided ID card merge** onto one sheet, **QR/barcode detection** on scanned pages, auto-crop for dark backgrounds, manual crop, rotate, page reorder/delete, filters (Enhance, Magic Color, Grayscale, Black & White, Lighten), per-page and all-page OCR with script selection, **searchable PDF with invisible OCR text layer**, A4/Letter/fit-to-image page sizes, JPEG quality, PDF or JPG ZIP export, save/share/open. |
| **Create & convert** | **Markdown → formatted PDF** (headings, inline styles, lists, quotes, code blocks, tables, rules), text/table PDFs, images → PDF (with page sizes), PDF → JPG/PNG images, PDF → TXT, **PDF → editable Word (.docx)**, **PDF → Markdown**, **grayscale and high-contrast black & white conversion**, **automatic margin trimming**. |
| **Organize pages** | Merge, split, delete, rotate, rearrange, crop, insert blank pages, **insert pages from another PDF**, duplicate pages, extract selected pages, **N-up imposition (2-up landscape/portrait, 4-up, 9-up, booklet)**, **resize/scale pages to A4, US Letter, or percentage**, **split into multiple PDF files by ranges or every N pages (ZIP)**, **split by bookmark/chapter (ZIP)**, **merge with preserved nested source bookmarks**, **auto-generate bookmarks from headings**, and **prepend a clickable table of contents built from bookmarks**, **remove blank pages**, **remove pages matching a text query or regex**, **extract pages matching a text query or regex**, **remove visually duplicate pages**, **split odd and even pages into a zip for duplex scanning**, **interleave pages from two PDFs**, **split into ZIP segments by text matches**, **reverse page order**, **split at blank separator pages using ink detection**, and **tile pages into poster grids**. |
| **Edit & annotate** | Add text/image, **clickable URL links**, **auto-detect URLs and emails into clickable links**, text/image watermarks (with layer removal), **custom page numbers** (template, position, start number, margin, font size, cover skip), **Bates numbering** (prefix/suffix/start/digits/skip cover), headers & footers with `{page}`/`{pages}`/`{date}`/`{title}` placeholders and skip-first-page, stamps (Approved/Confidential/Draft/Reviewed/custom with color/opacity/rotation), highlight/underline/strikethrough/sticky note/rectangle/ellipse/line/arrow/freehand annotations, **annotation manager** (list, export JSON/CSV, delete all or by page), **flatten annotations only** while keeping forms editable, eSign signatures. |
| **Search, redact & security** | Search & redact every literal or regex match (case-sensitive/whole-word options, permanent rasterized or overlay mode), visual area redaction, AES-256 password protect/unlock with granular print/copy/edit/annotation/form/assembly/accessibility permissions, **sanitize PDF** (strip metadata, annotations, attachments, forms, or bookmarks), compress, and **compress to a target file size in KB** with automatic image quality and scale tuning. |
| **Forms & metadata** | **Flatten form fields only** while keeping annotations editable; **interactive form filling** with per-field text, checkbox, and dropdown controls; **form data export/import (JSON/CSV)**; fill and flatten forms; form field editor (add text/checkbox/combo fields, rename, edit properties incl. move/resize, read-only, tooltip, max length, delete); read/edit metadata; **nested bookmark/outline editor** (load/add/rename/reorder/indent/outdent/delete); compare PDFs. |
| **OCR & searchable PDFs** | On-device ML Kit OCR for PDFs and images with **Latin, Devanagari, Chinese, Japanese, and Korean** script selection; optional searchable PDF output keeps the scanned image and embeds an invisible selectable/searchable text layer at OCR line positions. |
| **Archival export** | **PDF/A-1b / PDF/A-2b / PDF/A-3b** export as fully self-contained flattened archival PDFs with embedded sRGB output intent. |
| **Batch, attachments & viewer** | Batch compress/rotate/watermark/protect/unlock/extract text/convert to Word/grayscale/trim margins/remove blank pages into a ZIP, **PDF attachments** (list/add/extract embedded files), built-in PDF viewer, OCR, **PDF Inspector report** (pages, sizes, encryption, permissions, metadata, annotations, bookmarks, attachments, forms, text stats), **direct system printing**, save/share/open. |

### Audio (86)

| Tool | What it does |
| --- | --- |
| MP3 Cutter | Cut an MP3 between start and end times at frame boundaries without re-encoding. |
| MP3 Merger | Join multiple MP3 files into a single track in the order selected. |
| MP3 Splitter | Split an MP3 into equal-length segments and save all parts as a ZIP archive. |
| MP3 Tag Remover | Strip ID3v2 and ID3v1 metadata from an MP3 while preserving the audio frames. |
| MP3 Info Viewer | Inspect duration, frame count, bitrate mode, sample rate, channels, MPEG version, VBR headers, and ID3 tags. |
| MP3 Tag Editor | Read and edit ID3v2 title, artist, album, album artist, composer, genre, year, track, and comment tags while preserving cover art and audio frames. |
| MP3 Cover Art | View, extract, embed, replace, or remove ID3v2 APIC cover art images from MP3 files. |
| MP3 Looper | Repeat an MP3 track a chosen number of times (1–100) at frame boundaries without re-encoding. |
| MP3 CUE Splitter | Split a single MP3 album image into tagged tracks using CUE sheet INDEX 01 times and download a ZIP. |
| WAV Cutter | Trim a PCM or IEEE float WAV file between start and end times at sample boundaries. |
| WAV Merger | Join compatible PCM or IEEE float WAV files with matching sample rate, channels, bit depth, and encoding. |
| WAV Splitter | Split a PCM or IEEE float WAV file into equal-length segments and save all parts as a ZIP archive. |
| WAV Reverser | Reverse WAV audio from end to start at sample boundaries while preserving channel layout. |
| WAV Normalizer | Peak-normalize 8/16/24/32-bit PCM or 32/64-bit IEEE float WAV audio to a chosen target peak level. |
| WAV Channel Converter | Convert mono/stereo WAV audio, downmixing by averaging or duplicating mono to both channels. |
| WAV Silence Trimmer | Remove leading and trailing silence below a chosen dB threshold from PCM/float WAV files. |
| WAV Fader | Apply linear fade-in and fade-out ramps to PCM or IEEE float WAV files. |
| WAV Bit Depth Converter | Convert WAV files between 8/16/24/32-bit PCM and 32/64-bit IEEE float sample formats. |
| WAV Resampler | Resample PCM or IEEE float WAV files to a target sample rate using linear interpolation. |
| WAV Info Viewer | Inspect WAV format, sample rate, channels, bit depth, duration, frame count, block alignment, byte rate, and data sizes. |
| WAV Looper | Repeat a full WAV recording a chosen number of times at frame boundaries without re-encoding. |
| WAV Mixer | Mix two compatible WAV files sample-by-sample with per-track gain, silence padding, and optional peak normalization. |
| WAV Tone Generator | Generate sine, square, triangle, or sawtooth PCM WAV test tones with configurable frequency, duration, amplitude, sample rate, channels, and bit depth. |
| WAV Volume Changer | Boost or attenuate PCM or IEEE float WAV files with a gain in decibels, clipping at full scale when boosted. |
| WAV DC Offset Remover | Measure and remove per-channel DC offset from PCM and IEEE float WAV recordings while preserving format. |
| WAV Waveform Visualizer | Render PCM or IEEE float WAV audio waveforms as styled PNG images with configurable dimensions. |
| WAV Echo | Add a feedback echo effect to PCM or IEEE float WAV audio with configurable delay, feedback, and wet mix. |
| WAV Speed Changer | Speed up or slow down PCM or IEEE float WAV audio from 0.25x to 4x with linear resampling. |
| WAV Tremolo | Apply rate, depth, and waveform configurable tremolo modulation to PCM or IEEE float WAV audio. |
| WAV Noise Gate | Silence WAV audio below a dB threshold with configurable attack and release smoothing. |
| WAV Compressor | Compress dynamic range of WAV audio with threshold, ratio, attack, release, and makeup gain. |
| WAV Noise Generator | Generate deterministic white, pink, or brown noise PCM WAV files with configurable duration, sample rate, bit depth, channels, amplitude, and seed. |
| WAV Bitcrusher | Reduce WAV bit depth and hold samples to create lo-fi bitcrushed distortion with wet/dry mix. |
| WAV Ring Modulator | Multiply WAV audio by a sine carrier for metallic ring modulation with a wet/dry mix. |
| WAV Distortion | Add soft or hard clipping waveshaping distortion to WAV audio with drive and wet/dry mix. |
| WAV Chorus | Apply a sine-modulated delay chorus effect to WAV audio with rate, depth, delay, and mix controls. |
| WAV Stereo Widener | Widen or narrow stereo WAV audio with mid/side width control from mono to 200%. |
| WAV Limiter | Peak-limit WAV audio below a dB ceiling with instant attack and configurable release. |
| WAV Flanger | Apply a modulated-delay feedback flanger to WAV audio with rate, depth, delay, feedback, and mix controls. |
| WAV Filter | Apply one-pole low-pass or high-pass filters to WAV audio with a configurable cutoff frequency. |
| WAV Reverb | Apply Schroeder-style room reverb to WAV audio with room size, damping, and mix controls. |
| WAV Vocal Remover | Remove or isolate the center channel of stereo WAV audio for karaoke and vocal isolation. |
| WAV Phaser | Apply a four-stage modulated allpass phaser effect to WAV audio. |
| WAV Vibrato | Apply a modulated delay-line vibrato pitch effect to WAV audio. |
| WAV Auto Pan | Sweep stereo WAV audio between channels with an equal-power panning LFO. |
| WAV 3-Band EQ | Boost or cut low, mid, and high frequency bands in WAV audio. |
| WAV Ping-Pong Delay | Create a stereo ping-pong echo effect with adjustable delay time, feedback, and mix. |
| WAV Phase Inverter | Flip the polarity of the left and/or right channels of mono or stereo WAV audio. |
| WAV Stereo Balance | Shift stereo WAV audio left or right by attenuating the opposite channel. |
| WAV Frequency Sweep | Generate linear or logarithmic sine sweep test tones as PCM WAV files. |
| WAV Reverse Reverb | Apply reverse reverb so reverberated tails swell before each transient. |
| WAV Stereo Analyzer | Inspect stereo phase correlation, left/right RMS levels, mid/side energy, and stereo width. |
| WAV Dither | Apply triangular-PDF dithering while converting WAV audio to 8, 16, 24, or 32-bit PCM. |
| WAV Spectrum Analyzer | Analyze WAV frequency content with a Hann-windowed FFT for dominant frequency, spectral centroid, and energy bands. |
| WAV Silence Inserter | Add leading or trailing digital silence to PCM or IEEE float WAV files with configurable durations. |
| WAV Envelope Shaper | Shape WAV amplitude with attack, decay, sustain, and release envelope controls. |
| WAV Dynamics Analyzer | Measure WAV peak and RMS levels, crest factor, headroom, and clipped samples. |
| WAV Silence Finder | Detect leading, internal, and trailing silent regions in WAV audio with dB threshold and duration controls. |
| WAV Crossfader | Crossfade two same-format WAV files with linear or equal-power curves over a configurable overlap duration. |
| WAV Pitch Shifter | Shift WAV audio pitch by semitones while preserving duration using overlap-add resynthesis. |
| WAV Time Stretcher | Change WAV duration without changing pitch using overlap-add time stretching. |
| WAV Spectrogram | Render WAV audio as a colored spectrogram PNG with configurable FFT resolution. |
| WAV Tempo Detector | Estimate WAV tempo in BPM using onset flux and autocorrelation with confidence scoring. |
| WAV Key Detector | Estimate the musical key of WAV audio from chroma spectrum and key profiles. |
| WAV Metronome Generator | Generate WAV metronome click tracks with accented downbeats, tempo, time signature, and tones. |
| WAV Click Remover | Remove isolated clicks and pops from WAV audio using a median spike filter. |
| WAV De-esser | Reduce harsh sibilance in WAV audio with dynamic high-frequency detection, threshold, ratio, and release. |
| WAV Notch Filter | Remove a narrow frequency band from WAV audio with a biquad notch filter and hum presets. |
| WAV Stutter | Repeat short slices of WAV audio to create rhythmic stutter effects and extended duration. |
| Morse Audio Generator | Generate 16-bit mono WAV Morse code audio with adjustable WPM, tone frequency, sample rate, and amplitude. |
| DTMF Tone Generator | Generate dual-tone multi-frequency keypad tones as a downloadable mono PCM WAV file. |
| MIDI Note Converter | Convert between scientific note names, MIDI note numbers, and equal-tempered frequencies with configurable A4 tuning and cents offset. |
| Tempo & Delay Calculator | Convert BPM into synced delay times, LFO frequencies, and sample counts for common note divisions, with tap tempo support. |
| Room Mode Calculator | Calculate sorted axial, tangential, and oblique room modes from room dimensions, maximum frequency, and speed of sound. |
| MIDI File Inspector | Inspect Standard MIDI Files for format, tracks, division, tempo, time and key signatures, notes, channels, and programs. |
| DTMF Decoder | Decode telephone keypad DTMF tones from PCM or IEEE float WAV audio using Goertzel frequency detection. |
| MIDI to CSV Converter | Parse Standard MIDI Files and export note events with pitch names, ticks, tempo-based seconds, channels, and programs as CSV. |
| MIDI to WAV Renderer | Render Standard MIDI Files into mono 16-bit PCM WAV audio with selectable waveform, sample rate, output gain, and release tail. |
| CSV to MIDI Converter | Convert CSV note events with timings, velocity, channels, tracks, and programs into a format 1 Standard MIDI File. |
| MIDI Transposer | Transpose Standard MIDI Files by a semitone offset, skipping out-of-range notes and saving a new MIDI file. |
| AIFF ↔ WAV Audio Converter | Convert uncompressed PCM AIFF/AIFF-C and WAV audio while preserving sample rate, channels, and bit depth. |
| FLAC Metadata Inspector | Inspect FLAC STREAMINFO, metadata blocks, Vorbis comments, embedded pictures, cue sheets, and frame offsets. |
| MP4 / M4A Atom Inspector | Inspect MP4 and M4A container atoms, brands, duration, tracks, codecs, sample counts, and box offsets from Base64. |
| LRC Lyrics Converter | Convert LRC timed lyrics to SRT or plain text, or turn SRT cues into LRC timestamps with metadata and offset support. |
| ADTS AAC Frame Inspector | Inspect ADTS AAC frames, MPEG version, profile, sample rate, channels, CRC flags, frame lengths, and duration from Base64. |
| Ogg Container Inspector | Inspect Ogg pages, CRCs, granule positions, Opus and Vorbis headers, comments, and duration from Base64. |

### Security (61)

| Tool | What it does |
| --- | --- |
| Crypto Hasher | Hash content with standard crypto algorithms. |
| Password Generator | Secure passwords with configurable character sets and strength feedback. |
| Password Strength | Estimate password strength and entropy. |
| Certificate Inspector | Inspect PEM/DER X.509 certificates, fields, and OIDs. |
| SSH Public Key Inspector | Parse OpenSSH public keys (RSA, Ed25519, ECDSA, DSA) with SHA256/MD5 fingerprints, bit sizes, curves, and comments. |
| File Checksum | Compute MD5, SHA-1, SHA-256, and SHA-512 checksums for any file and verify an expected digest. |
| TOTP Generator | Generate RFC 6238 time-based 2FA codes from a Base32 secret with SHA-1/256/512 and countdown. |
| OAuth PKCE Generator | Generate RFC 7636 PKCE code verifiers, S256/plain challenges, and opaque OAuth state values. |
| PBKDF2 Key Derivation | Derive keys from passwords and salts with PBKDF2-HMAC SHA-1/256/512, configurable iterations, key length, and hex/Base64 output. |
| HOTP Generator | Generate RFC 4226 HMAC-based one-time passwords from a Base32 secret and counter with SHA-1/256/512. |
| HMAC Calculator | Compute HMAC-SHA1/SHA256/SHA384/SHA512 digests for messages with UTF-8 text or hexadecimal keys. |
| Passphrase Generator | Generate memorable multi-word passphrases with configurable separators, capitalization, numbers, and entropy estimate. |
| Shamir Secret Sharing | Split a UTF-8 secret into threshold shares over GF(256) and reconstruct it from any qualifying subset. |
| Secure Random Bytes Generator | Generate cryptographically secure random bytes as hex, Base64, or URL-safe Base64. |
| Basic Auth Header Generator | Encode a username and password into an HTTP Basic Authorization header value. |
| CSP Header Generator | Build Content-Security-Policy headers and meta tags from directive values. |
| Secret Scanner | Scan text for exposed API keys, tokens, private keys, and secret assignments. |
| URL Safety Analyzer | Assess URL risk offline for credentials, IP hosts, punycode, shorteners, and more. |
| Password Policy Checker | Evaluate passwords against length, character-class, and common-password policy rules with a detailed report. |
| SRI Hash Generator | Compute Subresource Integrity hashes for text or files with SHA-256, SHA-384, and SHA-512. |
| Recovery Code Generator | Generate grouped, unambiguous backup recovery codes for account recovery. |
| Security Headers Generator | Build HSTS, X-Frame-Options, nosniff, Referrer-Policy, and Permissions-Policy response headers. |
| CORS Header Generator | Generate Access-Control response headers with origins, methods, headers, credentials, and max age. |
| OpenSSL Command Generator | Generate OpenSSL commands for self-signed TLS certificates with SAN entries, key type, and validity controls. |
| Security.txt Generator | Generate RFC 9116 security.txt files with contact, expiry, languages, policy, hiring, and encryption fields. |
| JSON Secret Redactor | Recursively redact sensitive JSON values based on key-name patterns while preserving structure. |
| OTP Auth URI Generator | Build an otpauth://totp provisioning URI for authenticator apps from a Base32 secret and TOTP parameters. |
| Payment Card Validator | Validate payment card numbers with Luhn checksum, brand detection, grouping, and masking. |
| Zero-Width Steganography | Hide and extract secret messages in text using zero-width characters with framed markers. |
| Data Entropy Analyzer | Measure Shannon entropy for text, hex, or Base64 data with per-chunk analysis and classification. |
| Single-Byte XOR Cracker | Brute-force all 256 single-byte XOR keys and rank plaintext candidates by English-likelihood score. |
| Magic Bytes Identifier | Identify file types from hex magic-number signatures for images, archives, documents, media, and binaries. |
| Hash Identifier | Identify possible hash algorithms from hex length or bcrypt, Argon2, and Unix crypt formats. |
| Email Header Analyzer | Parse raw email headers, trace Received hops, summarize SPF/DKIM/DMARC results, and flag unusual headers. |
| SPF & DMARC Validator | Validate SPF and DMARC TXT records, including mechanisms, DNS lookup limits, policy tags, and report URIs. |
| Image LSB Steganography | Hide UTF-8 text in image RGB least-significant bits and extract hidden messages from PNG files. |
| PEM/DER Converter | Convert PEM blocks to DER hex or Base64, and wrap raw DER bytes back into PEM blocks with a chosen label. |
| TLS Cipher Suite Lookup | Search common TLS 1.2 and 1.3 cipher suites by hex ID, protocol, key exchange, cipher, or legacy status. |
| PGP ASCII Armor Encoder/Decoder | Encode bytes as OpenPGP ASCII armor with CRC-24 checksums, or decode armored blocks and verify their integrity. |
| File Type Verifier | Compare a file extension with its leading magic bytes to detect mislabeled or spoofed files. |
| Unicode Confusable Detector | Detect homoglyph characters and mixed Latin, Cyrillic, or Greek scripts in domains and text. |
| WPA PSK Generator | Derive a 64-character WPA/WPA2 pre-shared key from an SSID and passphrase using PBKDF2-HMAC-SHA1. |
| JWK Inspector | Inspect JSON Web Key metadata and compute RFC 7638 SHA-256 thumbprints for RSA, EC, OKP, and symmetric oct keys. |
| DKIM Record Validator | Parse and validate DKIM DNS TXT records including key type, public key, hashes, service types, and flags. |
| MTA-STS Policy Validator | Validate MTA-STS policy files and DNS TXT records including version, mode, max_age, MX patterns, and id fields. |
| Scrypt Key Derivation | Derive keys from passwords and salts using scrypt (RFC 7914) with configurable N, r, p, and output length. |
| CAA Record Validator | Validate DNS CAA records including flags, tags, issuer domains, parameters, and iodef reporting URIs. |
| HKDF Key Derivation | Derive keys from input key material using HKDF extract and expand with SHA-1, SHA-256, or SHA-512 and configurable salt, info, and length. |
| SHA-3 / Keccak Hasher | Hash UTF-8 text with SHA3-224/256/384/512 or legacy Keccak-256/512 and copy hex or Base64 digests. |
| BLAKE2b Hasher | Hash UTF-8 text with BLAKE2b using a configurable digest length and optional key. |
| Poly1305 MAC | Compute 16-byte Poly1305 message authentication tags from UTF-8 text with a one-time 32-byte key. |
| ChaCha20-Poly1305 AEAD | Encrypt or decrypt authenticated data with RFC 8439 ChaCha20-Poly1305 AEAD, key, nonce, and additional authenticated data. |
| BLAKE3 Hasher | Hash UTF-8 text with BLAKE3 in standard, keyed, or derive-key mode with configurable XOF output length. |
| Ed25519 Signer & Verifier | Derive Ed25519 public keys, sign UTF-8 messages, and verify RFC 8032 signatures offline. |
| Argon2id Password Hasher | Derive Argon2id v1.3 password hashes with configurable memory, iterations, lanes, salt, and output length. |
| AES-GCM Encryption | Encrypt or decrypt UTF-8 text with AES-128/192/256-GCM using a 96-bit nonce and optional AAD. |
| Bcrypt Password Hasher | Hash or verify passwords offline with bcrypt, custom costs, and optional deterministic salts. |
| X25519 Key Exchange | Derive RFC 7748 X25519 public keys and Curve25519 shared secrets from 32-byte private scalars and peer public keys. |
| SM4 Block Cipher | Encrypt and decrypt text with the SM4 128-bit block cipher in ECB or CBC mode with PKCS#7 padding. |
| SM3 Hash | Hash text or hex bytes with SM3 (GB/T 32905) or compute HMAC-SM3 with an optional key. |
| Fernet Encryption | Encrypt text to Fernet tokens or verify and decrypt them with AES-128-CBC, HMAC-SHA256, TTL checking, and a Base64URL key. |

### Encoding (62)

| Tool | What it does |
| --- | --- |
| Hex Converter | UTF-8 text ↔ hex bytes with formatting and validation. |
| Unicode Escape | Escape/unescape `\uXXXX`, `\u{...}`, `\xXX`, and control characters. |
| Morse Code | Encode/decode text and Morse with punctuation support. |
| Binary Converter | UTF-8 text ↔ binary byte groups. |
| Number Base Converter | Convert arbitrary-size integers between bases 2–36 with common-base quick results. |
| Base32 Encoder/Decoder | Encode and decode UTF-8 text with RFC 4648 Base32 (padded or unpadded). |
| Text Cipher | Encode or decode text with ROT13, ROT47, Caesar shift, and Atbash ciphers. |
| Base58 Encoder/Decoder | Encode and decode UTF-8 text using Bitcoin Base58 with validation. |
| Base85 Encoder/Decoder | Encode and decode text as Adobe Ascii85 or RFC 1924 / Z85 with validation and wrappers. |
| Base62 Encoder/Decoder | Encode and decode text as compact URL-safe Base62 using the `0-9A-Za-z` alphabet. |
| Punycode Converter | Convert Unicode internationalized domains and labels to RFC 3492 Punycode (`xn--`) and back. |
| Quoted-Printable Encoder/Decoder | Encode and decode RFC 2045 Quoted-Printable with UTF-8 bytes, escaped trailing whitespace, and configurable line wrapping. |
| Base45 Encoder/Decoder | Encode and decode RFC 9285 Base45 payloads used in QR codes and digital certificates. |
| Base91 Encoder/Decoder | Encode and decode UTF-8 text or binary payloads with basE91. |
| Data URI Codec | Encode text or bytes as RFC 2397 data URIs and decode Base64 or percent-encoded data URIs. |
| Vigenère Cipher | Encrypt and decrypt letters with a keyword-based Vigenère cipher while preserving case and symbols. |
| Rail Fence Cipher | Encrypt and decrypt ASCII letters with a rail fence transposition cipher while preserving spaces, punctuation, and non-letter positions. |
| Playfair Cipher | Encrypt and decrypt letters with the Playfair digraph cipher using a customizable 5×5 key square. |
| Bacon Cipher | Encode and decode five-bit A/B Bacon cipher groups using the classic 24-letter or extended 26-letter alphabet. |
| Gray Code Converter | Convert between binary and reflected binary Gray code, preserving leading zeros and bit width. |
| Polybius Square Cipher | Encode letters as Polybius square row/column coordinate pairs and decode them back. |
| Braille Converter | Encode and decode Grade 1 Unicode Braille with capitals, digits, and basic punctuation. |
| A1Z26 Converter | Convert letters A–Z to alphabet numbers 1–26 and decode numbers back to letters. |
| Crockford Base32 | Encode and decode Crockford Base32 with alias-tolerant decoding. |
| Tap Code | Encode and decode tap code using 1–5 row and column coordinates. |
| IEEE 754 Converter | Convert decimal numbers to IEEE 754 float/double hex and binary and back. |
| Base36 Encoder/Decoder | Encode and decode text as compact case-insensitive Base36 values. |
| XOR Cipher | Encode and decode text with a repeating-key XOR cipher using hex or Base64 output. |
| UUencode / Uudecode | Encode UTF-8 text into classic Unix uuencode format or decode uuencoded text back. |
| Affine Cipher | Encode or decode text with the classical affine cipher while preserving case and punctuation. |
| Baudot Codec | Encode text to ITA2 Baudot 5-bit binary groups or decode binary groups back to text. |
| Bifid Cipher | Encrypt or decrypt text with the Bifid cipher using a Polybius square, keyword, and period. |
| Enigma Machine | Encrypt or decrypt letters with a 3-rotor Enigma I machine, reflector, ring settings, and plugboard. |
| ADFGX Cipher | Encrypt or decrypt text with a keyed ADFGX fractionating square and columnar transposition key. |
| Trifid Cipher | Encrypt or decrypt text with the Trifid cipher using a keyed 3×3×3 cube and optional period. |
| Hamming Codec | Encode and decode Hamming(7,4) codewords with automatic single-bit error correction. |
| Nihilist Cipher | Encrypt or decrypt text with the Nihilist cipher using a keyed Polybius square and additive key. |
| Base58Check Encoder/Decoder | Encode and decode Base58Check payloads with double-SHA256 checksum verification. |
| UTF-16/UTF-32 Converter | Encode text to UTF-16 or UTF-32 hexadecimal bytes or decode bytes back with endian selection and validation. |
| Bech32 Encoder/Decoder | Encode payload bytes into Bech32 or Bech32m strings and decode checksummed data with human-readable parts. |
| Bencode Encoder/Decoder | Encode JSON values into canonical bencode or decode bencode back to formatted JSON with sorted dictionaries. |
| Intel HEX Converter | Encode hex bytes into Intel HEX records with checksums and extended addresses, or decode Intel HEX files to bytes. |
| S-Record Converter | Encode bytes into Motorola S-Records (S1/S2/S3) or decode S-Record files with checksum, count, and gap validation. |
| VLQ & Varint Codec | Encode and decode unsigned LEB128 varints and signed Base64 VLQ integers used by protobuf and source maps. |
| CBOR Encoder/Decoder | Encode JSON-compatible values as canonical CBOR hex or decode CBOR back to JSON with Base64 byte-string markers. |
| CRC-8 & CRC-16 Calculator | Compute CRC-8 and CRC-16 checksums for text or hex bytes using common polynomial variants. |
| RC4 Cipher | Encrypt UTF-8 text to hexadecimal ciphertext or decrypt hex back to text with the symmetric RC4 stream cipher. |
| XXTEA Cipher | Encrypt UTF-8 text to hex or decrypt hex back to text with the XXTEA block cipher and a 128-bit key. |
| FNV & MurmurHash Calculator | Compute FNV-1a 32/64-bit and seeded MurmurHash3 x86_32 non-cryptographic hashes for text or hex bytes. |
| Hill Cipher | Encrypt and decrypt letters using a 2×2 or 3×3 Hill cipher key matrix with modular arithmetic and X padding. |
| Scytale Cipher | Encrypt and decrypt text with the classic Scytale columnar transposition cipher using a configurable diameter. |
| Autokey Cipher | Encrypt and decrypt letters with the plaintext-autokey cipher using a keyword seed while preserving case and punctuation. |
| MessagePack Encoder/Decoder | Encode JSON values as MessagePack hex or decode MessagePack binary data back to JSON with byte and extension markers. |
| ChaCha20 Cipher | Encrypt and decrypt text with the RFC 8439 ChaCha20 stream cipher using a hex key, nonce, and block counter. |
| Gzip Compressor / Decompressor | Compress UTF-8 text to Base64 gzip data or decompress Base64 gzip back to text with size limits. |
| CRC-32C & CRC-64 Calculator | Compute CRC-32C (Castagnoli), CRC-64/XZ, and CRC-64/ECMA-182 checksums for text or hex bytes. |
| LZ4 Block Compressor & Decompressor | Compress UTF-8 text into raw LZ4 blocks as Base64 or decompress LZ4 Base64 blocks back to text. |
| ASN.1 DER Inspector | Decode ASN.1 DER values from hex, Base64, or PEM into a tag-length-value tree with OIDs, integers, strings, and times. |
| LZW Compressor & Decompressor | Compress UTF-8 text into Base64-encoded variable-width LZW data or decompress LZW streams back to text. |
| Huffman Coding Compressor & Decompressor | Compress UTF-8 text with canonical Huffman coding and an HFM1 header, or decompress Base64 Huffman data back to text. |
| BSON Encoder/Decoder | Encode JSON objects as BSON hexadecimal or decode BSON back to JSON with Extended JSON markers. |
| NBT Binary Inspector | Inspect uncompressed Minecraft NBT data from Base64: typed tag tree, compounds, lists, arrays, warnings, and SNBT output. |

### Colors (18)

| Tool | What it does |
| --- | --- |
| Palette Generator | Complementary, analogous, triadic, split-complementary, tetradic, monochromatic, shades, and tints. |
| Contrast Checker | WCAG AA/AAA contrast ratio checks with color swapping and presets. |
| Gradient Builder | Build and copy CSS gradients visually. |
| Tailwind Colors | Browse Tailwind-style color families and copy hex values. |
| Color Name Finder | Parse hex/RGB colors, find the closest CSS named color, and browse or search all 148 CSS colors. |
| Color Converter | Convert between HEX, RGB, HSL, HSV, and CMYK formats with live swatch preview. |
| Color Mixer | Blend two colors by weight and generate tints, shades, HEX, RGB, and HSL values with live swatches. |
| Color Temperature Converter | Convert Kelvin color temperatures to RGB/HEX/HSL colors and estimate approximate Kelvin from a color. |
| Color Difference Calculator | Compare two colors with CIE76 and CIEDE2000 Delta E perceptual difference metrics and CIE L*a*b* values. |
| APCA Contrast Calculator | Evaluate text/background contrast with the APCA lightness contrast (Lc) model and usage guidance. |
| Color Shades Generator | Generate a 50–900 scale of lighter tints and darker shades from any base color. |
| OKLCH Color Converter | Convert between sRGB colors and OKLCH/OKLab perceptual color values. |
| Palette Contrast Auditor | Audit all color pairs in a palette for WCAG AA/AAA contrast compliance. |
| CSS Color Extractor | Extract and normalize HEX, RGB, HSL, and HSV colors from CSS or HTML and count occurrences. |
| Color Blindness Palette Simulator | Preview palette colors under protanopia, deuteranopia, tritanopia, and achromatopsia simulations. |
| GPL Palette Converter | Convert GIMP .gpl palettes to JSON, CSS custom properties, or hex lists, and generate GPL palettes from hex lists. |
| Wavelength to Color Converter | Approximate visible-spectrum RGB/HEX colors, frequency, and photon energy from a wavelength in nanometres. |
| sRGB ↔ CIELAB Converter | Convert sRGB HEX/RGB colors to CIE L*a*b* and CIE XYZ values and back using the D65 illuminant. |

### Converters (50)

| Tool | What it does |
| --- | --- |
| Unit Converter | Convert length, mass, temperature, area, volume, speed, time, digital storage, pressure, energy, and angle units. |
| Roman Numeral Converter | Convert numbers 1–3999 to canonical Roman numerals and validate/parse Roman numerals back to numbers. |
| Number to Words Converter | Spell whole numbers up to 18 digits in English, including negative values. |
| Scientific Notation Converter | Convert decimals, scientific notation, engineering notation, and E-notation values. |
| CSS Unit Converter | Convert CSS lengths between px, rem, em, %, pt, pc, in, cm, and mm with configurable root and parent font sizes. |
| Aspect Ratio Calculator | Simplify dimensions into a reduced aspect ratio or calculate missing width/height from a ratio with common presets. |
| Download Time Calculator | Estimate download or upload duration from a file size and transfer speed across bit-rate and byte-rate units. |
| PPI Calculator | Calculate screen pixel density from resolution and diagonal size or physical print size from pixels and PPI. |
| Cooking Measurement Converter | Convert recipe volume and weight units with ingredient-aware density for flour, sugar, milk, butter, and more. |
| Fuel Economy Converter | Convert fuel consumption between L/100 km, km/L, US/UK mpg, and miles per liter. |
| Frequency Converter | Convert between Hz, kHz, MHz, GHz, and rpm and display the equivalent period in s, ms, µs, or ns. |
| Power Converter | Convert watts, kilowatts, megawatts, gigawatts, mechanical/metric horsepower, BTU/h, and ft·lb/s. |
| Torque Converter | Convert N·m, kN·m, kgf·m, lbf·ft, lbf·in, and dyn·cm. |
| Data Rate Converter | Convert between decimal and binary bits/bytes per second data rates (bps to GiB/s). |
| Data Size Converter | Convert storage sizes between bits, bytes, decimal kB–PB, and binary KiB–PiB. |
| Speed Converter | Convert m/s, km/h, mph, ft/s, knots, and Mach speed units. |
| Pressure Converter | Convert Pa, kPa, MPa, bar, mbar, atm, psi, torr, mmHg, and inHg. |
| Energy Converter | Convert joules, calories, watt-hours, BTU, electronvolts, and foot-pounds. |
| Angle Converter | Convert radians, degrees, gradians, turns, arcminutes, arcseconds, and milliradians. |
| Temperature Converter | Convert Celsius, Fahrenheit, Kelvin, and Rankine with signed decimal formatting. |
| Paper Size Converter | Look up ISO A/B/C and US paper sizes in mm, cm, inches, points, and pixels at any DPI. |
| Time Unit Converter | Convert durations between nanoseconds, microseconds, milliseconds, seconds, minutes, hours, days, weeks, months, and years. |
| Flow Rate Converter | Convert volumetric flow rates between cubic meters, liters, cubic feet, and US gallons per time unit. |
| Density Converter | Convert density between kg/m³, g/cm³, g/L, kg/L, lb/ft³, and lb/in³. |
| ISO 8601 Duration Converter | Parse ISO 8601 duration strings into total seconds with a component breakdown, or format seconds as ISO 8601 durations. |
| Fraction Converter | Convert decimals to simplified fractions and fractions to decimal values. |
| Percentage Calculator | Calculate percentages, ratios, percent change, and reverse percentage values. |
| Number Formatter | Format decimal numbers with custom grouping separators, rounding precision, and Indian grouping. |
| Words to Number Converter | Convert English number words such as two thousand twenty-six into signed digits. |
| Excel Column Converter | Convert between Excel column letters such as A, AA, and XFD and 1-based column numbers. |
| IBAN Validator | Validate and format IBANs with country length checks, check-digit rules, and ISO 13616 mod-97 checksum. |
| Roman Numeral Calculator | Evaluate arithmetic expressions with Roman numerals and integers, parentheses, and integer division. |
| Chinese Numeral Converter | Convert integers to and from simplified, traditional, and financial Chinese numerals. |
| Decibel Converter | Convert power and voltage ratios to and from decibels, plus dBm, dBW, dBV, and dBu levels. |
| Tire Size Calculator | Decode metric tire sizes and compare diameters, speedometer error, and fitment between two sizes. |
| AWG Wire Gauge Converter | Convert AWG wire sizes to diameter, cross-sectional area, circular mils, and copper resistance. |
| Screen Size Calculator | Calculate physical screen width, height, area, pixel density, dot pitch, and megapixels. |
| Shoe Size Converter | Convert adult shoe sizes between EU, US, UK, and foot length in centimetres. |
| Bitcoin Unit Converter | Convert Bitcoin amounts between BTC, mBTC, µBTC, bits, and satoshi with exact integer satoshi arithmetic. |
| Ring Size Converter | Convert ring sizes between US, UK, EU, inner diameter, and circumference measurements. |
| Oven Temperature Converter | Convert oven temperatures between gas mark, conventional Celsius, fan oven Celsius, and Fahrenheit. |
| Video Bitrate Calculator | Estimate video bitrate from a target file size or estimate file size from video and audio bitrates. |
| RF Wavelength Calculator | Calculate free-space wavelength and full-, half-, quarter-, and 5/8-wave antenna lengths from frequency and velocity factor. |
| Gear Ratio & Speed Calculator | Calculate vehicle speed from RPM or engine RPM from speed using gear ratio, final drive ratio, and tire diameter. |
| GPS Coordinate Converter | Convert decimal and DMS latitude/longitude coordinates and encode or decode geohashes with bounding boxes. |
| Radiation Unit Converter | Convert radioactivity, absorbed dose, equivalent dose, and exposure units including Bq, Ci, Gy, rad, Sv, rem, and R. |
| Wind Chill & Heat Index Calculator | Calculate wind chill and heat index from temperature, wind speed, and relative humidity with metric and imperial units. |
| Dew Point & Humidity Calculator | Calculate dew point, vapor pressure, absolute humidity, and mixing ratio from temperature, relative humidity, and pressure. |
| Resistor Color Code Calculator | Decode 4/5/6-band resistor colors to resistance, tolerance, range, and temperature coefficient, or encode values to bands. |
| GPX Track Analyzer | Analyze GPX tracks for points, segments, distance, elevation gain/loss, duration, speed, and pace. |

### Date / Time (38)

| Tool | What it does |
| --- | --- |
| Unix Timestamp | Convert timestamps ↔ dates, with seconds/milliseconds detection. |
| Cron Parser | Parse 5-field cron expressions, macros, named months/days, and show next runs. |
| Timezone Converter | Convert across zones with standard DST rules for US/EU/AU/NZ. |
| Duration Calculator | Calculate differences and add durations. |
| Date Calculator | Calculate date differences, inclusive weekdays, and add/subtract days, business days, weeks, months, or years. |
| Cron Expression Builder | Build 5-field cron expressions from presets and editable fields with plain-English descriptions. |
| Age Calculator | Calculate exact age, totals, and next birthday details from a birth date and optional reference date. |
| Week Number Calculator | Find ISO week number/year, weekday, week range, day of year, quarter, and leap-year facts for any date. |
| Date Formatter | Parse ISO dates, Unix timestamps (s/ms/us), or YYYYMMDD and format as ISO 8601, RFC 2822, Unix timestamps, or custom patterns. |
| Business Days Calculator | Count weekdays between dates or add/subtract business days, with optional holiday exclusions. |
| Work Hours Calculator | Calculate elapsed and worked time after breaks, split regular and overtime hours, and estimate shift pay. |
| Moon Phase Calculator | Estimate lunar phase, illumination percentage, moon age, and next new and full moons for any date. |
| Sleep Cycle Calculator | Plan recommended bedtimes or wake times using 90-minute sleep cycles and a fall-asleep buffer. |
| Julian Date Converter | Convert proleptic Gregorian dates and times to fractional Julian Day (JD) and Modified Julian Day (MJD) and back. |
| Timezone Meeting Planner | Compare a meeting time across participant timezones with business-hour indicators. |
| Sunrise & Sunset Calculator | Estimate sunrise, sunset, solar noon, and day length for any date and location. |
| Zodiac Sign Calculator | Find the Western zodiac sign, element, modality, and ruling planet for a date. |
| Countdown Calculator | Calculate days, weeks, hours, minutes, and seconds until or since a date, with a reference time. |
| Calendar Generator | Generate printable month calendars with Monday or Sunday weeks and optional ISO week numbers. |
| Recurring Date Generator | Generate repeating dates across an inclusive range by day, week, month, or year with custom steps. |
| Timecode Converter | Convert between seconds and non-drop HH:MM:SS:FF timecode at 24, 25, 30, or 60 fps. |
| ICS Event Generator | Create an RFC 5545 iCalendar event with times, location, description, and optional recurrence. |
| ICS Event Parser | Parse VEVENT blocks from iCalendar text, unfolding lines and unescaping event fields and RRULEs. |
| Biorhythm Calculator | Calculate physical, emotional, and intellectual biorhythm cycles for any target date. |
| Hijri Date Converter | Convert dates between the Gregorian calendar and the tabular Islamic (Hijri) calendar. |
| Maya Calendar Converter | Convert Gregorian dates to and from Maya Long Count, Tzolkin, and Haab calendars. |
| Japanese Era Converter | Convert dates between the Gregorian calendar and Japanese eras (Meiji, Taisho, Showa, Heisei, Reiwa). |
| Date Range Overlap Calculator | Compare two date ranges to find overlap days, gaps, union span, and combined coverage. |
| Hebrew Date Converter | Convert dates between the Gregorian and Hebrew calendars, including leap months and month lengths. |
| Sidereal Time Calculator | Calculate Julian Date, Greenwich Mean Sidereal Time, and local sidereal time from UTC and longitude. |
| Easter Date Calculator | Calculate Western Gregorian and Orthodox Easter Sunday dates for any supported year. |
| Jalali Date Converter | Convert dates between the Gregorian calendar and the Solar Hijri (Jalali/Persian) calendar. |
| Ethiopian Date Converter | Convert dates between the Gregorian and Ethiopian calendars, with leap-year validation and month names. |
| Pregnancy Due Date Calculator | Estimate due dates, conception, trimester milestones, and gestational age from the last menstrual period. |
| Discord Timestamp Generator | Generate Discord timestamp markdown formats from Unix seconds or a UTC date and time. |
| Coptic Date Converter | Convert dates between the Gregorian calendar and the Coptic calendar with month names and leap-year handling. |
| US Federal Holidays Calculator | List US federal holidays for any year with dates and observed weekday shifts for weekend holidays. |
| Developer Timestamp Converter | Convert Unix seconds/milliseconds/microseconds, Windows FILETIME, .NET ticks, Mac HFS+, Excel/OLE serial dates, and ISO 8601. |

## Platform Support

| Platform | Status |
| --- | --- |
| Android | Primary CI/release target; signed APK and AAB builds. |
| iOS | Flutter project target; build on macOS with Xcode. |
| Web | Flutter web target; browser storage/file capabilities vary. |
| Windows / Linux / macOS | Desktop Flutter targets with responsive layouts. |

Some native plugins (for example ML Kit OCR/segmentation, camera QR scanning, and
image cropper) are primarily mobile features; availability on desktop/web depends
on the underlying plugin implementation.

## Getting Started

### Prerequisites

- [Flutter](https://docs.flutter.dev/get-started/install) **3.38+** (project CI uses
  Flutter 3.38.7 and Dart 3.10.7).
- Platform toolchains for your target:
  - Android: Android SDK + JDK 17
  - iOS/macOS: macOS + Xcode
  - Windows: Visual Studio with desktop C++ workload
  - Linux: Clang, CMake, Ninja, GTK dev packages

### Run Locally

```bash
git clone https://github.com/umairahmadx/dexor.git
cd dexor
flutter pub get
flutter run
```

Pick a target device with `flutter devices` and run on a specific platform, e.g.:

```bash
flutter run -d android
flutter run -d chrome
flutter run -d linux
```

## Building Releases

```bash
# Android APK / app bundle (release)
flutter build apk --release
flutter build appbundle --release

# Other platforms
flutter build web --release
flutter build linux --release
flutter build windows --release
flutter build macos --release
```

Android release signing in CI uses repository secrets. Configure a local upload
keystore and optionally push the secrets with:

```powershell
pwsh ./tool/setup_android_signing.ps1 -PushSecrets
```

Required secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`,
`ANDROID_KEY_PASSWORD`, and `ANDROID_KEY_ALIAS`.

For local builds without `android/key.properties`, Gradle falls back to the debug
keystore.

## Testing & Quality

```bash
dart format lib test
flutter analyze
flutter test
```

The test suite covers:

- PDF operations service behavior (create, Markdown-to-PDF generation, merge, split, text-page removal and extraction, duplicate-page removal, odd/even page split, PDF interleaving, split-by-text and blank-page segmentation, page reversal, rotate, metadata, forms,
  password protection and granular permissions, all annotation types, stamps,
  headers/footers, search & regex redaction, batch ZIP operations, bookmarks,
  insert/duplicate/extract pages, form field add/rename/delete, scan PDF sizes/image ZIPs,
  searchable PDF invisible-text-layer generation and extraction)
- Scan processor tests (EXIF-safe preparation, auto-crop detection, perspective
  quad detection/homography warp, book spread splitting, two-sided ID card merge,
  filters, rotation, normalized cropping)
- PDF layout tests (N-up imposition sizes/page counts, booklet fold order/blanks,
  page resize/scaling, multi-file split ZIP ranges and chunks)
- PDF document tool tests (attachments add/list/extract, annotation listing/deletion,
  form field property updates and combo options, Bates numbering with skip cover,
  link annotations, auto-detected URL/email links, insert pages from another PDF,
  PDF/A export metadata and page sizes, nested bookmark hierarchies, custom page
  numbering, flatten annotations while preserving form fields, PDF-to-Word DOCX
  conversion, margin trimming, grayscale/B&W conversion, bookmark-based splitting,
  bookmark-preserving merge, auto bookmarks from headings, duplicate-page removal, odd/even page split, PDF interleaving, split-by-text and blank-page segmentation, page reversal, clickable table of
  contents generation, PDF sanitization, inspection reports, blank page removal,
  poster tiling, PDF-to-Markdown conversion, text-page extraction, form data export/import, flatten forms
  only, annotation JSON/CSV export, and expanded batch processing)
- Utility unit tests for YAML parsing/serialization, SVG optimization, EXIF parsing, CSV ↔ JSON (quoted fields, delimiters, types), line sorting/deduplication, JSON-to-TypeScript/Dart model generation, image effects, favicon ZIP generation, XML formatting/validation, number base conversion, image collage composition, blur/pixelate processing, file checksum verification, Markdown-to-HTML conversion, SQL formatting, color vision simulation, find & replace, XML ↔ JSON conversion, image watermarking, Base32 encoding/decoding, TOTP generation, TOML ↔ JSON conversion, CSS formatting/minification, image comparison, barcode generation, data extraction, text ciphers, image framing, HTML formatting/minification, JSONPath queries, JSON Schema validation, Base58 encoding/decoding, Markdown tables, image ASCII art, date calculations, JSON diffing, JWT building, image placeholders, Markdown TOC generation, word frequency analysis, URL encoding/decoding, IPv4 subnet calculations, HTML-to-Markdown conversion, image palette extraction, PDF text-page removal, JSON Lines conversion, string escaping, image stitching, passphrase generation, Markdown-to-PDF creation, Base85/Ascii85/Z85, HTTP status lookup/filtering, cron building/descriptions, image histograms, JSON Schema inference, Punycode/IDN conversion, slug generation, SSH public key parsing/fingerprints, CSV-to-SQL conversion, Markdown linting, Quoted-Printable encoding/decoding, CSS color name matching, unit conversions, Roman numerals, text chunking, MIME type lookup, number-to-words, age calculations, Base62, ULID generation/inspection, image levels, Markdown table parsing, data URIs, semantic version parsing/comparison, cURL parsing/code generation, image sharpening, ISO week calculations, Vigenère cipher, MP3 frame parsing/inspection/cutting/merging/splitting/looping/tag stripping/timestamp handling, ID3v2.2/2.3/2.4 tag reading/writing, APIC cover art extraction/embedding/removal, WAV parsing/inspection/cutting/splitting/reversing/normalizing/fading/bit-depth conversion/merging/channel conversion/silence trimming/resampling/looping, Base45, Base91, dotenv/JSON conversion, SQL INSERT extraction, NanoID generation, HTTP header parsing, date pattern formatting, YAML formatting, IPv6 subnet calculations, HTML table/CSV conversion, NATO phonetic alphabet, readability metrics, color format conversion, GraphQL formatting/minifying, User-Agent parsing, scientific notation conversion, image Base64 encoding/MIME detection, Chmod mode parsing/conversion, CSV profiling/column statistics, business day calculations/holiday parsing, WAV info formatting/looping/mixing, PKCE generation, CSS unit conversion, bionic reading conversion, Base64 image decoding, .gitignore generation, aspect ratio calculations, color mixing, WAV tone generation, rail fence encryption, plist/JSON conversion, download time calculations, image metadata stripping, WAV gain adjustment, CSV deduplication, text redaction, color temperature conversion, INI/JSON conversion, WAV DC offset removal/measurement, image duotone processing, image meme rendering, WAV waveform visualization, PBKDF2 key derivation, fake data generation, work hours calculations, JSON5 conversion, CSV filtering/sorting, color difference metrics, WAV echo effects, image vignette processing, CRC32 checksums, CSV grouping/aggregation, Playfair cipher, WAV speed changes, image posterization, JSON flatten/unflatten, HOTP generation, moon phase calculation, image edge detection, WAV tremolo modulation, JSON deep merging, Markdown table formatting, image hue shifting, WAV noise gating, PPI/print-size calculations, CSV transposition, image thresholding, WAV compression, HMAC calculation, JSON Patch application, sleep cycle planning, cooking measurement conversion, image embossing, WAV colored noise generation, line ending conversion, fuel economy conversion, Bacon cipher encoding, image dithering, WAV bitcrushing, text wrapping, text cleaning, APCA contrast calculation, Julian date conversion, image noise generation, WAV ring modulation, Shamir secret sharing, Gray code conversion, image bloom, WAV distortion, query string/JSON conversion, shell quoting/splitting, Polybius square encoding, chromatic aberration, WAV chorus, frequency conversion, Braille conversion, image oil paint filtering, WAV stereo widening, HTML meta tag generation, glob pattern testing, image swirling, WAV limiting, power conversion, secure random byte generation, JSON Pointer evaluation, A1Z26 encoding, image color replacement, WAV flanging, robots.txt generation, timezone meeting planning, image channel mixing, WAV filtering, CSV joins, torque conversion, Markdown-to-plain-text stripping, basic auth header generation, image halftoning, WAV reverb, data rate conversion, HTML-to-JSX conversion, subtitle SRT/WebVTT conversion, image color inversion, WAV vocal removal, data size conversion, CSS box-shadow generation, text summarization, image color balancing, WAV phasing, speed conversion, sunrise/sunset calculation, color shade generation, CSP header generation, conventional commit building, pressure conversion, secret scanning, markdown link extraction, WAV vibrato, Crockford Base32, EditorConfig generation, .htaccess redirects, image channel extraction, tap code, energy conversion, WAV auto-panning, CSS flexbox generation, image histogram equalization, WAV 3-band EQ, URL safety analysis, zodiac sign lookup, CSS text-shadow generation, subtitle time shifting, IEEE 754 conversion, OKLCH color conversion, angle conversion, ASCII table lookup, image color tinting, password policy checks, WAV ping-pong delay, temperature conversion, CSS grid generation, text reversing, image curve adjustment, WAV phase inversion, paper size conversion, CSS filter generation, SRI hashing, image median filtering, WAV stereo balancing, time unit conversion, sitemap generation, Base36 encoding, Gaussian blur, frequency sweep generation, recovery code generation, CSS keyframe generation, smart quote conversion, image solarization, WAV reverse reverb, flow rate conversion, security header generation, text repeating, image color quantization, WAV stereo analysis, density conversion, Docker command generation, countdown calculation, CORS header generation, image channel swapping, random picking, annotation export, nginx config generation, text alignment, image circle cropping, WAV dithering, and calendar generation, gitattributes generation, line numbering, image reflection, WAV spectrum analysis, and ISO 8601 duration conversion, systemd unit generation, Unicode text styling, image drop shadows, WAV silence insertion, and OpenSSL command generation, SSH config generation, text truncation, image color splash effects, WAV envelope shaping, and recurring date generation, dockerignore generation, number extraction, image motion blur, WAV dynamics analysis, and security.txt generation, Dockerfile generation, GitHub badge generation, text similarity comparison, image chroma keying, and WAV silence detection, Docker Compose generation, character frequency analysis, image spotlight blurring, WAV crossfading, and timecode conversion, Makefile generation, whitespace visualization, image aspect padding, WAV pitch shifting, and XOR ciphering, Git config generation, Markdown escaping/unescaping, image pixel sorting, WAV time stretching, and fraction conversion, database connection URI building, line range extraction, image tilt-shift blurring, WAV spectrogram rendering, and percentage calculations, Git hook script generation, filename sanitization, image pencil sketching, WAV tempo detection, and comment stripping, systemd timer generation, unified diff generation, image CRT effects, WAV key detection, and palette contrast auditing, Kubernetes manifest generation, template rendering, image comic filtering, UUencode/Uudecode, and license generation, conventional commit validation, line length checking, image pixel art, JSON secret redaction, and WAV metronome generation, SQL SELECT generation, sentence splitting, WAV click removal, number formatting, and affine ciphering, changelog generation, duplicate word detection, image kaleidoscoping, words-to-number parsing, and Baudot encoding/decoding, package.json generation, leet speak translation, image fisheye distortion, WAV de-essing, and Bifid ciphering, tsconfig generation, zalgo text generation, image wave distortion, WAV notch filtering, and Excel column conversion, Mermaid flowcharting, anagram finding, CSS color extraction, image glitching, and WAV stuttering, ICS event generation, Kubernetes secret generation, text shuffling, Morse audio generation, and image grid overlaying, Enigma machine simulation, IBAN validation, vCard generation, SQL DDL inference, and OTP auth URI generation, JSON-to-Go struct generation, CSV-to-XML conversion, color blindness palette simulation, payment card validation, and ICS event parsing, MP3 CUE splitting, Roman numeral arithmetic, image tiling, OpenAPI endpoint extraction, HTML table/JSON conversion, ADFGX ciphering, Dockerfile linting, zero-width steganography, biorhythm calculation, Chinese numeral conversion, Trifid ciphering, Hijri date conversion, decibel conversion, MAC address analysis, subtitle merging, Hamming coding, entropy analysis, Maya calendar conversion, tire size comparison, text banner rendering, shell script linting, unified diff applying, single-byte XOR cracking, AWG wire gauge conversion, Japanese era conversion, magic byte identification, Nihilist ciphering, screen size calculation, CSV validation, JSON-to-Rust generation, hash identification, Base58Check encoding/decoding, HTML-to-text conversion, shoe size conversion, and JSON-to-Python dataclass generation, UTF-16/UTF-32 conversion, email header analysis, OpenAPI-to-Markdown docs, Markdown-to-LaTeX conversion, and date range overlap calculation, Bech32 encoding/decoding, CSV-to-Markdown tables, JSON-to-Kotlin generation, Bitcoin unit conversion, and SPF/DMARC validation, Hebrew date conversion, Bencode codecs, OpenAPI-to-cURL generation, Markdown-to-BBCode conversion, and image LSB steganography, subtitle cue splitting, JSON-to-C# generation, PEM/DER conversion, Intel HEX codecs, sidereal time calculation, CSV-to-YAML conversion, S-Record codecs, TLS cipher suite lookup, ring size conversion, and Easter date calculation, JSON-to-Java records, PGP ASCII armor, VLQ/varint codecs, Jalali date conversion, and oven temperature conversion, JSON-to-SQL INSERT generation, Markdown-to-AsciiDoc conversion, CBOR encoding/decoding, Ethiopian date conversion, and file type verification, OpenAPI TypeScript generation, confusable detection, CRC-8/16 checksums, pregnancy due dates, and video bitrate estimation, regex explanation, YAML-to-CSV conversion, DTMF WAV generation, Discord timestamp formatting, and WPA PSK derivation, YAML-to-TOML conversion, JSON Schema-to-TypeScript generation, RC4 encryption/decryption, MIDI note conversion, and UUID inspection, CIDR merging, JWK inspection, tempo and delay calculation, mojibake repair, and RF wavelength calculation, Git conflict resolution, XXTEA ciphering, Protobuf wire decoding, GPL palette conversion, and room mode calculation, JSON-to-Zod generation, Markdown-to-reStructuredText conversion, FNV/MurmurHash calculation, gear ratio speed calculation, Coptic date conversion, Hill ciphering, CSV delimiter conversion, DKIM record validation, wavelength-to-color conversion, and GraphQL-to-TypeScript generation, Markdown-to-Org-Mode conversion, JSON-Schema-to-Zod generation, MTA-STS validation, sRGB/CIELAB conversion, and MIDI file inspection, Scrypt key derivation, Java properties conversion, CSS clamp generation, image border trimming, and Scytale ciphering, JSON-to-Swift code generation, Markdown-to-MediaWiki conversion, CAA validation, US federal holiday calculation, and Autokey ciphering, HKDF key derivation, DTMF decoding, subtitle plain-text extraction, JSON-to-PHP class generation, and image background flattening, Markdown-to-Typst conversion, MessagePack encoding/decoding, SHA-3/Keccak hashing, image convolution filtering, and JSON-to-GraphQL schema generation, JSON-to-C++ struct generation, Org-mode-to-Markdown conversion, BLAKE2b hashing, developer timestamp conversion, image overlay compositing, JSON-to-Ruby class generation, AsciiDoc-to-Markdown conversion, ChaCha20 encryption, MIDI-to-CSV export, GPS coordinate/geohash conversion, Poly1305 authentication, reStructuredText-to-Markdown conversion, MIDI-to-WAV rendering, radiation unit conversions, gzip compression, ChaCha20-Poly1305 AEAD encryption, Markdown/Jira wiki conversion, CSV-to-MIDI creation, wind chill/heat index calculations, WiFi QR generation, Snowflake ID generation/decoding, TOML formatting, MIDI transposition, BBCode-to-Markdown conversion, and dew point/humidity calculations, BLAKE3 hashing, resistor color-code decoding/encoding, GPX track analysis, CRC-32C/CRC-64 checksums, and LaTeX-to-Markdown conversion, Ed25519 signing/verification, Argon2id hashing, LZ4 block compression, AIFF/WAV audio conversion, and PNG chunk inspection, AES-GCM encryption, FLAC metadata inspection, XML/YAML conversion, ASN.1 DER inspection, and GIF frame inspection, bcrypt password hashing, RSS/Atom feed conversion, LZW compression, MP4 atom inspection, and LRC lyric conversion, Huffman coding, ASS/SRT subtitle conversion, WebP RIFF inspection, ADTS AAC frame inspection, and TAR archive inspection, X25519 key exchange, Ogg inspection, TIFF IFD inspection, ZIP inspection, and Markdown front matter conversion, ELF binary inspection, PE inspection, Java class inspection, SQLite inspection, and ICO/CUR inspection, Mach-O inspection, WebAssembly inspection, BMP inspection, MIME email parsing, and SM4 encryption, DEX inspection, JPEG segment inspection, SM3 hashing, BSON codec, and PSD inspection, AXML inspection, OLE2 inspection, MBOX parsing, Fernet encryption, and ICNS inspection, binary plist inspection, PCAP inspection, NBT inspection, QOI inspection, and TGA inspection
- App smoke test, PDF Toolkit sections/tools, and route/title consistency across all
  registered tools including Scan to PDF

CI (`.github/workflows/ci.yml`) runs on every push and pull request:

1. **Analyze and test** — formats `lib`/`test`, analyzes, and runs tests.
2. **Build signed Android release** — builds APK and AAB for `main`, tags, and manual
   dispatches.
3. **Publish GitHub release** — pushing a `v*` tag publishes the APK and AAB as a
   GitHub release.

## Project Structure

```text
dexor/
├── lib/
│   ├── app.dart                    # App shell, routing, theme, shortcuts
│   ├── main.dart                   # Entry point; loads persisted settings
│   ├── core/
│   │   ├── models/                 # Tool metadata model
│   │   ├── registry/               # ToolRegistry (662 tools, search, lookup)
│   │   ├── routing/                # Named route generation
│   │   ├── services/               # File pick/share/open helpers
│   │   ├── settings/               # Persistent AppSettings
│   │   ├── theme/                  # Material 3 light/dark themes
│   │   └── widgets/                # Shared editor, split pane, palette, frame
│   └── features/
│       ├── audio/                  # MP3 cutter, merger, splitter, tags, cover art, looper, info, WAV tools
│       ├── colors/                 # Palette, contrast, gradient, Tailwind
│       ├── datetime/               # Unix, cron, timezone, duration
│       ├── developer_tools/        # JSON, Base64, URL, Regex, JWT, YAML, CSV, models, Diff, UUID
│       ├── encoding_tools/         # Hex, binary, Unicode escape, Morse
│       ├── home/                   # Dashboard and navigation
│       ├── image/                  # Image tools and core processing utilities
│       ├── pdf_tools/              # Offline PDF toolkit and services
│       ├── preferences/            # Settings, export/import, about
│       ├── security/               # Hashers, passwords, certificate inspector
│       ├── text_data/              # Hasher, markdown, diff, case, tokens, etc.
│       └── tools/                  # Fallback/placeholder screen
├── test/                           # Unit and widget tests
├── tool/                           # Android signing setup script
├── .github/workflows/ci.yml        # CI/CD pipeline
└── android/ ios/ web/ linux/ macos/ windows/   # Platform projects
```

## Privacy & Offline First

- Every utility processes data locally on-device.
- No external APIs, CDNs, or network calls are required at runtime.
- Settings, favorites, and recent history are stored locally.
- Files you pick are read from local storage and results are written where you
  choose or share through the operating system.

## Contributing

Contributions are welcome!

1. Fork the repository and create a feature branch:
   ```bash
   git checkout -b feat/my-tool
   ```
2. Make your change, format, analyze, and test:
   ```bash
   dart format lib test
   flutter analyze
   flutter test
   ```
3. Add a new tool to `ToolRegistry` and `AppRouter` if applicable, and keep the
   route/title consistency test passing.
4. Commit with a clear message and open a pull request describing the change.

Please report bugs and feature requests through
[GitHub Issues](https://github.com/umairahmadx/dexor/issues). Do not include
sensitive personal files in bug reports.

## License

Dexor is released under the [MIT License](LICENSE).
