# NavAid — Tech Stack Document

**Version:** 1.0  
**Date:** February 22, 2026  

---

## 1. Architecture Overview

```
┌─────────────────────────────────────────────────┐
│                  FLUTTER APP                     │
│     (User Mode + Admin Mode in one app)          │
│                                                  │
│  ┌──────────┐ ┌───────────┐ ┌────────────────┐  │
│  │ Voice    │ │ Sensor    │ │ Camera         │  │
│  │ Layer    │ │ Layer     │ │ Layer          │  │
│  │ STT/TTS │ │ Mag/Accel │ │ OCR/Detection  │  │
│  └────┬─────┘ └─────┬─────┘ └───────┬────────┘  │
│       │             │               │            │
│       └─────────────┼───────────────┘            │
│                     ▼                            │
│          ┌──────────────────┐                    │
│          │ Navigation Core  │                    │
│          │ Position Engine  │                    │
│          │ Map Matching     │                    │
│          └────────┬─────────┘                    │
│                   │                              │
│          ┌────────┴─────────┐                    │
│          │ Local SQLite DB  │                    │
│          │ (cached maps)    │                    │
│          └────────┬─────────┘                    │
└───────────────────┼──────────────────────────────┘
                    │ HTTP REST API
                    ▼
┌───────────────────────────────────────────────────┐
│              DJANGO BACKEND                        │
│  ┌──────────┐  ┌─────────────┐  ┌──────────────┐ │
│  │ REST API │  │ Auth (JWT)  │  │ Admin Panel  │ │
│  └────┬─────┘  └─────────────┘  └──────────────┘ │
│       │                                           │
│       ▼                                           │
│  ┌──────────────┐                                 │
│  │ PostgreSQL   │                                 │
│  │ Database     │                                 │
│  └──────────────┘                                 │
└───────────────────────────────────────────────────┘
```

---

## 2. Mobile App (Flutter)

### 2.1 Core Framework

| Item | Choice | Version |
|---|---|---|
| **Framework** | Flutter | 3.x (latest stable) |
| **Language** | Dart | 3.x |
| **State Management** | Provider or Riverpod | Latest |
| **Target Platform** | Android (primary for demo) | API 26+ (Android 8.0+) |

### 2.2 Flutter Packages

| Package | Purpose | Pub.dev Link |
|---|---|---|
| `speech_to_text` | Voice input — convert user speech to text | pub.dev/packages/speech_to_text |
| `flutter_tts` | Voice output — text to speech | pub.dev/packages/flutter_tts |
| `sensors_plus` | Access magnetometer, accelerometer, gyroscope | pub.dev/packages/sensors_plus |
| `flutter_compass` | Compass heading (direction) | pub.dev/packages/flutter_compass |
| `environment_sensors` | Barometer (air pressure for floor detection) | pub.dev/packages/environment_sensors |
| `camera` | Camera access for OCR and object detection | pub.dev/packages/camera |
| `google_mlkit_text_recognition` | On-device OCR (read signboard text) | pub.dev/packages/google_mlkit_text_recognition |
| `tflite_flutter` | Run TensorFlow Lite models (object detection) | pub.dev/packages/tflite_flutter |
| `sqflite` | Local SQLite database (cache maps offline) | pub.dev/packages/sqflite |
| `http` | REST API calls to backend | pub.dev/packages/http |
| `geolocator` | GPS for initial position near entrance | pub.dev/packages/geolocator |
| `vibration` | Haptic feedback on turns/arrival | pub.dev/packages/vibration |
| `image_picker` | Pick/capture floor plan images (admin mode) | pub.dev/packages/image_picker |
| `provider` | State management | pub.dev/packages/provider |

### 2.3 Project Structure

```
navaid_app/
├── lib/
│   ├── main.dart                    # App entry, mode selection
│   ├── config/
│   │   └── constants.dart           # API URLs, thresholds, step length
│   │
│   ├── models/                      # Data models
│   │   ├── building.dart            # Building, Floor
│   │   ├── node.dart                # Node (location point)
│   │   ├── edge.dart                # Edge (path between nodes)
│   │   └── magnetic_reading.dart    # Magnetic fingerprint data
│   │
│   ├── services/                    # Core logic
│   │   ├── voice_service.dart       # STT + TTS wrapper
│   │   ├── sensor_service.dart      # Magnetometer, accelerometer, compass
│   │   ├── position_service.dart    # Magnetic matching + dead reckoning
│   │   ├── navigation_service.dart  # Dijkstra + turn-by-turn
│   │   ├── camera_service.dart      # OCR + object detection
│   │   ├── map_service.dart         # Download/cache maps
│   │   └── api_service.dart         # HTTP calls to backend
│   │
│   ├── screens/                     # UI screens
│   │   ├── user/                    # User mode screens
│   │   │   ├── home_screen.dart     # Voice listening interface
│   │   │   ├── navigation_screen.dart  # Active navigation
│   │   │   └── arrived_screen.dart  # Destination reached
│   │   │
│   │   └── admin/                   # Admin mode screens
│   │       ├── login_screen.dart
│   │       ├── building_form.dart
│   │       ├── map_editor.dart      # Place nodes on floor plan
│   │       ├── edge_editor.dart     # Connect nodes
│   │       ├── magnetic_recorder.dart  # Record fingerprints
│   │       └── upload_screen.dart
│   │
│   └── widgets/                     # Reusable UI components
│       ├── accessible_button.dart
│       ├── node_marker.dart
│       └── edge_line.dart
│
├── assets/
│   └── models/
│       └── yolov8n.tflite          # Object detection model
│
├── pubspec.yaml
└── README.md
```

---

## 3. Backend (Django)

### 3.1 Core Framework

| Item | Choice | Version |
|---|---|---|
| **Framework** | Django | 5.x |
| **API** | Django REST Framework (DRF) | 3.x |
| **Auth** | Simple JWT | Latest |
| **Database** | PostgreSQL (production) / SQLite (dev) | PostgreSQL 15+ |
| **Language** | Python | 3.11+ |

### 3.2 Python Packages

| Package | Purpose |
|---|---|
| `django` | Web framework |
| `djangorestframework` | REST API endpoints |
| `djangorestframework-simplejwt` | JWT authentication |
| `django-cors-headers` | CORS for Flutter app requests |
| `psycopg2-binary` | PostgreSQL driver |
| `Pillow` | Image handling (floor plan uploads) |
| `gunicorn` | Production server |

### 3.3 Backend Project Structure

```
navaid_backend/
├── manage.py
├── requirements.txt
├── navaid/
│   ├── settings.py
│   ├── urls.py
│   └── wsgi.py
│
├── buildings/
│   ├── models.py          # Building, Floor, Node, Edge models
│   ├── serializers.py     # DRF serializers
│   ├── views.py           # API views
│   ├── urls.py            # API URL routing
│   └── admin.py           # Django admin registration
│
├── accounts/
│   ├── models.py          # User model (admin users)
│   ├── serializers.py
│   ├── views.py           # Login, register
│   └── urls.py
│
└── media/
    └── floor_plans/       # Uploaded floor plan images
```

---

## 4. AI / ML Components

| Component | Model/Tool | Runs Where | Notes |
|---|---|---|---|
| **Speech-to-Text** | `speech_to_text` plugin (Google/Apple engine) | On-device | Free, works offline on most devices |
| **Text-to-Speech** | `flutter_tts` plugin (OS engine) | On-device | Free, works offline |
| **OCR (signboard)** | Google ML Kit Text Recognition | On-device | Free, no API key needed |
| **Object Detection** | YOLOv8-nano (TFLite) | On-device | ~6 MB model, ~100ms inference |
| **Magnetic Matching** | Custom Euclidean distance algorithm | On-device | Our own code, no external model |
| **Pathfinding** | Dijkstra's algorithm | On-device | Our own code |

---

## 5. Development Tools

| Tool | Purpose |
|---|---|
| **VS Code** | Code editor |
| **Android Studio** | Android emulator and build tools |
| **Git + GitHub** | Version control |
| **Postman** | Test backend API endpoints |
| **Physical Android phone** | Required for sensor testing (magnetometer, camera, etc.) |

---

## 6. Deployment (For Hackathon Demo)

| Component | How to Run |
|---|---|
| **Flutter App** | Build APK → install on demo phone: `flutter build apk --release` |
| **Django Backend** | Run on one team member's laptop: `python manage.py runserver 0.0.0.0:8000` |
| **Database** | SQLite for demo (no PostgreSQL setup needed) |
| **Network** | Both devices on same WiFi → phone accesses laptop via local IP |

```
Demo Setup:

  [Laptop running Django]  ←── WiFi ──→  [Android Phone with NavAid App]
   192.168.1.100:8000                     API_URL = "http://192.168.1.100:8000"
```
