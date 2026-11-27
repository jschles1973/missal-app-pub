# Missal app (Flutter, Android)

The app itself. The spec is in [`../specs`](../specs); the build plan is [`../specs/tasks.md`](../specs/tasks.md).

## Layout (design §2)

```
lib/features  one folder per screen and its own widgets: today, mass, calendar, library, settings,
              silence (the auto-silence scheduler), about (CLAUDE.md rule 3)
lib/ui        widgets shared by two or more features, the splash; lib/ui/theme/tokens.dart is the one file for look and feel
lib/state     app state and settings (Riverpod)
lib/domain    calendar engine and Mass assembler, pure Dart (no Flutter imports)
lib/data      content packs (SQLite)
lib/platform  Android services: auto-silence, keep screen on
assets/fonts  EB Garamond and Source Sans 3, SIL Open Font License
```

## Commands

```
flutter pub get
flutter analyze
flutter test
flutter build apk --release     # installable file for testers
flutter build appbundle         # for Google Play
```

Every push runs these on GitHub Actions (`.github/workflows/app.yml`). Each build of
`main` is published as the **Latest build** pre-release (repo page → Releases), with the
APK attached, so it can be downloaded and installed straight from a phone.
