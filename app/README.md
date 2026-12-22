# Echo Guide for Android

[Run the demo](../README.md#try-the-demo) to try a route without a backend. For **Voice navigation** and **Building mapper**, [connect to a local Django server](../docs/development.md).

The [demo screen](lib/screens/demo_screen.dart) creates its own [navigation service](lib/services/navigation_service.dart). You can change the simulated route there without touching live sensor state. The [widget test](test/demo_screen_test.dart) follows the trip through arrival and restart.
