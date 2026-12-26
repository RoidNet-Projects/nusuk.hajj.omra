# nusuk_hajj_omra

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Content declarations

The fleet's bank gate (`bank_manifest.py`) checks that every JSON question bank under
`assets/` is declared as a category in an asset manifest. This app ships no question
banks: it ships `quran_pages.json`, `mutashabihat.json` and `tafsir.json`, none of
which has the shape the gate looks for. The gate therefore reports "no asset
manifest, nothing to check", which is correct here rather than a gap. Declaring this
content would need a manifest that names each asset and how `lib/` loads it.
