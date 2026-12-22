# Single-floor pilot

**Status: planned.** No field results have been collected. The first session is an observation exercise. A guide leads the trip and an observer compares the app's instructions with the actual route. The app must not direct anyone's movement.

## Seated Android accessibility check

Run this before walking a route. Use a test phone with TalkBack and a fictional building. Record the device, Android and TalkBack versions, text size, build number and pass or fail for each step. Repeat at the largest supported text size.

1. Starting at Home, swipe through the controls. Check that the mapper, building picker, voice navigation and demo have distinct names. Double-tap to enter a screen and use Back to return.
2. In the building picker, enter a printed code without granting camera access. Check that TalkBack announces an invalid code and that you can correct it. With a second device displaying the QR, repeat using the camera.
3. Search Cedar Hospital for “heart”. Confirm that the department and floor can be identified from the list without reading the plan. Confirm that clearing the search restores the list.
4. In the offline demo, simulate signal loss. Check that the pause and resume controls can be found without vision. Reject arrival once, then confirm. Note any repeated or interrupted announcements.
5. With a guide present, check whether **Stop listening**, **Repeat** and **Cancel** work while TalkBack is speaking. Stop if spoken instructions overlap or a control cannot be reached.

Record focus order, the exact announcement and what you expected in [issue #8](https://github.com/24525Bilal/echo-guide/issues/8). Leave untested steps marked pending.

## Before the session

Get permission to use the floor and record any map data. Explain what the phone captures, who can access it and when it will be deleted. Get consent from everyone involved. Keep personal identifiers, real plans, recordings and precise locations out of the public repository.

Use one quiet, familiar floor. Choose a start point, a junction and three identifiable destinations. Exclude stairs, moving doors, traffic and restricted areas. Agree on a stop signal. Bring a sighted guide, a separate observer and the participant's usual mobility aids. Rehearse seated first. Stop immediately on request, unexpected hazards, disorientation, missed turns or incorrect guidance. Record the stop before discussing a retry.

## Route sheet

Assign local codes to the landmarks. Keep the key on site. Replace these example routes with approved equivalents and note the expected direction and distance for every segment.

| Route | Start | Destination | What to observe |
| --- | --- | --- | --- |
| A | Entrance | Reception | A straight segment and the first arrival prompt |
| B | Entrance | Office via lobby | Whether the turn prompt comes before, at or after the junction |
| C | Entrance | Meeting room via lobby | A second direction from the same junction and a distinct destination |

Run each route twice per device if conditions allow. At each landmark, record the estimated location and measure the distance between the indicated point and the actual landmark in metres. Leave the distance blank when no estimate is available. Record every missed turn, early arrival prompt, loss of position and intervention.

Test signal loss and rejected arrival **while seated** in the simulator. Confirm that steps stop advancing, a known location can restart the route and cancellation returns to the previous screen. For TalkBack, check focus order, the destination selector, each action label and whether announcements overlap speech. Repeat with large text.

## Scorecard

Copy the tables into a private session log. Use a fresh row even for an aborted attempt.

| Run ID | Device / build | Route | Expected turns | Missed turns | Early arrival prompts | Interventions | Finished, stopped or assisted |
| --- | --- | --- | --- | --- | --- | --- | --- |
| | | | | | | | |

| Run ID | Landmark code | Estimated code or unknown | Error (m) | Prompt timing | Reason for pause or stop |
| --- | --- | --- | --- | --- | --- |
| | | | | | |

Report counts alongside rates. Divide unassisted completions by all attempts, including stops. Divide missed turns by turns actually encountered. Report the median and largest measured error alongside the number of unknown readings. Count early arrival prompts separately even when the participant rejected them.

Review every incident before any further session. A small pilot cannot establish independent travel safety. Share only an anonymized summary in [issue #11](https://github.com/24525Bilal/echo-guide/issues/11).
