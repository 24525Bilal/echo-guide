# NavAid — App Flow Document

**Version:** 1.0  
**Date:** February 22, 2026  

---

## 1. App Modes

The Flutter app has **two modes** accessed from a single app:

```
App Launch
  │
  ├── 🧭 User Mode  (for visually impaired users)
  │     Voice-only interface
  │
  └── 🔧 Admin Mode (for mapping volunteers)
        Visual interface with map editor
```

---

## 2. User Mode — Complete Flow

### 2.1 App Launch Flow

```
┌─────────────────────────────────────────────────────────┐
│ APP OPENS                                                │
│                                                          │
│ 🔊 "Welcome to NavAid."                                 │
│ 🔊 "Say a building name, or say 'nearby' to find        │
│     buildings near you."                                 │
│                                                          │
│ ┌──────────────┐    ┌───────────────────┐                │
│ │ User says    │    │  User says        │                │
│ │ building name│    │  "nearby"         │                │
│ └──────┬───────┘    └────────┬──────────┘                │
│        │                     │                           │
│        ▼                     ▼                           │
│  Search by name         Use GPS to find                  │
│  in database            buildings within 500m            │
│        │                     │                           │
│        └──────────┬──────────┘                           │
│                   ▼                                      │
│           Building found?                                │
│           ┌─────┴─────┐                                  │
│          YES          NO                                 │
│           │            │                                 │
│           ▼            ▼                                 │
│      Download      🔊 "Building not found.               │
│      map data         Try another name."                 │
│           │                                              │
│           ▼                                              │
│     🔊 "Map loaded for [Building Name]."                 │
│     🔊 "Where would you like to go?"                     │
└─────────────────────────────────────────────────────────┘
```

### 2.2 Navigation Flow

```
┌─────────────────────────────────────────────────────────┐
│ USER SAYS DESTINATION                                    │
│ Example: "Take me to Room 301"                           │
│                                                          │
│ ┌──────────────────────────────────┐                     │
│ │ Step 1: Determine Starting Point │                     │
│ │                                  │                     │
│ │ Try in order:                    │                     │
│ │  1. GPS (if near entrance)       │                     │
│ │  2. Magnetic match (best zone)   │                     │
│ │  3. Ask user: "Are you at the    │                     │
│ │     main entrance?"              │                     │
│ └──────────────┬───────────────────┘                     │
│                ▼                                         │
│ ┌──────────────────────────────────┐                     │
│ │ Step 2: Find Destination Node    │                     │
│ │                                  │                     │
│ │ Search map nodes for "Room 301"  │                     │
│ │ If multiple matches → ask user   │                     │
│ │ If no match → "Destination not   │                     │
│ │ found. Try another name."        │                     │
│ └──────────────┬───────────────────┘                     │
│                ▼                                         │
│ ┌──────────────────────────────────┐                     │
│ │ Step 3: Compute Route            │                     │
│ │                                  │                     │
│ │ Dijkstra shortest path           │                     │
│ │ Start node → Destination node    │                     │
│ │ Result: list of edges with       │                     │
│ │ instructions                     │                     │
│ └──────────────┬───────────────────┘                     │
│                ▼                                         │
│ ┌──────────────────────────────────┐                     │
│ │ Step 4: Speak Route Summary      │                     │
│ │                                  │                     │
│ │ 🔊 "Route to Room 301:           │                     │
│ │    Walk straight 20 steps,       │                     │
│ │    turn left, walk 15 steps.     │                     │
│ │    Total about 35 steps.         │                     │
│ │    Starting navigation."         │                     │
│ └──────────────┬───────────────────┘                     │
│                ▼                                         │
│         NAVIGATION LOOP                                  │
│         (see section 2.3)                                │
└─────────────────────────────────────────────────────────┘
```

### 2.3 Navigation Loop (Real-Time Tracking)

```
┌──────────────────────────────────────────────────────────┐
│ NAVIGATION LOOP (runs every 1-2 seconds)                  │
│                                                           │
│  ┌─────────────────┐                                      │
│  │ Read Sensors     │                                      │
│  │ • Magnetometer   │                                      │
│  │ • Accelerometer  │──────┐                               │
│  │ • Gyroscope      │      │                               │
│  │ • Compass        │      ▼                               │
│  │ • Barometer      │  ┌──────────────────┐                │
│  └─────────────────┘  │ Position Engine   │                │
│                        │                  │                │
│                        │ 1. Magnetic zone │                │
│                        │ 2. Dead reckoning│                │
│                        │ 3. Map matching  │                │
│                        └────────┬─────────┘                │
│                                 │                          │
│                                 ▼                          │
│                        Current position on map             │
│                                 │                          │
│                    ┌────────────┼────────────┐              │
│                    ▼            ▼            ▼              │
│              Near next     Off course?   Arrived at         │
│              turn point?                 destination?       │
│                    │            │            │              │
│                    ▼            ▼            ▼              │
│              🔊 "Turn      🔊 "Recalc-  🔊 "You have       │
│               left now"    ulating..."   arrived at         │
│                                          Room 301!"        │
│                    │            │            │              │
│                    ▼            ▼            ▼              │
│              Continue      New route    END NAVIGATION     │
│              loop          computed     → Return to         │
│                            → Continue    "Where to go?"     │
│                              loop                          │
└──────────────────────────────────────────────────────────┘
```

### 2.4 Voice Commands Available During Navigation

| Command | Action |
|---|---|
| "Where am I?" | Speaks current location name |
| "How far?" | Speaks remaining steps to destination |
| "What's around me?" | Lists nearby locations (shops, restroom, etc.) |
| "Repeat" | Repeats last instruction |
| "Stop" / "Cancel" | Cancels current navigation |
| "Help" / "Emergency" | Triggers SOS (if implemented) |
| "Navigate to [place]" | Starts new navigation |

---

## 3. Admin Mode — Complete Flow

### 3.1 Map Creation Flow

```
┌─────────────────────────────────────────────────────────┐
│ ADMIN MODE                                               │
│                                                          │
│ Step 1: Building Info                                    │
│ ┌────────────────────────────────────┐                   │
│ │ Enter:                             │                   │
│ │  • Building name                   │                   │
│ │  • Address                         │                   │
│ │  • Number of floors                │                   │
│ │         [Next →]                   │                   │
│ └────────────────────────────────────┘                   │
│                                                          │
│ Step 2: Floor Plan                                       │
│ ┌────────────────────────────────────┐                   │
│ │ Select floor: [Ground Floor ▼]     │                   │
│ │                                    │                   │
│ │ [📷 Take Photo] [📁 Choose Image] │                   │
│ │                                    │                   │
│ │ Floor plan displayed as background │                   │
│ │         [Next →]                   │                   │
│ └────────────────────────────────────┘                   │
│                                                          │
│ Step 3: Place Nodes                                      │
│ ┌────────────────────────────────────┐                   │
│ │ ┌──────────────────────────────┐   │                   │
│ │ │                              │   │                   │
│ │ │     Floor plan image         │   │                   │
│ │ │     (tap to place node)      │   │                   │
│ │ │           ● ●                │   │                   │
│ │ │         ●     ●              │   │                   │
│ │ │                              │   │                   │
│ │ └──────────────────────────────┘   │                   │
│ │                                    │                   │
│ │ On tap → dialog:                   │                   │
│ │  Name: [________]                  │                   │
│ │  Type: [Shop ▼]                    │                   │
│ │  [Save Node]                       │                   │
│ │                                    │                   │
│ │         [Next →]                   │                   │
│ └────────────────────────────────────┘                   │
│                                                          │
│ Step 4: Connect Nodes                                    │
│ ┌────────────────────────────────────┐                   │
│ │ Tap first node → tap second node   │                   │
│ │ Line drawn between them            │                   │
│ │                                    │                   │
│ │ Dialog:                            │                   │
│ │  Distance (steps): [____]          │                   │
│ │  Direction:  [Straight ▼]          │                   │
│ │  Voice instruction: [auto-filled]  │                   │
│ │  [Save Edge]                       │                   │
│ │                                    │                   │
│ │         [Next →]                   │                   │
│ └────────────────────────────────────┘                   │
│                                                          │
│ Step 5: Record Magnetic Data                             │
│ ┌────────────────────────────────────┐                   │
│ │ List of nodes:                     │                   │
│ │                                    │                   │
│ │  ○ Main Entrance    [Record 🧲]   │                   │
│ │  ○ Junction A       [Record 🧲]   │                   │
│ │  ● KFC (recorded ✅) [Re-record]  │                   │
│ │  ○ Restroom         [Record 🧲]   │                   │
│ │                                    │                   │
│ │ On [Record]:                       │                   │
│ │  "Walk to this node and press      │                   │
│ │   Start. Stand still for 5 secs."  │                   │
│ │  [Start Recording]                 │                   │
│ │  Progress: ████████░░ 80%          │                   │
│ │  "Recorded! Avg: (25.3, -12.1,    │                   │
│ │   44.7) μT"                        │                   │
│ │         [Next →]                   │                   │
│ └────────────────────────────────────┘                   │
│                                                          │
│ Step 6: Upload                                           │
│ ┌────────────────────────────────────┐                   │
│ │ Summary:                           │                   │
│ │  Building: Phoenix Mall            │                   │
│ │  Floors: 2                         │                   │
│ │  Nodes: 18                         │                   │
│ │  Edges: 22                         │                   │
│ │  Magnetic data: 18/18 recorded ✅  │                   │
│ │                                    │                   │
│ │  [🔼 Upload to Server]            │                   │
│ │  "Upload successful! Map is now    │                   │
│ │   available for all users."        │                   │
│ └────────────────────────────────────┘                   │
└─────────────────────────────────────────────────────────┘
```

---

## 4. Screen List

### User Mode Screens

| # | Screen | Description |
|---|---|---|
| S1 | **Splash Screen** | App logo, auto-speaks welcome |
| S2 | **Home / Listening** | Main voice interface — large mic icon, high contrast |
| S3 | **Building Selection** | Shows matched buildings (visible for low-vision) |
| S4 | **Navigation Active** | Shows current instruction, step count, progress bar |
| S5 | **Arrived** | Destination reached confirmation |

### Admin Mode Screens

| # | Screen | Description |
|---|---|---|
| S6 | **Admin Login** | Simple email/password |
| S7 | **Building Info Form** | Name, address, floors |
| S8 | **Floor Plan Editor** | Image background + node placement |
| S9 | **Edge Editor** | Connect nodes, set distances |
| S10 | **Magnetic Recorder** | List of nodes, record button for each |
| S11 | **Upload Summary** | Review + upload to server |

---

## 5. Data Flow Between Screens

```
USER MODE:
  S1 (Splash) → S2 (Home/Listening) → S3 (Building Selection)
  → S2 (Listening for destination) → S4 (Navigation Active)
  → S5 (Arrived) → S2 (Listening again)

ADMIN MODE:
  S6 (Login) → S7 (Building Info) → S8 (Floor Plan Editor)
  → S9 (Edge Editor) → S10 (Magnetic Recorder) → S11 (Upload)
```
