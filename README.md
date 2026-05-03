# cyantus' cycling computer

`cyantus' cycling computer` is a tactical dark-mode cycling computer built with SwiftUI, SwiftData, CoreLocation, and MapKit for iOS 17+. The app focuses on live ride tracking, route planning, consumable mileage tracking, nutrition reminders, and post-ride history review.

The design language is high contrast and utility-first: pure black surfaces, lime green accent color, large dashboard typography, and map-forward ride context.

## Core Features

### Ride Dashboard

- Displays live GPS speed in km/h with a large cycling-computer style readout.
- Tracks ride distance and elapsed ride time.
- Records the actual ridden route as a lime green polyline.
- Shows the rider's current location and heading on the map.
- Includes a follow-location button on the map so the rider can return to current-position tracking after manually dragging or zooming.
- Supports free map dragging and zooming without forcing the camera back on every GPS update.
- Saves valid ride sessions into history when the ride distance is at least 2.0 km.
- Adds ride mileage to Utility consumables when a ride has non-zero distance.

### Planner

- Supports automatic location or manually entered coordinates.
- Displays mock wind information for the active planning coordinate.
- Lets the user set a route search radius from 10 km to 200 km.
- Searches nearby scenic points of interest and ranks route candidates by closeness to the target distance.
- Uses Apple Maps directions for route distance and route geometry, with request limiting to avoid Directions throttling.
- Allows selecting a planned route and sends it to the Ride tab.
- Clears stale selected routes when the planning location or search results change.

### Planned Route Integration

- Ride displays the selected Planner route as a cyan planned route.
- Ride displays the actual recorded route as a lime green route.
- Planned and recorded routes are visually distinct, so the app can support lightweight navigation without full turn-by-turn guidance.
- Planned route progress is sliced as the rider moves along the selected route.
- If the current location moves outside the selected route's bounding circle plus a 5 km buffer, the selected route is cleared automatically.

### Wind Angle Logic

- Ride includes a wind angle panel for quick headwind/tailwind judgment.
- The app compares ride course and wind direction:
  - Less than 45 degrees: tailwind.
  - Greater than 135 degrees: headwind.
  - Otherwise: crosswind.
- Planner route cards also evaluate route bearing against wind direction.

### Utility: Consumable Tracking

- Tracks consumable bike parts such as chains, tires, and brake pads.
- Stores consumables with SwiftData.
- Each part has:
  - Name.
  - Current mileage.
  - Service threshold.
  - Last service date.
- Ride mileage is added to all consumables when a ride is stopped with non-zero distance.
- Consumable cards show progress toward service threshold.
- Progress turns red when mileage is near the threshold.
- Parts can be reset, deleted, or manually incremented with quick mileage buttons.

### Utility: Ride Timers

- Supports nutrition and pacing reminders during a ride.
- Timer modes:
  - Distance-based, for example every 10 km.
  - Time-based, for example every 20 minutes.
- Timers can repeat or trigger once per ride.
- Enabled timers appear in the Ride header.
- Multiple timers can be swiped horizontally in the Ride timer carousel.
- When a timer triggers, Ride shows a high-contrast in-app reminder banner and uses haptic feedback.
- Timer runtime state resets for every new ride; timer settings remain saved.

### History Timeline

- Adds a dedicated History tab.
- Shows valid ride sessions in reverse chronological order.
- Each ride card displays:
  - Date.
  - Start and end time.
  - Total distance.
  - Average speed.
  - A static map preview of the ridden route.
- History map previews use non-interactive SwiftUI Map with a lime green route polyline.
- Rides under 2.0 km do not create a history entry, but the app tells the user that the ride was only counted toward consumables.

## User Guide

### First Launch And Location Setup

1. Open the app on an iOS 17+ simulator or device.
2. Go to the Ride or Planner tab.
3. When location access is requested, allow "While Using the App".
4. In the simulator, use Xcode or Simulator location controls to provide a test location.
5. If location permission behaves unexpectedly, delete and reinstall the app or reset simulator privacy settings.

The app includes manual coordinate entry in Planner, so route planning can still be tested even when simulator location permission is unreliable.

### Starting And Stopping A Ride

1. Open the Ride tab.
2. Confirm the map and dashboard are visible.
3. Tap `Start`.
4. Ride or simulate movement with a GPX route in Xcode.
5. Watch speed, distance, elapsed time, and route polyline update.
6. Tap `Stop` when finished.

Stop behavior:

- `0 km`: no history entry and no consumable mileage update.
- `0 km < distance < 2.0 km`: consumable mileage is updated, but no history entry is created.
- `>= 2.0 km`: consumable mileage is updated and a ride history entry is saved.

### Planning A Route

1. Open the Planner tab.
2. Choose automatic location or manual coordinate entry.
3. If using manual coordinates, enter latitude and longitude, then apply the coordinate.
4. Adjust the search radius between 10 km and 200 km.
5. Tap `Find Scenic Routes`.
6. Review route cards sorted by closeness to the selected target distance.
7. Tap a route card to select it.
8. Switch to the Ride tab.

The selected route appears on the Ride map as a cyan planned route. Your actual movement appears as a lime recorded route.

### Reading Planned Route Behavior In Ride

- Cyan line: planned route selected from Planner.
- Lime line: actual route recorded during the current ride.
- Current location marker: your current GPS position.
- Follow-location button: re-centers the map on current location.

The app is not full turn-by-turn navigation. It is designed as a lightweight planned-vs-actual route overlay for cycling demos and MVP route following.

### Using Wind Angle

1. Open the Ride tab.
2. Adjust the wind direction slider in the Wind Angle panel.
3. The panel compares ride course against wind direction.
4. The label updates to tailwind, headwind, crosswind, or unknown.

The course depends on GPS movement. If the rider is stationary or the simulator has not produced course data, wind state may show as unknown.

### Tracking Consumables

1. Open the Utility tab.
2. Tap the `+` button.
3. Choose `Add Part`.
4. Enter part name, current mileage, and service threshold.
5. Save the part.

During future rides, stopped ride distance is added to each consumable. Use reset when a part is serviced or replaced.

### Adding Ride Timers

1. Open the Utility tab.
2. Tap the `+` button.
3. Choose `Add Timer`.
4. Enter a timer name, such as `Gel`, `Drink`, or `Salt`.
5. Choose `Distance` or `Time`.
6. Enter the interval.
7. Choose whether it repeats.
8. Save the timer.

Enabled timers appear near the top of the Ride tab. Swipe left or right to switch between multiple active timers.

### Reviewing History

1. Complete a ride of at least 2.0 km.
2. Tap `Stop`.
3. Open the History tab.
4. Review the timeline card for the ride.
5. Check date, ride time range, distance, average speed, and route preview.

Short rides under 2.0 km are intentionally not shown in History to avoid cluttering the timeline with accidental test starts or very short GPS samples.

## GPX Demo Routes

The repository includes GPX files for simulator location testing:

- `pitfall.gpx`: source GPX route.
- `pitfall.xcode.gpx`: simplified Xcode-friendly route.

There is also a helper script:

```bash
python3 tools/simplify_gpx_for_xcode.py pitfall.gpx pitfall.xcode.gpx
```

Use the simplified GPX file in Xcode's location simulation controls when recording demo footage.

## Technical Notes

- UI framework: SwiftUI.
- Persistence: SwiftData.
- Location: CoreLocation.
- Maps and route rendering: MapKit and SwiftUI Map.
- Minimum target: iOS 17.
- Theme:
  - Background: pure black.
  - Accent: lime green `#DEFF9A`.

SwiftData models:

- `BikePart`: consumable tracking.
- `RideSession`: ride history and encoded route coordinates.
- `UtilityTimer`: ride reminder settings.

Route coordinate persistence:

- `RideSession` stores route coordinates as encoded JSON `Data`.
- The public computed property decodes them back into `[CLLocationCoordinate2D]`.

## Known Limitations

- Weather data is mocked for MVP speed.
- Route planning uses Apple Maps directions and is request-limited to avoid throttling.
- Ride route guidance is visual only; there is no turn-by-turn navigation.
- Existing simulator SwiftData stores may need app deletion/reinstall after schema changes.
- Simulator location permission can be flaky; manual Planner coordinates and GPX routes are recommended for demos.

## Submission Checklist

- Build the project in Xcode.
- Delete/reinstall the app if SwiftData schema changed during testing.
- Confirm location permission or GPX simulation works.
- Create one consumable in Utility.
- Create one ride timer in Utility.
- Plan and select one route in Planner.
- Start and stop a 2.0 km+ ride.
- Confirm the ride appears in History.
