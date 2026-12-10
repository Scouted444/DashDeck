import SwiftUI
import MapKit

struct MapTile: View {
    @State private var position: MapCameraPosition = .userLocation(fallback: .automatic)

    var body: some View {
        Map(position: $position, interactionModes: []) {
            UserAnnotation()
        }
        .mapStyle(.standard(pointsOfInterest: .excludingAll))
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .allowsHitTesting(false)
    }
}

struct MapFullView: View {
    private let location = LocationService.shared

    @State private var position: MapCameraPosition = .userLocation(followsHeading: true, fallback: .automatic)
    @State private var query = ""
    @State private var results: [MKMapItem] = []
    @State private var selected: MKMapItem?
    @State private var route: MKRoute?
    @State private var searching = false
    @FocusState private var searchFocused: Bool

    var body: some View {
        Map(position: $position, selection: $selected) {
            UserAnnotation()
            ForEach(results, id: \.self) { item in
                Marker(item: item).tag(item)
            }
            if let route {
                MapPolyline(route).stroke(.blue, style: StrokeStyle(lineWidth: 7, lineCap: .round, lineJoin: .round))
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .all, showsTraffic: true))
        .mapControls {
            MapUserLocationButton()
            MapCompass()
            MapPitchToggle()
            MapScaleView()
        }
        .safeAreaInset(edge: .top) { searchBar }
        .safeAreaInset(edge: .bottom) {
            if let selected { destinationCard(selected) }
        }
        .onChange(of: selected) { _, item in
            route = nil
            if let item { Task { await calculateRoute(to: item) } }
        }
    }

    // MARK: Search

    private var searchBar: some View {
        HStack(spacing: 10) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField("Search places", text: $query)
                .focused($searchFocused)
                .submitLabel(.search)
                .onSubmit { Task { await search() } }
            if searching { ProgressView() }
            if !query.isEmpty || !results.isEmpty {
                Button {
                    query = ""; results = []; selected = nil; route = nil
                    position = .userLocation(followsHeading: true, fallback: .automatic)
                } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(.secondary) }
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .padding(.horizontal)
        .padding(.top, 6)
    }

    private func search() async {
        let text = query.trimmingCharacters(in: .whitespaces)
        guard !text.isEmpty else { return }
        searching = true
        defer { searching = false }
        searchFocused = false

        let req = MKLocalSearch.Request()
        req.naturalLanguageQuery = text
        if let c = location.location?.coordinate {
            req.region = MKCoordinateRegion(center: c, latitudinalMeters: 30_000, longitudinalMeters: 30_000)
        }
        do {
            let resp = try await MKLocalSearch(request: req).start()
            results = resp.mapItems
            selected = nil
            route = nil
            position = .automatic
        } catch {
            results = []
        }
    }

    // MARK: Routing

    private func calculateRoute(to item: MKMapItem) async {
        let req = MKDirections.Request()
        req.source = MKMapItem.forCurrentLocation()
        req.destination = item
        req.transportType = .automobile
        if let r = try? await MKDirections(request: req).calculate().routes.first {
            route = r
            withAnimation { position = .rect(r.polyline.boundingMapRect.insetBy(dx: -2000, dy: -2000)) }
        }
    }

    private func destinationCard(_ item: MKMapItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(item.name ?? "Destination").font(.title3.bold())
            if let route {
                let mins = Int(route.expectedTravelTime / 60)
                Text("\(mins >= 60 ? "\(mins / 60) h \(mins % 60) min" : "\(mins) min") · \(Units.distance(route.distance, mph: SharedStore.useMPH))")
                    .foregroundStyle(.secondary)
            } else {
                Text("Finding route…").foregroundStyle(.secondary)
            }
            HStack {
                Button {
                    item.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
                } label: {
                    Label("Go (turn-by-turn)", systemImage: "arrow.triangle.turn.up.right.circle.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                Button("Close") { selected = nil; route = nil }
                    .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding()
    }
}
