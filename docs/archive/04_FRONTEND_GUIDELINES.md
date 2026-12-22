# NavAid — Frontend Guidelines

**Version:** 1.0  
**Date:** February 22, 2026  

---

## 1. Design Philosophy

This app is for **visually impaired users**. The UI is secondary — **voice is the primary interface**. However, some users have **low vision** (not fully blind), so the visual UI must still be clear and accessible.

### Core Rules

1. **Voice-first**: Every screen must be fully usable without looking at it
2. **High contrast**: Dark backgrounds, bright text, large elements
3. **No small text**: Minimum font size 18sp
4. **No color-only information**: Don't communicate using only color (use shapes, text, sound)
5. **Screen reader compatible**: All elements must have semantic labels

---

## 2. Color Palette

```
PRIMARY COLORS:
  Background (dark):     #121212
  Surface (cards):       #1E1E2E
  Primary (accent):      #4FC3F7  (bright blue)
  Secondary:             #81C784  (green for success)
  Error:                 #FF5252  (red for errors/warnings)
  
TEXT COLORS:
  Primary text:          #FFFFFF  (white on dark)
  Secondary text:        #B0B0B0  (gray for hints)
  
CONTRAST RATIOS (WCAG AAA):
  White on #121212:      17.6:1  ✅ (needs 7:1)
  #4FC3F7 on #121212:    9.8:1   ✅
  #81C784 on #121212:    8.2:1   ✅
```

---

## 3. Typography

```
Font Family: Roboto (default Flutter font — clear and readable)

Sizes:
  Heading:         28sp, Bold
  Sub-heading:     22sp, Semi-bold
  Body:            18sp, Regular    ← MINIMUM for any text
  Button:          20sp, Bold
  Label:           16sp, Regular    (only for non-critical UI)
```

---

## 4. User Mode Screens — Design Specs

### 4.1 Home Screen (Voice Listening)

```
┌──────────────────────────────────┐
│ NavAid                    [⚙️]  │  ← App bar: simple, settings icon
│──────────────────────────────────│
│                                  │
│                                  │
│                                  │
│         ┌──────────┐             │
│         │          │             │
│         │   🎤     │             │  ← Large mic icon (120x120dp)
│         │          │             │     Pulsing animation when listening
│         └──────────┘             │
│                                  │
│    "Tap anywhere or speak"       │  ← Hint text (18sp, gray)
│                                  │
│                                  │
│   ┌──────────────────────────┐   │
│   │ "What would you like?"   │   │  ← Current prompt (22sp, white)
│   └──────────────────────────┘   │
│                                  │
│                                  │
└──────────────────────────────────┘

BEHAVIOR:
- Entire screen is one big tap target → starts voice listening
- Screen speaks the prompt automatically when opened
- Mic icon pulses blue when listening
- Recognized text appears at the bottom
```

### 4.2 Navigation Active Screen

```
┌──────────────────────────────────┐
│ Navigating to: KFC         [✕]  │  ← Cancel button
│──────────────────────────────────│
│                                  │
│  ┌────────────────────────────┐  │
│  │ Current Instruction:       │  │
│  │                            │  │
│  │ "Walk straight             │  │  ← Large text (28sp, bold, white)
│  │  for 15 steps"             │  │
│  │                            │  │
│  └────────────────────────────┘  │
│                                  │
│  Steps: ██████████░░░░  12/20    │  ← Progress bar
│                                  │
│  ┌────────────────────────────┐  │
│  │ Next: Turn left            │  │  ← Next instruction (18sp, gray)
│  └────────────────────────────┘  │
│                                  │
│  ┌─────────┐  ┌──────────────┐   │
│  │ 🔊      │  │  📍          │   │  ← Repeat / Where am I buttons
│  │ Repeat  │  │  Where am I? │   │
│  └─────────┘  └──────────────┘   │
│                                  │
└──────────────────────────────────┘

BEHAVIOR:
- Instruction auto-spoken via TTS
- Progress bar shows steps completed / total
- Entire screen tap → repeats current instruction
- Voice commands still active
- Haptic vibration on turn instructions
```

### 4.3 Arrived Screen

```
┌──────────────────────────────────┐
│ NavAid                           │
│──────────────────────────────────│
│                                  │
│                                  │
│           ✅                     │  ← Large green checkmark
│                                  │
│  ┌────────────────────────────┐  │
│  │                            │  │
│  │  "You have arrived at      │  │  ← Large text (28sp)
│  │   KFC!"                    │  │
│  │                            │  │
│  └────────────────────────────┘  │
│                                  │
│                                  │
│  ┌────────────────────────────┐  │
│  │   🎤 Navigate somewhere    │  │  ← Big accessible button
│  │      else                  │  │
│  └────────────────────────────┘  │
│                                  │
└──────────────────────────────────┘

BEHAVIOR:
- Auto-speaks "You have arrived at KFC!"
- Double vibration pattern
- Tap → goes back to home screen
```

---

## 5. Admin Mode Screens — Design Specs

### 5.1 Map Editor Screen

```
┌──────────────────────────────────┐
│ Map Editor - Ground Floor   [💾] │  ← Save button
│──────────────────────────────────│
│                                  │
│  ┌────────────────────────────┐  │
│  │                            │  │
│  │   Floor plan image         │  │  ← Zoomable, pannable
│  │   (with nodes overlaid)    │  │     InteractiveViewer widget
│  │        ● ──── ●            │  │
│  │        │      │            │  │  ← Nodes as colored circles
│  │        ● ──── ●            │  │     Edges as lines between
│  │                            │  │
│  └────────────────────────────┘  │
│                                  │
│  ┌─────────┐ ┌────────┐ ┌────┐  │
│  │ + Node  │ │ + Edge │ │ 🧲 │  │  ← Bottom toolbar
│  └─────────┘ └────────┘ └────┘  │     Node / Edge / Magnetic modes
│                                  │
│  Nodes: 12  |  Edges: 15        │  ← Status bar
└──────────────────────────────────┘

BEHAVIOR:
- Tap mode button → then tap on image to place
- Node mode: tap on image → dialog asks name + type
- Edge mode: tap node A → tap node B → dialog asks distance + direction
- Magnetic mode: shows list of nodes → tap "Record" next to each
```

---

## 6. Widget Specifications

### 6.1 Accessible Button

```dart
// Use for ALL buttons in the app
class AccessibleButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final IconData? icon;
  
  // Specs:
  // - Minimum size: 48x48dp (accessibility standard)
  // - Actually use: 60dp height minimum
  // - Background: Primary color (#4FC3F7)
  // - Text: 20sp, Bold, White
  // - Border radius: 12dp
  // - Semantics label set for screen readers
}
```

### 6.2 Node Marker (Admin Map Editor)

```
Node Types and Colors:
  entrance      → 🟢 Green    (#81C784)
  exit          → 🟢 Green    (#81C784)
  junction      → 🔵 Blue     (#4FC3F7)
  shop / room   → 🟡 Yellow   (#FFD54F)
  restroom      → 🟣 Purple   (#CE93D8)
  elevator      → 🟠 Orange   (#FFB74D)
  staircase     → 🟠 Orange   (#FFB74D)
  emergency_exit→ 🔴 Red      (#FF5252)

Size: 24dp circle with 2dp white border
Label: Node name displayed below (14sp)
```

---

## 7. Accessibility Checklist

Every screen MUST pass this checklist before being considered done:

| # | Check | How to Verify |
|---|---|---|
| 1 | All elements have `Semantics` labels | Use Flutter `Semantics` widget |
| 2 | Touch targets are ≥ 48x48dp | Measure in widget inspector |
| 3 | Text contrast ratio ≥ 7:1 | Use our color palette above |
| 4 | No information conveyed by color alone | Review visually |
| 5 | Font size ≥ 18sp for all user-facing text | Check TextStyle |
| 6 | Screen auto-speaks its purpose when opened | Test with TTS |
| 7 | Tap on entire screen works (User mode) | Test manually |
| 8 | Double-tap not required for any action | Review GestureDetectors |

---

## 8. Naming Conventions

| Item | Convention | Example |
|---|---|---|
| Files | snake_case | `navigation_service.dart` |
| Classes | PascalCase | `NavigationService` |
| Functions | camelCase | `computeShortestPath()` |
| Variables | camelCase | `currentPosition` |
| Constants | SCREAMING_SNAKE | `MAX_STEP_LENGTH` |
| Screens | PascalCase + Screen | `HomeScreen` |
| Widgets | PascalCase | `AccessibleButton` |

---

## 9. Git Commit Message Format

```
type: short description

Types:
  feat:     New feature
  fix:      Bug fix
  ui:       UI/styling changes
  refactor: Code refactoring
  docs:     Documentation
  setup:    Project setup

Examples:
  feat: add magnetic fingerprint matching
  ui: high contrast theme for navigation screen
  fix: step counter double-counting on some devices
  setup: add sensors_plus dependency
```
