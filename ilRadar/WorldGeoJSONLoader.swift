import Foundation

enum WorldGeoJSONLoader {
    static func loadCountries(resourceName: String = "world-countries") -> [WorldCountry] {
        if let url = Bundle.main.url(forResource: resourceName, withExtension: "geojson"),
           let data = try? Data(contentsOf: url),
           let parsed = parseGeoJSON(data: data),
           !parsed.isEmpty {
            return parsed
        }
        return fallbackCountries
    }

    static func parseGeoJSON(data: Data) -> [WorldCountry]? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let features = root["features"] as? [[String: Any]] else {
            return nil
        }

        var result: [WorldCountry] = []

        for (index, feature) in features.enumerated() {
            let props = feature["properties"] as? [String: Any] ?? [:]
            let name = (props["NAME_TR"] as? String)
                ?? (props["name"] as? String)
                ?? (props["ADMIN"] as? String)
                ?? (props["NAME"] as? String)
                ?? "Ülke \(index + 1)"
            let region = (props["region"] as? String)
                ?? (props["continent"] as? String)
                ?? (props["CONTINENT"] as? String)
                ?? "Dünya"
            let id = (props["ADM0_A3"] as? String)
                ?? (props["iso_a3"] as? String)
                ?? (props["ISO_A3"] as? String)
                ?? (feature["id"] as? String)
                ?? "\(name)_\(index)"

            guard let geometry = feature["geometry"] as? [String: Any],
                  let type = geometry["type"] as? String else {
                continue
            }

            var rings: [[(lon: Double, lat: Double)]] = []

            if type == "Polygon",
               let coords = geometry["coordinates"] as? [[[Double]]] {
                for ringCoords in coords {
                    let ring = ringCoords.compactMap { pair -> (lon: Double, lat: Double)? in
                        guard pair.count >= 2 else { return nil }
                        return (lon: pair[0], lat: pair[1])
                    }
                    if ring.count >= 3 { rings.append(ring) }
                }
            } else if type == "MultiPolygon",
                      let polys = geometry["coordinates"] as? [[[[Double]]]] {
                for poly in polys {
                    for ringCoords in poly {
                        let ring = ringCoords.compactMap { pair -> (lon: Double, lat: Double)? in
                            guard pair.count >= 2 else { return nil }
                            return (lon: pair[0], lat: pair[1])
                        }
                        if ring.count >= 3 { rings.append(ring) }
                    }
                }
            }

            guard let firstRing = rings.first, !firstRing.isEmpty else { continue }
            let avgLon = firstRing.map(\.lon).reduce(0, +) / Double(firstRing.count)
            let avgLat = firstRing.map(\.lat).reduce(0, +) / Double(firstRing.count)

            result.append(WorldCountry(
                id: id,
                name: name,
                region: region,
                rings: rings,
                centerLat: avgLat,
                centerLon: avgLon
            ))
        }

        return result
    }

    static let fallbackCountries: [WorldCountry] = [
        WorldCountry(
            id: "TUR",
            name: "Türkiye",
            region: "Avrasya",
            rings: [[
                (lon: 26.0, lat: 41.8), (lon: 35.0, lat: 42.1),
                (lon: 44.8, lat: 39.8), (lon: 44.5, lat: 36.8),
                (lon: 36.0, lat: 36.0), (lon: 26.5, lat: 36.7)
            ]],
            centerLat: 39.0,
            centerLon: 35.0
        ),
        WorldCountry(
            id: "FRA",
            name: "Fransa",
            region: "Avrupa",
            rings: [[
                (lon: -4.8, lat: 48.4), (lon: 2.5, lat: 51.0),
                (lon: 7.8, lat: 48.9), (lon: 7.2, lat: 43.7),
                (lon: 3.0, lat: 42.4), (lon: -1.7, lat: 43.4)
            ]],
            centerLat: 46.6,
            centerLon: 2.2
        ),
        WorldCountry(
            id: "DEU",
            name: "Almanya",
            region: "Avrupa",
            rings: [[
                (lon: 6.0, lat: 53.5), (lon: 14.5, lat: 54.3),
                (lon: 15.0, lat: 47.4), (lon: 7.6, lat: 47.6),
                (lon: 6.1, lat: 51.4)
            ]],
            centerLat: 51.1,
            centerLon: 10.4
        ),
        WorldCountry(
            id: "EGY",
            name: "Mısır",
            region: "Afrika",
            rings: [[
                (lon: 25.0, lat: 31.5), (lon: 34.0, lat: 31.2),
                (lon: 36.8, lat: 22.0), (lon: 25.0, lat: 22.0)
            ]],
            centerLat: 26.8,
            centerLon: 30.8
        ),
        WorldCountry(
            id: "BRA",
            name: "Brezilya",
            region: "Güney Amerika",
            rings: [[
                (lon: -73.0, lat: -8.0), (lon: -50.0, lat: 1.5),
                (lon: -35.0, lat: -6.0), (lon: -48.0, lat: -26.0),
                (lon: -57.5, lat: -30.0), (lon: -70.0, lat: -11.0)
            ]],
            centerLat: -14.2,
            centerLon: -51.9
        )
    ]
}

struct WorldCountry: Identifiable, Equatable, Hashable {
    let id: String
    let name: String
    let region: String
    let rings: [[(lon: Double, lat: Double)]]
    let centerLat: Double
    let centerLon: Double
    // Precompute geographic vertices once; zoom and rotation can then redraw at full screen resolution.
    let sphereRings: [[SIMD3<Double>]]

    init(
        id: String,
        name: String,
        region: String,
        rings: [[(lon: Double, lat: Double)]],
        centerLat: Double,
        centerLon: Double
    ) {
        self.id = id
        self.name = name
        self.region = region
        self.rings = rings
        self.centerLat = centerLat
        self.centerLon = centerLon
        self.sphereRings = rings.map { ring in
            ring.map { point in
                let lat = point.lat * .pi / 180
                let lon = point.lon * .pi / 180
                return SIMD3(cos(lat) * sin(lon), sin(lat), cos(lat) * cos(lon))
            }
        }
    }

    // Test actual country boundaries rather than guessing from the nearest country center.
    func contains(latitude: Double, longitude: Double) -> Bool {
        var containsPoint = false
        for ring in rings where ring.count >= 3 {
            var previous = ring[ring.count - 1]
            for point in ring {
                if (point.lat > latitude) != (previous.lat > latitude) {
                    let cross = point.lon + (latitude - point.lat) *
                        (previous.lon - point.lon) / (previous.lat - point.lat)
                    if longitude < cross {
                        containsPoint.toggle()
                    }
                }
                previous = point
            }
        }
        return containsPoint
    }

    static func == (lhs: WorldCountry, rhs: WorldCountry) -> Bool {
        lhs.id == rhs.id &&
        lhs.name == rhs.name &&
        lhs.region == rhs.region &&
        lhs.centerLat == rhs.centerLat &&
        lhs.centerLon == rhs.centerLon &&
        lhs.rings.count == rhs.rings.count
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
        hasher.combine(name)
        hasher.combine(region)
        hasher.combine(centerLat)
        hasher.combine(centerLon)
        for ring in rings {
            hasher.combine(ring.count)
            for pt in ring {
                hasher.combine(pt.lon)
                hasher.combine(pt.lat)
            }
        }
    }
}
