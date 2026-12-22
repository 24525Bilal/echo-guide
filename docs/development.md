# Development guide

Use Flutter 3.50.3 and Python 3.13 to reproduce the development checks. The [offline demo](../README.md) works independently of Django.

## Local backend

From the repository root, create an isolated environment.

```sh
cd backend
python -m venv venv
```

Activate with `.\venv\Scripts\Activate.ps1` in PowerShell or `source venv/bin/activate` on macOS and Linux. Then run

```sh
python -m pip install -r requirements.txt
python manage.py migrate
python manage.py seed_data
python manage.py runserver 127.0.0.1:8000
```

The development database is SQLite. The seed command adds **Tech College - Main Block** with two floors, 15 nodes and 14 edges. A building with that name is preserved on subsequent runs. The command prints the map URL with the actual building ID.

Open [the building list](http://127.0.0.1:8000/api/buildings/) and use the ID from the response in `/api/buildings/<id>/map/`. Use only fictional data for development. Keep the development server local.

## Connect Flutter

In another terminal run `flutter run` from `app/`. The default Android emulator endpoint is `http://10.0.2.2:8000/api`. For a USB-connected Android device with USB debugging enabled and Android platform tools installed, use

```sh
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
```

Include the final `/api` without a trailing slash. Restart the app after changing the compile-time value. If maps are stale, check the server and the app's local map cache. Voice and positioning depend on device permissions and hardware.

## Data flow

1. Django serializes each building as floors with nodes and outgoing edges. A node identifies its floor. A cross-floor edge belongs to the floor of its starting node.
2. Flutter decodes [the building](../app/lib/models/building.dart). The navigation service combines the floors, ignores edges with missing endpoints and searches a bidirectional graph using step costs.
3. The live screen consumes step events and position estimates. Only the next matching waypoint can advance a route. A manual skip cannot finish the last segment.
4. The simulator injects these same events into its own navigation service. Its fixture is a saved response from a freshly seeded database. When changing the API, compare that response with the fixture and test both clients.

## Earlier design documents

The numbered documents and integration plan record the hackathon design, team roles and proposed features. Use this guide and the repository README for current setup and behavior. The earlier documents include planned capabilities such as obstacle detection.
