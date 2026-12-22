# Contributing to Echo Guide

Start with the [seated simulation](README.md) or [API setup](docs/development.md). For a first contribution, try a [roadmap task](ROADMAP.md). Describe a proposed change in an issue if it affects the map format, route decisions or spoken instructions.

## Pull requests

1. Fork the repository, branch from the latest main and keep the change focused.
2. Reproduce the behavior with a fictional map. Add a regression test for a bug or update the documentation for a setup change.
3. Run the relevant checks below. Commit migrations for model changes. Leave device logs, local addresses, virtual environments and generated builds out of Git.
4. Explain what changed, how to try it and what remains untested. Link the issue and describe the expected spoken output for changes to guidance.

### Flutter

From `app/` run

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
flutter build apk --debug --no-pub
```

The last command requires an Android SDK and JDK 21 as configured in CI. Format edited Dart files with `dart format`. CI fails on warnings and errors. Existing deprecation notices are informational.

### Django

From `backend/` with the virtual environment active run

```sh
python manage.py check
python manage.py makemigrations --check --dry-run
python manage.py migrate
python manage.py test
```

## Accessibility feedback

The demo works while seated. Mention your device, text scale, input method and screen reader if relevant. Describe the focus order, wording or interaction that caused difficulty. Avoid private maps, real routes, photos and recordings. Never ask someone to depend on experimental directions for travel.

Follow the [code of conduct](CODE_OF_CONDUCT.md). Only contribute work you have permission to share under the [MIT license](LICENSE). Identify third-party sources and their licenses in your pull request.
