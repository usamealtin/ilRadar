<img src="harita/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="İlRadar app icon" width="88" align="right">

# İlRadar

A SwiftUI geography game for iOS. Find all 81 provinces of Türkiye by tapping an interactive map. Play at your own pace, race a 60-second timer or use historical clues to identify a province.

The game interface is in Turkish. [Türkçe proje açıklaması](README.tr.md)

## Screenshots

| 81 Provinces | Blind Map | Mastery Passport |
| :---: | :---: | :---: |
| ![Color-coded map with Kayseri as the target](docs/screenshots/map.jpg) | ![Find Bitlis using province outlines alone](docs/screenshots/blind.jpg) | ![Regional progress and personal records](docs/screenshots/passport.jpg) |

## Play

Choose a mode, read the prompt and tap a province. Pinch to zoom and drag to pan. The passport tracks the provinces you have mastered, your best Blitz score and your longest survival streak on the device.

| Mode | Challenge |
| --- | --- |
| 81 İl | Find each province by name. |
| Plaka Avı | Match a vehicle registration code to its province. |
| Kör Harita | Read the boundaries without regional colors. |
| Dedektif | Solve geographic clues. |
| Kültür & Miras | Identify places from cultural and historical clues. |
| 60sn Blitz | Score as many points as possible in one minute. |
| 3 Can | Keep your streak going with three lives. |

## Run in Xcode

1. Clone this repository or extract the ZIP from **Code → Download ZIP**.
2. Open [harita.xcodeproj](harita.xcodeproj) in Xcode on macOS.
3. Select the **harita** scheme and an iPhone simulator running iOS 17.5 or later.
4. Press **⌘R** to build and run.

For a physical device, choose your development team under **Signing & Capabilities** and set a unique bundle identifier.

## How the map works

[TurkeyGeoJSONLoader.swift](harita/TurkeyGeoJSONLoader.swift) reads the bundled [province boundaries](harita/tr-cities.geojson) with MapKit and normalizes the coordinates. [TurkeyMapView.swift](harita/TurkeyMapView.swift) draws the map and handles touches, zoom and pan.

[GameEngine.swift](harita/GameEngine.swift) manages rounds, scoring, lives and the timer. [Models.swift](harita/Models.swift) defines the provinces, clues and passport records. [ContentView.swift](harita/ContentView.swift) brings the map, prompts and score display together.
