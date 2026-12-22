# Development guide

You'll need Python 3.13 for the API and Flutter 3.50.3 for the app. If you're only trying the [offline demo](../README.md#try-the-demo), you can skip the server setup.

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

## Visitor maps

Run migrations before opening the directory editor. The editor reads and replaces a floor's pins at `/api/floors/<id>/directory/`. Each pin uses fractions of the image width and height measured from the top left. Send the current `floor_plan_image` path when saving. A 409 means the plan is missing or changed. Reload before placing pins again.

The visitor view reads listed floors from `/api/buildings/<id>/directory/`. The [directory tests](../app/test/directory_test.dart) use fictional buildings. The Django tests upload a temporary plan and check listing, invalid coordinates and image replacement.

## Following a route through the code

For **Voice navigation**, use **Speak a command** and say “Take me to Reception” or select a destination from the list. Say “Avoid stairs” before requesting a route, or use the step-free switch. To repeat an instruction, say “Repeat”. To finish, use “Confirm arrival” only after independently checking the location. Saying “No” at that prompt pauses the route. Say “Resume from Ground Lobby” only if you can verify you are at that landmark. Say “Cancel” to stop. Voice commands are in English.

The app pauses after 15 seconds without a match for the current or next stop. A magnetic match must beat the next candidate by at least 0.5 µT. The camera matcher requires a similarity gap of 0.03. These are provisional thresholds for testing. They haven't been validated across buildings or phone models.

On Windows, if Kotlin reports that source and cache files are on different drives, set `$env:GRADLE_OPTS='-Dorg.gradle.project.kotlin.incremental=false'` for the build session before running Flutter.

The [Django serializers](../backend/buildings/serializers.py) group each building by floor. A node is a place on the map, such as Reception. An edge connects two places and records the distance in steps. For a staircase, look for the edge on the floor where it starts.

Flutter reads that response into a [Building](../app/lib/models/building.dart). The [navigation service](../app/lib/services/navigation_service.dart) joins the floors into a single graph and searches in both directions. It ignores edges with missing endpoints.

For the demo, open [the saved response](../app/assets/demo.json) and find Ground Lobby. The first leg takes 15 steps. You can reach the lobby by counting all 15 or by matching its waypoint. Both events finish the same leg, so a second lobby match should leave you there. The [route tests](../app/test/navigation_service_test.dart) cover that case.

The [original project notes](archive/) describe earlier designs and proposed features. Some use the working name NavAid.
