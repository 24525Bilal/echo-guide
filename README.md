# Echo Guide

Echo Guide gives spoken directions inside mapped buildings. We're building it for blind and low-vision people. You can try it on a short route from a college entrance to the reception desk.

The hard part is knowing when to say “turn left.” The app counts steps and compares camera images and magnetic readings with observations recorded along the route. If the step count is off, it can announce a turn too early or miss it entirely.

**Echo Guide is a prototype.** It can't detect obstacles or verify that you've arrived. Please don't rely on it for independent travel.

## Try the demo

The demo starts with a 25-step route on a [sample college map](app/assets/demo.json). You can try it while seated, without setting up a server or granting camera access.

With Flutter 3.50.3 and an Android device or emulator ready, run the following from the repository root.

```sh
cd app
flutter pub get
flutter run
```

Choose **Try offline demo**. Tap **Simulate one step** to see the count change. Then tap **Simulate waypoint** to reach Ground Lobby. You should get a left turn and ten more steps to Reception. Tap **Simulate waypoint** again. The counter reaches zero, but the trip stays open until you choose **Confirm arrival**. Choose **I’m not there** to pause instead.

Try **Room 301** with **Step-free route** turned on. The sample building has stairs but no lift, so the app tells you when it can't find a route.

<p>
  <img src="docs/media/home.png" width="29%" alt="Start screen with offline demo, voice navigation and building mapper">
  <img src="docs/media/lobby.png" width="29%" alt="Ground Lobby, turn left and walk ten steps toward Reception">
  <img src="docs/media/arrival.png" width="29%" alt="Arrival check with options to confirm or report that you are not there">
</p>

[Watch the Android walkthrough](https://github.com/24525Bilal/echo-guide/releases/download/v0.1.0-alpha.1/echo-guide-demo.mp4) · [Android pre-release](https://github.com/24525Bilal/echo-guide/releases/tag/v0.1.0-alpha.1)

If you don't have a device handy, `flutter test test/demo_screen_test.dart` runs the same trip from the start screen.

## Working on Echo Guide

The demo and live navigation share the [routing code](app/lib/services/navigation_service.dart). The demo supplies the steps and location matches, so you can reproduce a missed turn without walking the route.

To edit a building, [run the Django API](docs/development.md) and open the [Building mapper](docs/mapping.md). **Voice navigation** loads the map and listens for a destination. The sample map is fictional and won't tell you where you are in a real building.

Read [Contributing](CONTRIBUTING.md) for tests and bug reports. The [project board](https://github.com/users/24525Bilal/projects/2) tracks the [prototype milestone](https://github.com/24525Bilal/echo-guide/milestone/1). Use [Discussions](https://github.com/24525Bilal/echo-guide/discussions) for design questions and [the pilot guide](docs/pilot.md) to plan supervised evaluations.

Echo Guide started at Innovate 2.0 in 2026. [MIT license](LICENSE).
