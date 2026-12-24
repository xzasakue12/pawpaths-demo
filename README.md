# PawPaths: GPS Pet Tracking & Geofencing (Flutter Rebuild)

[![Flutter CI & Pages](https://github.com/xzasakue12/pawpaths-demo/actions/workflows/ci-and-deploy.yml/badge.svg)](https://github.com/xzasakue12/pawpaths-demo/actions/workflows/ci-and-deploy.yml)
[![Live Demo](https://img.shields.io/badge/Live_Web_Demo-Try_Now-F5B83D?style=for-the-badge&logo=flutter&logoColor=121212)](https://xzasakue12.github.io/pawpaths-demo/)
[![Portfolio](https://img.shields.io/badge/Portfolio-xzasakue12.github.io-34D399?style=for-the-badge&logo=githubpages&logoColor=121212)](https://xzasakue12.github.io/)

PawPaths started as my B.Sc. research project: an Android app that tracks a pet's GPS position on a map and alerts the owner the moment it leaves a safe zone. This repository rebuilds its core in **Flutter** as a web demo, with a simulated GPS feed so it runs in any browser without a device or a login.

- **Live demo:** https://xzasakue12.github.io/pawpaths-demo/
- **Portfolio:** https://xzasakue12.github.io/

![PawPaths desktop showcase: research summary, framed phone with an exit alert, live geofence monitor](docs/screenshots/desktop.jpg)

| Live map | Safe zone | Activity | Pets |
| --- | --- | --- | --- |
| ![Live tracking inside the safe zone](docs/screenshots/mobile-track.jpg) | ![Safe-zone sheet with radius slider](docs/screenshots/mobile-zone.jpg) | ![Walk summary and alert timeline](docs/screenshots/mobile-activity.jpg) | ![Pet profiles](docs/screenshots/mobile-pets.jpg) |

---

## Original research vs this demo

| | Original research app | This Flutter demo |
| --- | --- | --- |
| Platform | Android | Flutter (web build, Android target included) |
| Map | Google Maps | `flutter_map` + OpenStreetMap tiles |
| Location | Real device GPS | Simulated GPS with the error measured in the study |
| Accounts & data | Firebase Auth + Cloud Firestore | Saved on the device with `HydratedBloc` |
| Evaluation | Field tests and a user study with 5 cat owners | 61 automated tests |

Numbers carried over from the research:

- **GPS accuracy 14.5–21.6 m** in field tests. The simulator draws its error from this range.
- **Safe-zone radius 50–1,000 m**, the same limits as the original geofence dialog. The research cites Huang et al. (2018): about 75% of lost cats were found within 500 m of where they went missing.

## What you can try

- **Track (live map):** start a session and watch the pet's trail, accuracy circle, inner dashed **hysteresis band**, live GPS status pill, speed, distance from home and elapsed time update every fix.
- **1-click Field-Test Scenarios (desktop):** trigger a live walk, simulate an instant geofence escape, or swap safe-zone radius presets (`100 / 200 / 500 m`) right from the desktop telemetry studio panel — with an ambient radar halo synced to safe/alert status.
- **Safe-zone alerts:** set the radius with a slider or presets (100 / 200 / 500 m), centre the zone on home or on the pet, turn alerts on or off. Press **Simulate escape** and one exit alert fires, then a "returned" event when the pet walks back.
- **Tracking settings & live monitor:** maximum session length, maximum trail points and update interval (the three settings from the original app), plus clickable `×1 / ×4 / ×10` playback speed directly in the Live Geofence Monitor header alongside a glowing-tip distance sparkline.
- **Pets:** add, edit and remove pets (name, species, breed, age) with validation, and pick which pet to track.
- **Activity:** totals, distance per walk, a timeline of starts, exits and returns, and a card for every finished walk.
- **Persistence:** reload the page and the zone, settings, pets and history come back.

## How the geofence works

```mermaid
flowchart LR
    SRC["LocationSource<br/>(simulated GPS)"] -- "GpsFix stream" --> BLOC["TrackingBloc<br/>(HydratedBloc)"]
    BLOC -- "distance vs radius<br/>+ accuracy margin" --> ZONE{"inside / outside"}
    ZONE -- "first exit" --> ALERT["Alert banner + Exited event"]
    ZONE -- "back inside" --> RET["Returned event"]
    BLOC --> UI["Map, monitor, activity"]
```

- **Haversine distance** from the zone centre on every fix.
- **No alert spam at the edge:** a pet counts as back inside only below `radius - min(accuracy, 10% of radius)`, so GPS jitter around the boundary cannot fire repeated alerts.
- **Distance walked** is speed × time, not the sum of jumps between noisy fixes, so standing still does not add metres.
- **Noise model:** GPS error is correlated from one fix to the next (like a real receiver), not independent random jumps.
- **Auto-stop** when the session reaches its maximum length; the trail keeps only the newest N points.

## Built with

- Flutter 3, Dart 3
- `flutter_bloc` / `hydrated_bloc` for state and on-device persistence
- `go_router` (stateful shell with three tabs), `get_it` for dependency injection
- `flutter_map` + `latlong2` with OpenStreetMap tiles
- `bloc_test` + `mocktail` for tests
- GitHub Actions: analyze, test, then deploy the WebAssembly build to GitHub Pages

```text
lib/
├── core/            # theme, motion, router, DI, desktop showcase shell, shared widgets
└── features/
    ├── tracking/    # geo maths, models, LocationSource + simulator, TrackingBloc, map page
    ├── pets/        # Pet model, PetsCubit, pets page and form
    └── activity/    # summary, distance chart, timeline, walk cards
```

## Tests (61 passing)

| Suite | What it covers |
| --- | --- |
| `geo_test.dart` | Haversine distance and bearing, offsets, zone hysteresis, distance formatting |
| `simulated_location_source_test.dart` | Accuracy stays in 14.5–21.6 m, pet stays near home, fixes scatter like real GPS, escape runs out and comes back |
| `tracking_bloc_test.dart` | Start / stop, one alert per exit, return event, auto-stop, trail limit, settings and zone changes, JSON round-trip |
| `pets_cubit_test.dart` | Add, edit, remove, validation, active pet, JSON round-trip |
| `app_test.dart` | Tabs, start / stop, add pet and validation, empty activity, desktop 1-click scenarios / radius presets / speed toggle, and tablet layouts |

## Credits

- Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors.
- [Manrope](https://github.com/sharanda/manrope) font, SIL Open Font License 1.1 (`assets/fonts/OFL-Manrope.txt`).
- Paw icon from Material Icons (Apache 2.0).
- All pets, places and walks in the demo are made up; the map centres on a public park in Bangkok.
