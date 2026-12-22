# 🧭 Echo Guide

### Voice-Guided Indoor Navigation for Visually Impaired

Echo Guide is a mobile app that helps visually impaired users navigate inside buildings (malls, hospitals, colleges, stations) independently using **voice guidance only** — no special hardware needed.

---

## How It Works

| Technology | Purpose |
|---|---|
| 🧲 **Magnetic Fingerprinting** | Every spot in a building has a unique magnetic signature — the phone's magnetometer reads it to know which zone you're in |
| 🦶 **Step Counting + Compass** | Accelerometer counts steps, compass tracks direction — continuous position tracking |
| 📷 **Camera AI** | OCR reads store signboards to confirm arrival, object detection warns about obstacles |
| 🔊 **Voice Interface** | Entire app controlled by voice — user never touches the screen |

---

## Project Structure

```
echo-guide/
├── docs/               📄 Project documentation (7 documents)
├── app/                📱 Flutter app (User + Admin modes)
│   └── lib/
│       ├── models/         Data models (Building, Node, Edge)
│       ├── services/       Core logic (sensors, navigation, AI)
│       ├── screens/        UI screens (user/ and admin/)
│       └── widgets/        Reusable UI components
├── backend/            🖥️ Django REST API
│   ├── buildings/          Map data API
│   └── accounts/           Authentication
└── README.md           This file
```

---

## Tech Stack

| Layer | Technology |
|---|---|
| Mobile App | Flutter (Dart) |
| AI / ML | TensorFlow Lite, Google ML Kit, YOLOv8-nano |
| Backend | Django + Django REST Framework |
| Database | PostgreSQL (server) / SQLite (on-device) |
| Auth | JWT (Simple JWT) |

---

## Setup

### Flutter App
```bash
cd app
flutter pub get
flutter run
```

### Django Backend
```bash
cd backend
python -m venv venv
venv\Scripts\activate        # Windows
pip install -r requirements.txt
python manage.py migrate
python manage.py runserver 0.0.0.0:8000
```

---

## Team

| Role | Focus |
|---|---|
| **Person A** | Flutter UI + Voice + Sensors |
| **Person B** | Navigation Engine + AI + Admin Tool |
| **Person C** | Django Backend + Building Mapping |

---

## Documentation

See the `docs/` folder for detailed guides:
1. [Product Requirements](docs/01_PRD.md)
2. [App Flow](docs/02_APP_FLOW.md)
3. [Tech Stack](docs/03_TECH_STACK.md)
4. [Frontend Guidelines](docs/04_FRONTEND_GUIDELINES.md)
5. [Backend Schema](docs/05_BACKEND_SCHEMA.md)
6. [AI Implementation](docs/06_AI_IMPLEMENTATION.md)
7. [Git & Team Guide](docs/07_GIT_AND_TEAM_GUIDE.md)

---

This project was built for Innovate 2.0 2026.

## License

Echo Guide is licensed under the [MIT License](LICENSE).
