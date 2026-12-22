# Working indoor navigation prototype

The [board](https://github.com/users/24525Bilal/projects/2) tracks the [v0.1.0 milestone](https://github.com/24525Bilal/echo-guide/milestone/1). The first pre-alpha is for trying the simulator and reporting problems. Spoken directions are in English.

## What you can test now

Try searching for “heart” in Cedar Hospital or “phones” in Market Hall. [Add a directory](docs/mapping.md) to a fictional building and check its pins in portrait and landscape.

In the offline route demo, choose a destination on either floor. Try the same trip with and without stairs. The route engine ignores paths marked inaccessible when step-free routing is on. The map still needs someone to verify those flags.

In the lobby, choose **Simulate signal loss**. Guidance should pause until you choose a known location. At Reception, reject the arrival prompt and check that the app lets you recover. Counting steps alone can no longer finish the trip.

## Before a field trial

- [Check TalkBack on Android](https://github.com/24525Bilal/echo-guide/issues/8). Test speech interruption, focus order and voice cancellation with a screen reader user.
- [Review indoor position estimates](https://github.com/24525Bilal/echo-guide/issues/2). The current thresholds reject close matches but haven't been calibrated across devices and buildings.
- [Review the mapping guide](https://github.com/24525Bilal/echo-guide/issues/12) with a fictional floor. Confirm that the map still shows the same paths and readings after editing.

## Supervised evaluation

Use the [route sheet and scorecard](docs/pilot.md) for the [single-floor pilot](https://github.com/24525Bilal/echo-guide/issues/11). The first measurements we need are missed turns, location error, premature arrival prompts and how often the guide intervenes. No field results are available yet.
