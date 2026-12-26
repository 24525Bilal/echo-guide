# Map one floor

Start with a fictional floor plan and a [local Django server](development.md). To practice, draw an entrance, a lobby and a reception desk. Leave space between the labels. Don't upload a real plan, camera image or location record to a public issue.

## Make a searchable floor plan

1. Tap the building icon at the top right of the home screen. Sign in or choose **Create a mapper account**. Use **New Building**, save it and open it under **Manage Buildings**.
2. Choose **Add Floor**, enter the floor name and number and upload a plan from the gallery. Use a fictional image on the development server.
3. Expand the floor and open **Visitor directory**. Tap the plan at the pharmacy counter. Enter “Pharmacy” and add search terms such as “prescriptions” and “medicine”. Tap **Done**.
4. Tap a pin to edit its name. To move it, use the move button next to the place in the list, then tap its new position.
5. Turn on **List this floor for visitors** and choose **Save directory**. From the home screen, tap **Choose a building**, select your building and search for “medicine”. Check the pin against the plan. Pinch to zoom.

Leaving the switch off saves a draft. Replacing the plan removes the directory pins and unlists the floor. Only the owner can edit that building in the app. Unlisting stops new downloads of the plan. It cannot remove copies someone has already saved.

## Draw a path for visitors

1. In **Visitor directory**, choose **Draw path** below the destination. If the control is missing, check that the API [supports paths](development.md#paths-on-a-floor-plan).
2. Name a starting point on that floor, such as “Main entrance” or “Lifts”. Tap its location, then tap each turn in order. The editor connects the last point to the destination pin.
3. Check the entire line against the plan. Use **Undo point** to fix a turn or **Start over** to retrace it. Choose **Apply path**, then **Save directory**.
4. Open the listed floor as a visitor and select the destination. Check the starting point and use the switch below the plan to hide or show the path. After moving a pin, review the final segment again.

Each preview covers one floor and one fixed starting point. It does not estimate a visitor’s location or check for obstacles. A destination without a drawn path shows only its pin. To remove a path, choose **Edit path**, **Remove path**, then confirm and save the directory.

## Share a visitor code

Under **Manage Buildings**, expand your building and choose **Visitor code**. Put the QR image, its ten-character code and the building name together on the sign. Check that at least one floor is listed. Anyone with the app connected to this server can browse the same public directory without the code.

On a visitor phone, open **Choose a building** and select **Scan or enter a code**. Choose **Scan QR code** or type the ten characters and tap **Find building**. Check the building name before using the map. A code selects a building, not your current position.

You can stop here for a visual directory. To support spoken directions, continue with the route editor.

## Set the scale

1. Choose **Building mapper**, then **New Building**. Give the building a distinct name. In **Manage Buildings**, open it and choose **Add Floor**.
2. Name the floor and select the plan image. Open the floor editor. If a plan has already been saved, open it from the floor list.
3. Choose **Calibrate scale**. Select two points whose real distance you know, then enter that distance in metres. Verify another known distance before drawing the rest of the paths. Use the same screen size and orientation while editing. The editor stores screen coordinates.

## Draw the route

Tap each place on the plan. Give the entrance, lobby junction and reception desk different names. Choose **Switch to Path mode**, then tap the entrance followed by the lobby. Check the distance and direction, then create the path. Repeat from the lobby to Reception.

Only mark **Verified step-free** when the route has been checked. Leave it off for an unknown path. Stair segments are always excluded from step-free routes. Tap a path below the map to change its flag before saving. A step-free flag says nothing about door width, slopes or surface condition. Older maps may contain default flags that need review.

Save to the server. Reopen the building and check that the floor has three places and two paths. Undo and clear affect new additions. Existing places keep their server IDs and recorded readings.

## Publish spoken routes

Under **Manage Buildings**, turn on **Publish spoken routes** only after reviewing every floor. This makes all stops, connections, instructions, positioning readings and visual descriptors available for download, including future edits. Plan images are controlled separately. Turn the switch off before working on private changes. Previously downloaded voice maps may remain on devices.

## Check the map

Open the building's map endpoint and check each path's endpoints and `is_accessible` value. The route engine treats paths as bidirectional. Avoid one-way passages and independently check turn directions in both directions. The floor editor connects places within one floor. Cross-floor links in the bundled building come from the [seed command](../backend/buildings/management/commands/seed_data.py).

For an authorized test site, use **Record Magnetic Data** at each landmark. Repeated readings should be distinguishable from those at nearby landmarks. If the app cannot place you reliably, stop and review the recordings. Never rely on the sample data for a real trip.

[Prepare a supervised pilot](pilot.md) before testing outside the simulator.
