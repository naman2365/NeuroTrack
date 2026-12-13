<div align="center">

# 🧠 NeuroTrack — Adaptive Cognitive Workstation & AI Subject Mentor

**Part of the [NeuroSuite](https://neurosuite-web.pages.dev) ecosystem *(formerly NeuroFlow)*.**  
**A cross-platform cognitive study workstation engineered to replace passive marathon grinding with dynamic subject interleaving, working-memory spill tracking, adaptive platform-native design, and exam-grade AI active recall.**

![Flutter](https://img.shields.io/badge/Flutter-Cross--Platform-02569B?logo=flutter&logoColor=white)
![Riverpod](https://img.shields.io/badge/Riverpod-State%20Management-00BFA5)
![Hive](https://img.shields.io/badge/Hive-Offline--First%20NoSQL-FBC02D?logo=hive&logoColor=black)
![Cloudflare D1](https://img.shields.io/badge/Cloudflare%20Workers%20%26%20D1-Edge%20Auth%20%26%20Sync-F38020?logo=cloudflareworkers&logoColor=white)
![Groq](https://img.shields.io/badge/Groq-AI%20Mentor-E53935)
![Release](https://img.shields.io/badge/Release-v2.0.0%20Android%20%7C%20Windows-8B5CF6)
[![NeuroTrack CI & Release Builder](https://github.com/naman2365/neurotrack/actions/workflows/build.yml/badge.svg)](https://github.com/naman2365/neurotrack/actions/workflows/build.yml)

[Download Portal](https://neurosuite-web.pages.dev) · [Latest Release](https://github.com/naman2365/neurotrack/releases/latest) · [Neurocontroller Browser](https://github.com/naman2365/neurocontroller)

</div>

---

## ⚡ Why NeuroTrack?

Standard Pomodoro timers treat every hour of study identically. **NeuroTrack** is built around cognitive science for high-intensity exam prep (JEE, SAT, and computer science):

1. **Cognitive Interleaving:** Rotating across distinct subjects (*Physics → Mathematics → Chemistry → Python / AI*) in structured blocks forces active mental-model reloading and strengthens long-term retention.
2. **Auto-Regulated Block Rhythms & Spill Tracking:** Track **Working Memory Spills** (`+1 Spill`) and **Cognitive Fatigue** across `25m`, `45m`, `60m`, `75m`, and `90m` Focus Blocks paired with structured Recovery intervals.
3. **5-Word Breadcrumbs:** Drop a quick pickup note before stepping away (e.g., *"Completed Q14, start integration by parts"*) to eliminate startup friction on your next block.
4. **Strict Exam-Grade Active Recall:** Practice multi-concept problems with `+4 / -1` strict grading where every missed or skipped attempt automatically lands in your **Mistake Notebook**.

---

## ✨ Key Features

- 🎨 **Adaptive Platform-Native UI *(New in v2.0.0)*:**
  - **Samsung One UI 8.5 Mode:** OLED-black surfaces, lavender accents, reachability-first collapsing headers, tactile rotary Focus dial, and One UI-styled Settings.
  - **Material 3 Expressive Mode:** Warm forest-charcoal surfaces, coral accents, clean rounded cards, and a floating pill navigation dock for non-Samsung Android devices.
  - **Windows 11 Fluent 2 Workstation:** Full desktop sidebar navigation, side-by-side Focus Studio & Subject controls, and integrated audio workspace.
- 🤖 **Groq AI Mentor & Auto-Saved Mistake Notebook *(Upgraded in v2.0.0)*:**
  - Context-aware subject tutor supporting **JEE Advanced Mode**, **Socratic Mode**, and **`+4 / -1` Strict Grading**.
  - Compact single-row Android header pill (`Subject • Mode • Socratic • Score`) with an expandable tune sheet that keeps over 75% of the screen dedicated to readable chat.
  - **One-Tap Smart Actions:** *JEE Problem*, *Plan Next 3 Blocks*, and *Trap Flashcards*, paired with automatic saving of `-1` and `0` attempts into the **Mistake Notebook** tab and clean Unicode math rendering (`θ`, `π`, `Δ`, `√`, `x²`, `→`).
- 🛡️ **Strict Focus Shield & Fluent Mini-HUD *(Windows)*:**
  - **30-Second Continuous Grace Buffer:** Monitors active focus even while pinned in the always-on-top Mini-HUD. Crossing 30s on a distracting window plays an alert chime, logs `+1 Spill`, and holds a live red `SPILL • 30s` state until you return.
  - **Native Win32 Inspection (`dart:ffi`):** Reads active window titles via `user32.dll` with zero browser extensions—auto-allowing study platforms (*Physics Wallah, Khan Academy, Unacademy, NCERT, GitHub, VS Code, Notion, PDFs*) and subject-matched YouTube lectures while catching Shorts, gaming, and social feeds.
  - **Windows 11 DWM Chrome:** Native rounded corners and Acrylic/Mica backdrop via `dwmapi.dll` FFI.
- 🎵 **Focus Audio Hub (`media_kit` / `libmpv`):**
  - Native `libmpv` playback for local focus playlists (`.mp3`, `.wav`, `.m4a`, `.flac`, `.ogg`, `.aac`) with scrubbing, 10s skip, loop controls, and volume slider, plus quick shortcuts to **Spotify** and **YouTube Music**.
- ☁️ **Unified NeuroSuite Account & Cloudflare D1 Sync *(New in v2.0.0)*:**
  - One-tap **Google & GitHub OAuth** (`neurotrack://auth` deep-link on Android, loopback on desktop) backed by **Cloudflare Workers + D1**.
  - **Offline-First Local Hive:** Study completely offline; sessions, subjects, and settings automatically merge across **NeuroTrack** and **Neurocontroller** once connected.
- 🔄 **Zero-Bloat Native Android Auto-Updater *(New in v2.0.0)*:**
  - Custom Kotlin `MethodChannel` + `FileProvider` updater powered by Cloudflare edge-cached GitHub Releases (`/api/updates/neurotrack`).
  - Automatically selects the right split-ABI APK (`arm64-v8a` vs `armeabi-v7a`), streams live download progress inside Settings, and launches Android's native package installer.
- 📊 **Cognitive Analytics Dashboard:**
  - Live KPI cards (**Total Focus**, **Avg Strain**, **Total Spills**), **14-Day Consistency Heatmap**, **Subject Balance**, and **7-Block Fatigue Trend**.

---

## 🚀 Release Highlights

### `v2.0.0` — Adaptive Cross-Platform Edition *(Latest)*
- Rebranded **NeuroFlow → NeuroTrack** as the flagship app of the **NeuroSuite** ecosystem.
- Shipped ground-up **Samsung One UI 8.5**, **Material 3 Expressive**, and **Windows 11 Fluent 2** adaptive shells.
- Upgraded **AI Mentor** with compact mobile layout, `+4 / -1` Strict Grading, and automatic **Mistake Notebook** capture.
- Replaced PIN-only KV sync with **Google/GitHub OAuth + Cloudflare D1** unified across NeuroTrack and Neurocontroller.
- Added native Kotlin **ABI-aware in-app auto-updater** and permanent upload-keystore release signing (`<32 MB` split APKs).

### `v1.2.0` — Windows Desktop Edition *(Legacy NeuroFlow)*
- Introduced **Strict Focus Shield** (30s grace buffer + native `user32.dll` study & YouTube lecture whitelist), Windows 11 DWM **Mini-HUD**, and native **`media_kit` (`libmpv`)** audio playback.

### `v1.1.0` — Audio Hub 2.0, Groq Mentor & Initial Android Build
- Launched Audio Hub 2.0, Groq Subject Mentor with Unicode math, initial Android APK, and Cloudflare KV sync.

---

## 📦 Download & Installation

Use the OS auto-detecting [**NeuroSuite Download Portal**](https://neurosuite-web.pages.dev), or download directly from [GitHub Releases](https://github.com/naman2365/neurotrack/releases/latest):

- **Android (`v2.0.0`):** Download **`NeuroTrack-2.0.0-arm64-v8a.apk`** *(modern 64-bit devices; use `armeabi-v7a` only for older 32-bit phones)*.
  > **Upgrading from v1.x or a preview build?** Uninstall the older debug-signed APK once before installing `v2.0.0`. From `v2.0.0` onward, all future updates install cleanly in place via the built-in updater.
- **Windows (`v2.0.0`):** Download and run **`NeuroTrack-Setup-v2.0.0.exe`** *(Inno Setup installer)*. If Windows SmartScreen displays a prompt for an independent open-source app, click **More info → Run anyway**.

---

## 🛠️ Build from Source

```bash
git clone [https://github.com/naman2365/neurotrack.git](https://github.com/naman2365/neurotrack.git)
cd neurotrack
flutter pub get

# Run locally
flutter run -d windows
```

### Production Release Builds
```powershell
# Android split-ABI signed APKs (requires android/key.properties + upload-keystore.jks)
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/debug-info

# Windows release + Inno Setup installer
.\installer\build_installer.ps1 -Version "2.0.0"
```

---

## 🗺️ Roadmap (`v2.1+`)

- **macOS Liquid Glass & Linux Builds:** Native desktop releases expanding NeuroTrack beyond Windows.
- **Live Cross-App Focus Sync:** Real-time timer status and study whitelist mirroring between NeuroTrack and **Neurocontroller**.
- **Native Android Focus Shield:** Background app-drift detection via `UsageStatsManager`.
