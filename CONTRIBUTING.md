# Contributing to Echo Guide

If a direction sounds wrong, the most useful detail is where you expected to hear it. Which route did you choose? What was the last instruction you heard? If you use a screen reader, tell us what it announced and where focus moved.

You can [file an issue](https://github.com/24525Bilal/echo-guide/issues/new) with just that information. Use fictional locations and leave out recordings or private floor plans. See [SECURITY.md](SECURITY.md) for sensitive reports.

## Making a change

Pick a [small task](ROADMAP.md) or bring your own. If you're changing the map format or when the app speaks, describe the proposal in an issue first so we can discuss how it affects existing routes.

Work on a branch in your fork. For a bug fix, add a test that reproduces the problem. For a change to spoken guidance, include the old and new wording in the pull request so reviewers can compare them.

### Flutter

Run these checks in `app/`. To work on route progress alone, start with `flutter test test/navigation_service_test.dart`.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
```

Format the Dart files you edit with `dart format`. For Android changes, also run `flutter build apk --debug --no-pub`. Our [CI workflow](.github/workflows/checks.yml) uses JDK 21.

### Django

Follow the [backend setup](docs/development.md), then run these commands in `backend/` with the virtual environment active.

```sh
python manage.py check
python manage.py makemigrations --check --dry-run
python manage.py migrate
python manage.py test
```

Include migrations with model changes. If you change the map response, check that Flutter can still open the [bundled map](app/assets/demo.json).

Please follow the [code of conduct](CODE_OF_CONDUCT.md). Only submit work you have permission to share under the [MIT license](LICENSE). Credit any third-party code and include its license.
