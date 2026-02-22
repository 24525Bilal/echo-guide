# NavAid — Product Requirement Document (PRD)

**Version:** 1.0  
**Date:** February 22, 2026  
**Project:** NavAid — Voice-Guided Indoor Navigation for Visually Impaired  
**Team:** Imposters  

---

## 1. Overview

NavAid is a mobile application that enables visually impaired users to navigate inside buildings (malls, hospitals, colleges, stations) independently using voice guidance. It uses the phone's built-in sensors — magnetometer, accelerometer, gyroscope, compass, barometer, and camera — with zero external hardware.

---

## 2. Problem Statement

- GPS does not work reliably inside buildings
- Visually impaired people depend on others to navigate indoors
- No affordable indoor navigation solution exists for Indian buildings
- Google Indoor Maps is only available in a few countries and not designed for blind users

---

## 3. Target Users

| User Type | Description | Primary Need |
|---|---|---|
| **Visually impaired person** | Blind or low-vision user visiting an unfamiliar building | Voice-guided turn-by-turn navigation |
| **Building admin / volunteer** | Sighted person who maps a building | Easy tool to digitize indoor maps + record magnetic data |

---

## 4. Product Goals

1. Enable blind users to navigate indoor spaces independently using only voice
2. Require NO special hardware — only the smartphone
3. Allow any volunteer to map any building in under 1 hour
4. Work offline after initial map download
5. Provide real-time obstacle warnings via camera

---

## 5. Features — User App

### 5.1 Must Have (MVP)

| ID | Feature | Description | Acceptance Criteria |
|---|---|---|---|
| U1 | **Voice Control** | Entire app operated via voice commands | User never needs to touch the screen to navigate |
| U2 | **Building Selection** | Select building by voice or GPS auto-detect | App says building name, user confirms |
| U3 | **Map Download** | Download building map (JSON) from server | Map cached locally in SQLite, works offline after download |
| U4 | **Magnetic Positioning** | Read magnetometer → match to fingerprint database → determine zone | Position matched correctly within 3-meter radius |
| U5 | **Step Counting** | Accelerometer detects steps, compass tracks heading | Step count accurate within ±10% |
| U6 | **Route Calculation** | Dijkstra's shortest path on node graph | Computes route in < 1 second |
| U7 | **Turn-by-Turn Voice** | Speak instructions: "Walk straight 20 steps", "Turn left" | Clear, natural-sounding instructions via TTS |
| U8 | **Position Tracking** | Continuous position update using magnetic + dead reckoning + map matching | Position updated every 1-2 seconds |
| U9 | **Arrival Detection** | Detect when user reaches destination | Voice announces "You have arrived at [destination]" |
| U10 | **Accessible UI** | High contrast, large touch targets, screen reader compatible | Passes basic accessibility audit |

### 5.2 Should Have

| ID | Feature | Description |
|---|---|---|
| U11 | **Floor Detection** | Barometer detects floor changes (elevator/stairs) |
| U12 | **Signboard OCR** | Camera reads store signboard text to confirm arrival |
| U13 | **Haptic Feedback** | Vibration on turns, double-vibrate on arrival |
| U14 | **Explore Mode** | "What's around me?" → lists nearby locations |
| U15 | **Map Matching** | Snap position to nearest valid walkable path |

### 5.3 Nice to Have

| ID | Feature | Description |
|---|---|---|
| U16 | **Obstacle Detection** | Camera detects people, chairs, walls → voice warning |
| U17 | **SOS Mode** | Shake phone → sends location SMS to emergency contact |
| U18 | **Multi-language** | Voice guidance in Hindi, Tamil, Telugu, etc. |

---

## 6. Features — Admin App

### 6.1 Must Have (MVP)

| ID | Feature | Description | Acceptance Criteria |
|---|---|---|---|
| A1 | **Floor Plan Upload** | Upload or photograph a floor plan image | Image displayed as background for node placement |
| A2 | **Place Nodes** | Tap on floor plan to create nodes | Each node has: id, type, name, x, y position |
| A3 | **Connect Nodes** | Tap two nodes to create an edge | Each edge has: distance (steps), direction, instruction text |
| A4 | **Record Magnetic Data** | At each node, record 5 seconds of magnetometer readings | Averaged X,Y,Z values stored per node |
| A5 | **Node Types** | Support types: entrance, exit, junction, room, shop, restroom, elevator, staircase, emergency_exit | Correct type assigned to each node |
| A6 | **Upload Map** | Send completed map to backend server via API | Server returns success, map available for download |

### 6.2 Should Have

| ID | Feature | Description |
|---|---|---|
| A7 | **Edit/Delete Nodes** | Modify or remove existing nodes and edges |
| A8 | **Test Navigation** | Simulate a route and hear voice instructions |
| A9 | **Walking Magnetic Record** | Record continuous magnetic data while walking a corridor |

---

## 7. Features — Backend

| ID | Feature | Description | API Endpoint |
|---|---|---|---|
| B1 | **Create Building** | Admin creates a new building entry | `POST /api/buildings/` |
| B2 | **Upload Floor** | Admin uploads floor data (nodes, edges, fingerprints) | `POST /api/buildings/{id}/floors/` |
| B3 | **List Buildings** | User gets list of all mapped buildings | `GET /api/buildings/` |
| B4 | **Download Map** | User downloads complete map for a building | `GET /api/buildings/{id}/map/` |
| B5 | **Search Buildings** | Search by name or location | `GET /api/buildings/?search=phoenix` |

---

## 8. Non-Functional Requirements

| Requirement | Target |
|---|---|
| **Offline Support** | Core navigation must work without internet after map download |
| **Response Time** | Route calculation < 1 second, magnetic matching < 100ms |
| **Battery** | Navigation session should last at least 2 hours |
| **Accessibility** | WCAG 2.1 Level AA compliant, full TalkBack/VoiceOver support |
| **App Size** | < 50 MB (excluding downloaded maps) |
| **Supported Platforms** | Android 8.0+ and iOS 13.0+ |

---

## 9. Success Metrics (Demo)

| Metric | Target |
|---|---|
| Successfully navigate a 5-node route in demo building | ✅ |
| Zero visual interaction required from blind user | ✅ |
| Magnetic positioning matches correct zone 80%+ of the time | ✅ |
| Total navigation time within 2x of sighted walking time | ✅ |

---

## 10. Out of Scope (For This Hackathon)

- Real-time multiplayer navigation
- Integration with Google Maps
- BLE Beacon support
- Building 3D models
- Payment/subscription system
- iOS build (demo on Android only)
