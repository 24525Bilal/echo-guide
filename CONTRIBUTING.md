# Contributing to Echo Guide

If a direction sounds wrong, the most useful detail is where you expected to hear it. Which route did you choose? What was the last instruction you heard? If you use a screen reader, tell us what it announced and where focus moved.

You can [file an issue](https://github.com/24525Bilal/echo-guide/issues/new) with just that information. Use fictional locations and leave out recordings or private floor plans. See [SECURITY.md](SECURITY.md) for sensitive reports.

## Making a change

Pick a [small task](ROADMAP.md) or bring your own. If you're changing the map format or when the app speaks, describe the proposal in an issue first so we can discuss how it affects existing routes.

Branch from `dev` in your fork and open a pull request against `dev`. Use a short branch name such as `feature/map-editor` or `fix/position-accuracy`. Maintainers promote tested changes from `dev` to `main` through a release pull request. Both branches require the Flutter and Django checks to pass and all review conversations to be resolved.

[Good first issues](https://github.com/24525Bilal/echo-guide/labels/good%20first%20issue) are small, self-contained changes. [Help wanted](https://github.com/24525Bilal/echo-guide/labels/help%20wanted) includes accessibility reviews. Use [Discussions](https://github.com/24525Bilal/echo-guide/discussions) to compare approaches before writing code.

For a bug fix, add a test that reproduces the problem. For a change to spoken guidance, include the old and new wording in the pull request so reviewers can compare them.

### Flutter

Run these checks in `app/`. To work on route progress alone, start with `flutter test test/navigation_service_test.dart`.

```sh
flutter pub get --enforce-lockfile
flutter analyze --no-fatal-infos
flutter test
```

Format the Dart files you edit with `dart format`. Pull requests run analysis and tests. For an installable Android preview, open **Actions → Checks → Run workflow**, select the branch and enable **Build a debug APK after the Flutter tests**. The `android-debug` artifact stays available for seven days. This does not publish a release.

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
