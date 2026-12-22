# Echo Guide

Echo Guide is an experimental indoor navigation app for blind and low-vision people. It combines a building map with spoken directions, step counting, magnetic measurements and visual matching. Contributors can edit maps in Flutter and share them through a Django API.

**Pre-alpha.** Position estimates can be wrong. Step counts can finish a route before you reach the destination. Obstacle detection and independent arrival verification are not available. Use the seated demo for evaluation. Do not rely on Echo Guide for independent travel.

## Try a route in five minutes

With Flutter 3.50.3 and an Android emulator or connected device, run these commands from a checkout of this branch.

```sh
cd app
flutter pub get
flutter run
```

Choose **Try offline demo**. The bundled two-floor map comes from the Django sample building. No account, server, camera or sensor readings are needed for the simulation.

1. Select **Simulate one step** to reduce the remaining distance from 25 steps to 24.
2. Select **Simulate waypoint** to reach Ground Lobby. The next instruction turns left toward Reception.
3. Select **Simulate waypoint** again to finish, then **Restart demo** to return to Main Entrance.

Without a device, run `flutter test` from `app/` to exercise the same flow.

## Explore the project

| Area | Start here |
| --- | --- |
| Route planning and progress | [Navigation service](app/lib/services/navigation_service.dart) and [tests](app/test/navigation_service_test.dart) |
| Offline simulation | [Demo screen](app/lib/screens/demo_screen.dart) and [sample map](app/assets/demo.json) |
| Voice commands and estimated position | [User screens](app/lib/screens/user) and [services](app/lib/services) |
| Map editing and recording | [Admin screens](app/lib/screens/admin) |
| Building API and migrations | [Django buildings app](backend/buildings) |
| Run the API and understand map data | [Development guide](docs/development.md) |

**User Mode** uses experimental positioning and speech. **Admin Mode** includes map editing and fingerprint recording. Both use a configured backend. The sample building illustrates the map format. Its synthetic data cannot locate you in a real building.

## Contribute

Start with [CONTRIBUTING.md](CONTRIBUTING.md) and the [roadmap](ROADMAP.md). We welcome accessibility feedback, test cases and documentation improvements alongside code. Read the [community guidelines](CODE_OF_CONDUCT.md) and [reporting policy](SECURITY.md) before sharing recordings or location details.

Echo Guide began at Innovate 2.0 2026. The project is distributed under the [MIT License](LICENSE).
