# Echo Guide roadmap

## Next milestone · repeatable route testing

- **First contribution** · Add a reverse-route test from Reception to Main Entrance. Verify both waypoint order and total steps.
- **First contribution** · Test the demo at 200% text scale on a narrow display. Ensure every control remains readable and reachable.
- **Mapping** · Let demo users choose a destination and preview the floor changes before starting.
- **Routing** · Add a step-free preference. Test that a shorter stair route is excluded and that a missing alternative is clearly announced.
- **API** · Compare the bundled example against a fresh map export in CI so contract changes cannot silently break the simulator.

## Before supervised field trials

- Require confirmation for ambiguous buildings and destinations. Stop guidance on lost position and provide a spoken recovery flow.
- Separate estimated step completion from independently verified arrival. Test wrong turns, duplicate observations and sensor dropouts.
- Evaluate focus order, voice interruption and cancellation with TalkBack and VoiceOver users.
- Document consent, map permissions, image retention and deletion before collecting real-world data. Review third-party code provenance and licensing.

## Longer term

Measure positioning error across devices and buildings. Evaluate obstacle detection separately before advertising it. Publish the evaluation method and known limitations with any results.
