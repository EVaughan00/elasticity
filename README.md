# Elasticity

> *"Your brain got you into this. Your brain will get you out. Watch it happen."*

A 90-day addiction recovery iOS app grounded in the science of neuroplasticity.
One screen. One brain. Two buttons.

---

## What it is

Elasticity shows you a glowing, 3D procedural brain — right now, your brain — and lets you mark each day of your recovery. As days pass, the brain visibly changes: addiction pathways dim, healthy pathways grow, and the entire feel of the app shifts through four distinct stages.

| Stage | Days | Vibe |
|---|---|---|
| Withdrawal | 1–14 | Dark red, agitated, pulsing |
| Early Rewiring | 15–45 | Warm amber, calming |
| Deep Rewiring | 46–75 | Cool blue, steady |
| Rewired | 76–90 | Deep indigo glow, radiant |

No journals. No streaks. No shame for slipping. A relapse doesn't reset the counter — the science says progress isn't erased by a slip, and the app reflects that.

---

## Architecture

```
Elasticity/
├── ElasticityApp.swift             App entry point
├── Models/
│   └── AppState.swift              @Observable state + UserDefaults persistence
├── Controllers/
│   └── BrainController.swift       Bridges SwiftUI → SceneKit imperatively
├── Views/
│   ├── MainView.swift              The entire app (one screen)
│   └── Components/
│       ├── BrainSceneView.swift    UIViewRepresentable wrapping SCNView
│       └── ActionButtons.swift     Progressed / Relapsed buttons
├── Brain/
│   ├── BrainScene.swift            Procedural SCNScene (no .usdz needed)
│   └── BrainAnimator.swift         SCNAction-based idle + reaction animations
├── Shaders/
│   └── NeuralGlow.metal            Metal vertex+fragment shader for pathway glow
├── Extensions/
│   ├── Color+Stage.swift           90-day background color interpolation
│   └── HapticEngine.swift          UIFeedbackGenerator wrappers
└── Resources/
    ├── Info.plist
    └── Assets.xcassets
```

**Stack:**
- SwiftUI + `@Observable` (iOS 17)
- SceneKit for the 3D brain
- Metal shaders for neural pathway glow
- UserDefaults for local persistence
- Zero third-party dependencies

---

## Setup

### Option A — Direct Xcode open (recommended)

```bash
open Elasticity.xcodeproj
```

Set your Development Team in the project's Signing & Capabilities tab, then build to a device or simulator.

### Option B — XcodeGen

If you have [XcodeGen](https://github.com/yonaskolb/XcodeGen) installed:

```bash
xcodegen generate
open Elasticity.xcodeproj
```

---

## Requirements

- Xcode 15.4+
- iOS 17.0+ target
- A real device is strongly recommended — SceneKit, Metal shaders, and haptics all degrade on the Simulator

---

## Design principles (from the PRD)

1. **One screen** — If it doesn't fit, it doesn't belong in v1
2. **The brain is the app** — Every pixel serves the visualisation
3. **No shame** — A relapse doesn't reset; progress is never erased
4. **No friction** — Open, tap, close. Under 5 seconds
5. **No noise** — No badges, no streaks, no social sharing

---

## What's next (v2 ideas)

- Commission or source a proper low-poly `.usdz` brain model
- Apple Watch companion (tap from your wrist)
- AR mode: see your brain in the room with you
- Optional gentle daily reminder (local notification, no servers)
