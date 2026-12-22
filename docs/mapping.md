# Map one floor

Start with a fictional floor plan and a [local Django server](development.md). To practice, draw an entrance, a lobby and a reception desk. Leave space between the labels. Don't upload a real plan, camera image or location record to a public issue.

## Set the scale

1. Choose **Building mapper**, then **New Building**. Give the building a distinct name. In **Manage Buildings**, open it and choose **Add Floor**.
2. Name the floor and select the plan image. Open the floor editor. If a plan has already been saved, open it from the floor list.
3. Choose **Calibrate scale**. Select two points whose real distance you know, then enter that distance in metres. Verify another known distance before drawing the rest of the paths. Use the same screen size and orientation while editing. The editor stores screen coordinates.

## Draw the route

Tap each place on the plan. Give the entrance, lobby junction and reception desk different names. Choose **Switch to Path mode**, then tap the entrance followed by the lobby. Check the distance and direction, then create the path. Repeat from the lobby to Reception.

Only mark **Verified step-free** when the route has been checked. Leave it off for an unknown path. Stair segments are always excluded from step-free routes. Tap a path below the map to change its flag before saving. A step-free flag says nothing about door width, slopes or surface condition. Older maps may contain default flags that need review.

Save to the server. Reopen the building and check that the floor has three places and two paths. Undo and clear affect new additions. Existing places keep their server IDs and recorded readings.

## Check the map

Open the building's map endpoint and check each path's endpoints and `is_accessible` value. The route engine treats paths as bidirectional. Avoid one-way passages and independently check turn directions in both directions. The floor editor connects places within one floor. Cross-floor links in the bundled building come from the [seed command](../backend/buildings/management/commands/seed_data.py).

For an authorized test site, use **Record Magnetic Data** at each landmark. Repeated readings should be distinguishable from those at nearby landmarks. If the app cannot place you reliably, stop and review the recordings. Never rely on the sample data for a real trip.

[Prepare a supervised pilot](pilot.md) before testing outside the simulator.
