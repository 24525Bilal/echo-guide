# What we're working on

## More routes in the demo

Right now the demo always ends at Reception. We'd like to let people choose a destination on another floor. That would give us a way to try a route with stairs, request a step-free alternative and hear what happens when there isn't one.

Two small places to start are the return trip and large text.

- Add a [routing test](app/test/navigation_service_test.dart) for the trip back. From Reception, the route should pass through Ground Lobby and end at Main Entrance after 25 steps.
- Try the [demo screen](app/lib/screens/demo_screen.dart) on a narrow display with text set to 200%. Check that you can read the whole instruction and reach each button without reducing the text size.

We also need a test that compares a fresh Django map export with the [example Flutter reads](app/assets/demo.json). Today it's possible to change the API and leave the demo working against an outdated file.

## When the app loses its place

What should Echo Guide say if the step count suggests you've reached Reception, but the last reliable location match was in the lobby?

Before supervised trials, we need a way to pause directions, explain the uncertainty and let the user confirm their location or cancel. We want to test that flow with TalkBack and VoiceOver, including what happens when a new instruction interrupts speech.

Field testing also needs an agreed process for consent, permission to map a building and deletion of recorded data. We'll keep using fictional maps for public examples.
