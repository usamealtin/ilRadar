<img src="ilRadar/Assets.xcassets/AppIcon.appiconset/AppIcon.png" alt="ilRadar app icon" width="88" align="right">

# ilRadar

A SwiftUI geography game for iOS. Learn the 81 provinces of Türkiye with province names and license plate codes shown together on an interactive map, then explore the world on a rotatable, zoomable globe. Play at your own pace, race a 60-second timer or use historical clues to identify a province.

The game interface is in Turkish. [Türkçe proje açıklaması](README.tr.md)

## Screenshots

| Türkiye | Mastery Passport |
| :---: | :---: |
| ![Color-coded map with Kayseri as the target](docs/screenshots/map.jpg) | ![Regional progress and personal records](docs/screenshots/passport.jpg) |

## Play

Choose a mode from the top menu, read the prompt and tap the correct province or country. Pinch to zoom, drag to pan the Türkiye map or rotate the globe. The passport tracks mastered Turkish provinces and world countries/territories, progress by region and continent, your best 60-second score and your longest three-life streak on the device. World mode shows the number of countries found during the current game.

| Mode | Challenge |
| --- | --- |
| Türkiye | Find all 81 provinces in one round using each province’s license plate code and name together (e.g. 01 Adana). |
| Dünya | Find countries and territories by rotating and zooming the interactive globe. |
| Dedektif | Alternate between geographic clues and cultural or historical clues. |
| Meydan Okuma | Choose 60 Saniye to race against the clock, or 3 Can to protect a three-life streak. |

## Run in Xcode

1. Clone this repository or extract the ZIP from **Code → Download ZIP**.
2. Open [ilRadar.xcodeproj](ilRadar.xcodeproj) in Xcode on macOS.
3. Select the **ilRadar** scheme and an iPhone simulator running iOS 17.5 or later.
4. Press **⌘R** to build and run.

For a physical device, choose your development team under **Signing & Capabilities** and set a unique bundle identifier.

## How the map works

[TurkeyGeoJSONLoader.swift](ilRadar/TurkeyGeoJSONLoader.swift) reads the bundled [province boundaries](ilRadar/tr-cities.geojson) with MapKit and normalizes the coordinates. [TurkeyMapView.swift](ilRadar/TurkeyMapView.swift) draws the map and handles touches, zoom and pan.

[WorldGeoJSONLoader.swift](ilRadar/WorldGeoJSONLoader.swift) loads the bundled [world boundaries](ilRadar/world-countries.geojson). [WorldGlobeView.swift](ilRadar/WorldGlobeView.swift) projects longitude and latitude onto an interactive globe and handles rotation, zoom and country selection.

[GameEngine.swift](ilRadar/GameEngine.swift) manages rounds, scoring, lives and the timer. [Models.swift](ilRadar/Models.swift) defines the provinces, clues and passport records. [ContentView.swift](ilRadar/ContentView.swift) brings the map, prompts and score display together.

## Map data

The world map uses Natural Earth’s 1:50m Admin 0 dataset (242 country and territory features). [Made with Natural Earth](https://www.naturalearthdata.com/) · [Terms of use](https://www.naturalearthdata.com/about/terms-of-use/). Both maps are bundled with the app.
