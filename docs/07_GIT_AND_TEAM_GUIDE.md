# NavAid — Git Workflow & Team Roles Guide

**Version:** 1.0
**Date:** February 22, 2026
**For:** All Team Members (Beginners)

---

## 1. What Each Team Member Does

We have **3 roles**. Each person works on their own part **independently** and then merges their work together.

### Person A — "The App Builder" (Flutter UI + Sensors)

**You build what the blind user sees (hears) and the sensor connections.**

| Hour  | What You Build                                                   | Which File                                                    |
| ----- | ---------------------------------------------------------------- | ------------------------------------------------------------- |
| 0-1   | Create Flutter project, install all packages in `pubspec.yaml` | `app/pubspec.yaml`                                          |
| 1-3   | Voice interface — app speaks, user talks back (STT + TTS)       | `lib/services/voice_service.dart`                           |
| 3-5   | Sensor reading — magnetometer, accelerometer, compass           | `lib/services/sensor_service.dart`                          |
| 5-7   | Step counter + direction tracking                                | `lib/services/position_service.dart` (step + compass parts) |
| 7-9   | Home screen — big mic button, voice control                     | `lib/screens/user/home_screen.dart`                         |
| 9-11  | Navigation screen — shows current instruction, progress         | `lib/screens/user/navigation_screen.dart`                   |
| 11-13 | Connect voice → navigation → sensors (full loop working)       | Integration across files                                      |
| 13-15 | Floor detection (barometer) + Haptic feedback                    | `lib/services/sensor_service.dart`                          |
| 15-17 | Camera OCR — read store signboards                              | `lib/services/camera_service.dart`                          |
| 17-19 | Polish UI — high contrast, accessibility, smooth experience     | All screen files                                              |
| 19-22 | Testing, bug fixes, demo rehearsal                               | —                                                            |

**Your files (DON'T touch other people's files):**

```
lib/services/voice_service.dart
lib/services/sensor_service.dart
lib/screens/user/home_screen.dart
lib/screens/user/navigation_screen.dart
lib/screens/user/arrived_screen.dart
lib/widgets/accessible_button.dart
lib/services/camera_service.dart      (OCR part)
```

---

### Person B — "The Brain Builder" (Navigation + AI + Admin)

**You build the intelligence — magnetic matching, pathfinding, and the admin map tool.**

| Hour  | What You Build                                              | Which File                                              |
| ----- | ----------------------------------------------------------- | ------------------------------------------------------- |
| 0-1   | Create data models (Node, Edge, Building, Floor)            | `lib/models/*.dart`                                   |
| 1-3   | Magnetic fingerprint matcher (Euclidean distance algorithm) | `lib/services/position_service.dart` (magnetic parts) |
| 3-5   | Dijkstra's shortest path algorithm                          | `lib/services/navigation_service.dart`                |
| 5-7   | Map matching (snap position to walkable path)               | `lib/services/position_service.dart`                  |
| 7-9   | Admin screen — upload floor plan, tap to place nodes       | `lib/screens/admin/map_editor.dart`                   |
| 9-11  | Admin screen — draw edges, set distances + directions      | `lib/screens/admin/edge_editor.dart`                  |
| 11-13 | Admin screen — magnetic recording at each node             | `lib/screens/admin/magnetic_recorder.dart`            |
| 13-15 | Connect admin → API (upload map to server)                 | `lib/services/api_service.dart`                       |
| 15-17 | Position engine — combine magnetic + dead reckoning        | `lib/services/position_service.dart`                  |
| 17-19 | Object detection (YOLO) — if time permits                  | `lib/services/camera_service.dart` (detection part)   |
| 19-22 | Testing, bug fixes, demo rehearsal                          | —                                                      |

**Your files (DON'T touch other people's files):**

```
lib/models/building.dart
lib/models/node.dart
lib/models/edge.dart
lib/models/magnetic_reading.dart
lib/services/navigation_service.dart
lib/services/position_service.dart    (magnetic matching + map matching)
lib/services/api_service.dart
lib/services/map_service.dart
lib/screens/admin/map_editor.dart
lib/screens/admin/edge_editor.dart
lib/screens/admin/magnetic_recorder.dart
lib/screens/admin/upload_screen.dart
```

---

### Person C — "The Server Builder + Building Mapper" (Django + Mapping)

**You build the backend API and physically map the hackathon building.**

| Hour  | What You Build                                                   | Which File                                         |
| ----- | ---------------------------------------------------------------- | -------------------------------------------------- |
| 0-1   | Create Django project, install packages                          | `backend/requirements.txt`                       |
| 1-3   | Django models (Building, Floor, Node, Edge)                      | `backend/buildings/models.py`                    |
| 3-5   | DRF serializers + API views                                      | `backend/buildings/serializers.py`, `views.py` |
| 5-7   | API endpoints: create building, upload floor, download map       | `backend/buildings/urls.py`                      |
| 7-8   | Auth (JWT login for admin)                                       | `backend/accounts/*`                             |
| 8-9   | Test all APIs with Postman                                       | —                                                 |
| 9-10  | README.md + Presentation slides (start)                          | `README.md`                                      |
| 10-13 | **🏢 MAP THE HACKATHON BUILDING** (physically walk around) | Using admin app on phone                           |
| 13-15 | Upload building map to server, test download                     | —                                                 |
| 15-18 | Test full flow: phone downloads map → navigates building        | —                                                 |
| 18-20 | Finish presentation slides                                       | —                                                 |
| 20-22 | Demo rehearsal, final fixes                                      | —                                                 |

**Your files (DON'T touch other people's files):**

```
backend/manage.py
backend/navaid/settings.py
backend/navaid/urls.py
backend/buildings/models.py
backend/buildings/serializers.py
backend/buildings/views.py
backend/buildings/urls.py
backend/buildings/admin.py
backend/accounts/models.py
backend/accounts/views.py
backend/accounts/urls.py
backend/requirements.txt
README.md
```

---

## 2. Git Setup — Step by Step (For Beginners)

### 2.1 First Time Setup (Do This ONCE Before Hackathon)

Every team member does this on their laptop:

```bash
# Step 1: Install Git (if not installed)
# Download from: https://git-scm.com/downloads
# During install, click "Next" on everything (defaults are fine)

# Step 2: Open Terminal (Command Prompt or PowerShell)

# Step 3: Tell Git who you are
git config --global user.name "Your Name"
git config --global user.email "your.email@gmail.com"
```

### 2.2 One Person Creates the Repo (Team Leader Does This)

```bash
# Step 1: Go to GitHub.com → Click "+" → "New Repository"
#   Repository name: navaid
#   Description: Voice-guided indoor navigation for visually impaired
#   Private (so other hackathon teams can't see)
#   ✅ Add a README
#   Click "Create Repository"

# Step 2: Copy the repo URL (looks like: https://github.com/yourname/navaid.git)

# Step 3: On your laptop, open terminal and run:
cd D:\imposters
git init
git remote add origin https://github.com/yourname/navaid.git
git add .
git commit -m "setup: initial project with docs"
git branch -M main
git push -u origin main

# Step 4: Create the dev branch
git checkout -b dev
git push -u origin dev
```

### 2.3 Add Team Members to the Repo

```
On GitHub:
  Go to your repo → Settings → Collaborators → Add people
  Enter each teammate's GitHub username
  They accept the invite via email
```

### 2.4 Other Members Clone the Repo (Everyone Else Does This)

```bash
# Step 1: Open terminal
cd D:\
git clone https://github.com/teamleader/navaid.git
cd navaid

# Step 2: Switch to dev branch
git checkout dev

# Done! You now have all the files.
```

---

## 3. Daily Workflow — How to Code and Push

### 3.1 Before You Start Coding (EVERY TIME)

```bash
# ALWAYS pull latest changes first!
# This gets your teammates' latest code

git checkout dev
git pull origin dev
```

### 3.2 Create Your Own Branch

```bash
# Create a branch for your feature
# Use YOUR name or feature name

# Person A examples:
git checkout -b feature/voice-interface

# Person B examples:
git checkout -b feature/navigation-engine

# Person C examples:
git checkout -b feature/backend-api
```

### 3.3 Write Code → Save → Commit → Push

```bash
# After writing some code...

# Step 1: See what files you changed
git status

# Step 2: Add your changed files
git add .

# Step 3: Commit with a message describing what you did
git commit -m "feat: add voice interface with speech to text"

# Step 4: Push your branch to GitHub
git push origin feature/voice-interface
```

**Commit often!** Don't wait until you finish everything. Commit after every feature or major chunk:

```bash
# Good commit pattern:
git commit -m "feat: add magnetometer reading"
# ...work more...
git commit -m "feat: add step counter"
# ...work more...
git commit -m "fix: step counter double-counting on Samsung"
```

### 3.4 Merge Your Work Into Dev

When your feature is working:

```bash
# Step 1: Switch to dev branch
git checkout dev

# Step 2: Pull latest dev (in case teammates pushed)
git pull origin dev

# Step 3: Merge your feature into dev
git merge feature/voice-interface

# Step 4: If there's a CONFLICT (Git tells you), see Section 4 below

# Step 5: Push updated dev
git push origin dev
```

### 3.5 After Merging, Start a New Branch for Next Feature

```bash
git checkout dev
git pull origin dev
git checkout -b feature/navigation-screen
# ...start coding next feature...
```

---

## 4. What If There's a CONFLICT?

A conflict happens when **two people changed the same line** in the same file. Git doesn't know which version to keep.

### What It Looks Like

```
CONFLICT (content): Merge conflict in lib/services/position_service.dart
Automatic merge failed; fix conflicts and then commit the result.
```

### How to Fix It

```bash
# Step 1: Open the file with the conflict
# You'll see something like this:

<<<<<<< HEAD
  double threshold = 1.5;    ← Your version
=======
  double threshold = 2.0;    ← Teammate's version
>>>>>>> feature/other-branch

# Step 2: Pick the correct version (or combine both)
# Delete the <<<, ===, >>> markers and keep what's right:

  double threshold = 2.0;    ← Keep the better one

# Step 3: Save the file

# Step 4: Mark as resolved and commit
git add .
git commit -m "fix: resolve merge conflict in position_service"
git push origin dev
```

### How to AVOID Conflicts

**THE GOLDEN RULE: Each person works on DIFFERENT files.**

That's why we split the work by files in Section 1. If Person A only edits `voice_service.dart` and Person B only edits `navigation_service.dart`, they will **never** have conflicts.

**Shared files** that multiple people might edit:

- `main.dart` — Only ONE person edits this (Person A)
- `pubspec.yaml` — Only ONE person adds dependencies (Person A, others tell them what to add)
- `config/constants.dart` — Anyone can add constants, but add yours at the bottom (less conflict chance)

---

## 5. Repo Rules for the Team

### ✅ DO

| Rule                                             | Why                                  |
| ------------------------------------------------ | ------------------------------------ |
| `git pull` before starting work                | Gets teammates' latest code          |
| Commit every 1-2 hours                           | If something breaks, you can go back |
| Write clear commit messages                      | So everyone knows what changed       |
| Work only on YOUR assigned files                 | Avoids conflicts                     |
| Test your code before pushing                    | Don't push broken code to dev        |
| Tell teammates on WhatsApp before merging to dev | So they know to pull                 |

### ❌ DON'T

| Rule                                                 | Why                                |
| ---------------------------------------------------- | ---------------------------------- |
| Don't push directly to `main`                      | Main should only have working code |
| Don't edit other people's files                      | Causes conflicts                   |
| Don't commit `node_modules/` or `build/` folders | These are huge and auto-generated  |
| Don't force push (`git push --force`)              | This deletes teammates' work!      |
| Don't commit API keys or passwords                   | Security risk                      |

---

## 6. Quick Reference Card

Print this and Keep at your desk:

```
┌────────────────────────────────────────────────┐
│           GIT QUICK REFERENCE                   │
│                                                 │
│  START OF DAY:                                  │
│    git checkout dev                             │
│    git pull origin dev                          │
│    git checkout -b feature/my-feature           │
│                                                 │
│  WHILE CODING (every 1-2 hours):                │
│    git add .                                    │
│    git commit -m "feat: description"            │
│    git push origin feature/my-feature           │
│                                                 │
│  WHEN FEATURE IS DONE:                          │
│    git checkout dev                             │
│    git pull origin dev                          │
│    git merge feature/my-feature                 │
│    git push origin dev                          │
│                                                 │
│  COMMIT MESSAGE FORMAT:                         │
│    feat:     New feature                        │
│    fix:      Bug fix                            │
│    ui:       UI change                          │
│    setup:    Setup/config                       │
│    docs:     Documentation                      │
│                                                 │
│  PANIC BUTTONS:                                 │
│    Undo last commit:  git reset --soft HEAD~1   │
│    Discard changes:   git checkout -- filename  │
│    See history:       git log --oneline -10     │
│                                                 │
└────────────────────────────────────────────────┘
```

---

## 7. Communication During Hackathon

Create a **WhatsApp group** for the team. Send a message when:

| When                            | Message Example                                             |
| ------------------------------- | ----------------------------------------------------------- |
| You finish a feature            | "✅ Voice interface done. Pushing to dev now. Please pull." |
| You're about to merge           | "⚠️ Merging navigation-engine to dev in 5 minutes."       |
| You find a bug                  | "🐛 Step counter breaks on Samsung. I'm fixing it."         |
| You need something from someone | "🔗 Person B: I need the Node model class. Is it pushed?"   |
| You're stuck                    | "🆘 Help! Camera not opening. Can someone come look?"       |

---

## 8. Folder Structure — Who Owns What

```
navaid/
├── docs/                        👥 Everyone reads, Person C maintains
│
├── app/                         📱 Flutter — Person A + Person B
│   └── lib/
│       ├── main.dart            ← Person A ONLY
│       ├── config/              ← Anyone (add at bottom)
│       ├── models/              ← Person B ONLY
│       ├── services/
│       │   ├── voice_service    ← Person A ONLY
│       │   ├── sensor_service   ← Person A ONLY
│       │   ├── camera_service   ← Person A (OCR), Person B (YOLO)
│       │   ├── position_service ← Person B ONLY
│       │   ├── navigation_serv  ← Person B ONLY
│       │   ├── api_service      ← Person B ONLY
│       │   └── map_service      ← Person B ONLY
│       ├── screens/
│       │   ├── user/            ← Person A ONLY
│       │   └── admin/           ← Person B ONLY
│       └── widgets/             ← Person A ONLY
│
├── backend/                     🖥️ Django — Person C ONLY
│
└── README.md                    ← Person C ONLY
```

---

## 9. Setting Up Development Environment

### Person A & Person B (Flutter)

```bash
# Step 1: Install Flutter
# Download from: https://docs.flutter.dev/get-started/install/windows
# Extract to C:\flutter
# Add C:\flutter\bin to PATH

# Step 2: Check installation
flutter doctor
# Fix any issues it reports

# Step 3: Install VS Code extensions
# - Flutter
# - Dart

# Step 4: Connect your Android phone via USB
# Enable Developer Options on phone:
#   Settings → About Phone → Tap "Build Number" 7 times
#   Settings → Developer Options → Enable USB Debugging

# Step 5: Check phone is connected
flutter devices
# You should see your phone listed

# Step 6: Run the app
cd navaid/app
flutter run
```

### Person C (Django)

```bash
# Step 1: Install Python 3.11+
# Download from: https://www.python.org/downloads/
# ✅ Check "Add to PATH" during install

# Step 2: Create virtual environment
cd navaid/backend
python -m venv venv

# Step 3: Activate virtual environment
# Windows:
venv\Scripts\activate

# Step 4: Install dependencies
pip install -r requirements.txt

# Step 5: Setup database
python manage.py makemigrations
python manage.py migrate

# Step 6: Create admin user
python manage.py createsuperuser

# Step 7: Run server
python manage.py runserver 0.0.0.0:8000

# Step 8: Test in browser
# Open: http://localhost:8000/admin/
# Open: http://localhost:8000/api/buildings/
```

---

## 10. Hackathon Day Checklist

### Before Hackathon (Night Before)

- [ ] Everyone has Git installed
- [ ] Everyone has cloned the repo
- [ ] Person A & B have Flutter installed and working
- [ ] Person C has Python + Django installed and working
- [ ] Everyone's Android phone has USB debugging enabled
- [ ] WhatsApp group created
- [ ] Everyone has read their section of this document
- [ ] Everyone has read the docs relevant to their role

### Hour 0 (Hackathon Starts)

- [ ] Everyone pulls latest: `git pull origin dev`
- [ ] Person A creates Flutter project in `app/`
- [ ] Person C creates Django project in `backend/`
- [ ] Both push to dev immediately so everyone has the base projects

### Hour 10 (Mid-point Check)

- [ ] Person A: Voice interface working? User can speak and app responds?
- [ ] Person B: Magnetic matching working? Dijkstra path finding working?
- [ ] Person C: API working? Can download map from server?
- [ ] All merge to dev and test together

### Hour 18 (Pre-demo Check)

- [ ] Building is mapped (Person C)
- [ ] Full navigation flow works end-to-end
- [ ] Demo rehearsed at least once
- [ ] Presentation slides ready

### Hour 22 (Demo Time)

- [ ] App installed on demo phone
- [ ] Backend running on laptop
- [ ] Both on same WiFi
- [ ] Blindfold ready for demo
- [ ] Demo route practiced
