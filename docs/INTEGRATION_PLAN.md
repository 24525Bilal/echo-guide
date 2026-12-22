# Integration Plan: Visual Positioning + Offline Maps for Echo Guide

## Analysis of Friend's App (inoor_navv.md)

### What It Does Differently (and Better)

| Feature | Our App (Echo Guide) | Friend's App (indoor_nav) |
|---|---|---|
| **Position Detection** | Magnetic fingerprint (magnitude) | **Camera-based image matching** |
| **How It Works** | Compares magnetometer √(x²+y²+z²) to stored fingerprints | Takes photo → extracts color histogram + edge features → cosine similarity match against stored node photos |
| **Accuracy** | ❌ Easily deflected by magnets, metal, elevators, phones nearby | ✅ Works visually — immune to magnetic interference |
| **Offline Storage** | ❌ None — fetches from API every time | ✅ SQLite (`sqflite`) stores entire floor map locally |
| **Step Counting** | Accelerometer threshold-based | `pedometer` package (uses Android's hardware step counter — more accurate) |
| **Navigation Loop** | Timer every 1.5s reading magnetometer | Timer every 2s taking camera photo + matching |
| **Lost Detection** | ❌ None | ✅ If no match for 15s → "Lost orientation. Look around slowly." |
| **Compass Validation** | ❌ Not used during nav | ✅ Each node has `expectedHeading` — warns if facing wrong way |
| **Edge Model** | Single `distanceSteps` + `direction` | Split: `stepsToTurn` + `stepsAfterTurn` + `turnType` (more natural instructions) |
| **Node Data** | Magnetic X/Y/Z + magnitude | **Multiple photos per node** + color feature descriptors |

### Key Insight: Neither Alone Is Perfect — Combine Them

**Magnetic positioning** fails when:
- Near metal objects, elevators, electrical equipment
- Different phones have different magnetometer calibrations
- Someone places a magnet nearby

**Visual positioning** fails when:
- Lighting changes (day vs night, lights on/off)
- Crowded corridors (people blocking the view)
- Phone camera is covered or pointing at the ground
- Bland/repetitive corridors with identical walls

**The answer: SENSOR FUSION** — use BOTH, weighted by confidence.

---

## Integration Plan

### Phase 1: Add Image-Based Positioning (from friend's app)

#### 1.1 Add ImageMatcherService to Echo Guide
Port the `image_matcher_service.dart` — it extracts a 65-element feature vector:
- 16 bins × 3 channels (R, G, B) = 48 color histogram features
- 16 bins gray histogram = 16 features  
- 1 edge density feature
- Total: 65 features per image

Then uses **cosine similarity** (not Euclidean distance) to match camera frame against stored node images.

#### 1.2 Update Node Model
Add to our `Node` class:
```dart
final List<String> imagePaths;          // Paths to reference photos
final List<double> featureDescriptors;  // Pre-computed 65-element feature vector
final double? expectedHeading;          // Compass heading when facing this node
```

And on backend:
```python
# Add to Node model
image_paths = JSONField(default=list, blank=True)
feature_descriptors = JSONField(default=list, blank=True)
expected_heading = FloatField(null=True, blank=True)
```

#### 1.3 Update Admin Mapping Flow
In the Magnetic Recorder screen, add photo capture:
- Admin stands at each node
- Takes 3 photos from different angles
- App extracts feature vectors automatically
- Stores features + image paths with the node

### Phase 2: Sensor Fusion Engine

Replace the current single-method positioning with a **weighted fusion** of 3 signals:

```
┌──────────────┐   ┌──────────────┐   ┌──────────────┐
│  Magnetic    │   │   Visual     │   │    Dead      │
│  Matching    │   │   Matching   │   │  Reckoning   │
│ (magnitude)  │   │ (camera+cos) │   │ (steps+comp) │
└──────┬───────┘   └──────┬───────┘   └──────┬───────┘
       │ weight=0.3        │ weight=0.5        │ weight=0.2
       └──────────┬────────┘──────────┬────────┘
                  ▼                   ▼
         ┌────────────────────────────────┐
         │      FUSED POSITION           │
         │   Weighted average of all     │
         │   signals that are available  │
         └────────────────────────────────┘
```

**Weights are dynamic** — if magnetic is unstable (high variance), lower its weight. If camera can't match (low score), lower its weight. If the user hasn't moved (0 steps), dead reckoning weight = 0.

```dart
class FusedPosition {
  Node? magneticMatch;     double magConfidence;    // 0.0 - 1.0
  Node? visualMatch;       double visualConfidence; // 0.0 - 1.0
  double drX, drY;         double drConfidence;     // 0.0 - 1.0
  
  Node? getBestEstimate() {
    // Visual is most reliable when available
    if (visualConfidence > 0.85) return visualMatch;
    // Magnetic is backup
    if (magConfidence > 0.70) return magneticMatch;
    // If both have some signal, pick the one with higher confidence
    if (visualConfidence > magConfidence) return visualMatch;
    return magneticMatch;
  }
}
```

### Phase 3: Offline Map Storage (SQLite)

Port the `database_service.dart` from friend's app. Store entire building maps locally.

```dart
// New: lib/services/offline_storage_service.dart
class OfflineStorageService {
  static Database? _db;
  
  Future<void> saveMap(Building building) async {
    final db = await database;
    await db.insert('buildings', {
      'id': building.id,
      'name': building.name,
      'data': jsonEncode(building.toJson()),
      'downloaded_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }
  
  Future<Building?> getMap(int buildingId) async {
    final db = await database;
    final results = await db.query('buildings', where: 'id = ?', whereArgs: [buildingId]);
    if (results.isEmpty) return null;
    return Building.fromJson(jsonDecode(results.first['data'] as String));
  }
  
  Future<List<Building>> getAllCachedMaps() async {
    final db = await database;
    final results = await db.query('buildings');
    return results.map((r) => Building.fromJson(jsonDecode(r['data'] as String))).toList();
  }
}
```

**Flow:**
1. User selects building → download from API → **save to SQLite**
2. Next time → **load from SQLite** (instant) → optionally sync with API for updates
3. No internet? → **still works** from cached data

### Phase 4: Enhanced Navigation Features (from friend's app)

#### 4.1 Lost Detection
If no position match (magnetic OR visual) for >15 seconds:
```dart
TtsService.speak("Lost orientation. Please look around slowly so I can find your location.");
Vibration.vibrate(pattern: [0, 200, 100, 200]);
```

#### 4.2 Compass Heading Validation
Each node stores an `expectedHeading` (the compass direction you should be facing when at that node). If detected heading differs by >45°:
```dart
TtsService.speak("Compass check: You may be facing the wrong way. Turn around.");
```

#### 4.3 Split-Distance Instructions
Instead of "Walk straight for 15 steps", use friend's model:
- `stepsToTurn`: Steps BEFORE the turn
- `stepsAfterTurn`: Steps AFTER the turn
- Generates: "Walk 10 steps, turn left, then walk 5 steps"

This is more natural for blind users because they know exactly when to turn mid-walk.

---

## Implementation Priority

| Priority | Task | Effort | Impact |
|---|---|---|---|
| 🔴 1 | **Offline SQLite cache** | Small | Huge — app works without internet |
| 🔴 2 | **Image matching service** | Medium | Huge — visual positioning is more reliable |
| 🔴 3 | **Sensor fusion engine** | Medium | Huge — combines mag + visual + DR |
| 🟡 4 | **Lost detection + compass validation** | Small | Good UX for blind users |
| 🟡 5 | **Admin photo capture in mapping** | Medium | Required for visual matching |
| 🟢 6 | **Split-distance edge model** | Small | Better voice instructions |

## Files to Create/Modify

### New Files:
- `lib/services/offline_storage_service.dart` — SQLite cache
- `lib/services/image_matcher_service.dart` — Visual feature extraction + matching
- `lib/services/sensor_fusion_service.dart` — Combined positioning engine

### Modified Files:
- `lib/models/node.dart` — Add image paths, feature descriptors, expectedHeading
- `lib/models/building.dart` — Add toJson for full serialization
- `lib/services/position_service.dart` — Integrate sensor fusion
- `lib/screens/user/navigation_screen.dart` — Add camera feed + lost detection
- `lib/screens/user/home_screen.dart` — Load from SQLite first, then API
- `lib/screens/admin/magnetic_recorder.dart` — Add photo capture
- `pubspec.yaml` — Add sqflite, path_provider, image packages

### Backend:
- `buildings/models.py` — Add image_paths, feature_descriptors, expected_heading to Node
- `buildings/serializers.py` — Include new fields
- Run migrations
