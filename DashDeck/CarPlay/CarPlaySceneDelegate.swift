import CarPlay
import MediaPlayer

/// The car-screen side of DashDeck.
///
/// CarPlay only allows Apple's templates (lists, grids, now playing) — no custom
/// drawing, photos or video. DashDeck registers as an *audio* CarPlay app, which
/// gives it three tabs: Dash (live info + now playing), Playlists and Songs.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var interfaceController: CPInterfaceController?
    private var dashTemplate: CPListTemplate?
    private var timer: Timer?

    private let music = MusicService.shared
    private let location = LocationService.shared
    private let weather = WeatherService.shared

    // MARK: Connect / disconnect

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didConnect interfaceController: CPInterfaceController) {
        self.interfaceController = interfaceController
        location.start()

        let dash = CPListTemplate(title: "Dash", sections: dashSections())
        dash.tabTitle = "Dash"
        dash.tabImage = UIImage(systemName: "gauge.with.dots.needle.67percent")
        dashTemplate = dash

        let playlists = CPListTemplate(title: "Playlists", sections: [playlistSection()])
        playlists.tabTitle = "Playlists"
        playlists.tabImage = UIImage(systemName: "music.note.list")

        let songs = CPListTemplate(title: "Songs", sections: [songSection()])
        songs.tabTitle = "Songs"
        songs.tabImage = UIImage(systemName: "music.note")

        let tabs = CPTabBarTemplate(templates: [dash, playlists, songs])
        interfaceController.setRootTemplate(tabs, animated: false, completion: nil)

        timer = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            self?.refreshDash()
        }
    }

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        timer?.invalidate()
        timer = nil
        dashTemplate = nil
        self.interfaceController = nil
    }

    // MARK: Dash tab

    private func refreshDash() {
        dashTemplate?.updateSections(dashSections())
        if let c = location.location?.coordinate {
            Task { await weather.refresh(for: c) } // throttled internally to every 10 min
        }
    }

    private func dashSections() -> [CPListSection] {
        let now = Date()
        let mph = SharedStore.useMPH

        let time = CPListItem(text: Fmt.time(now, use24h: SharedStore.use24h, seconds: false)
                                    + (SharedStore.use24h ? "" : " " + Fmt.amPM(now)),
                              detailText: now.formatted(.dateTime.weekday(.wide).month(.wide).day()),
                              image: UIImage(systemName: "clock.fill"))

        let speed = CPListItem(text: Units.speedString(location.speedMPS, mph: mph),
                               detailText: location.hasFix
                                    ? "Trip \(Units.distance(location.tripMeters, mph: mph)) · Max \(Units.speedString(location.maxSpeedMPS, mph: mph))"
                                    : "Waiting for GPS",
                               image: UIImage(systemName: "speedometer"))

        let weatherItem: CPListItem
        if let w = weather.current {
            weatherItem = CPListItem(text: "\(Units.temp(w.temperatureC)) · \(WeatherAPI.label(for: w.code))",
                                     detailText: "H \(Units.temp(w.highC))  L \(Units.temp(w.lowC))",
                                     image: UIImage(systemName: WeatherAPI.symbol(for: w.code)))
        } else {
            weatherItem = CPListItem(text: "Weather", detailText: "Loading…", image: UIImage(systemName: "cloud.sun.fill"))
        }

        let headingItem: CPListItem
        if let h = location.headingDegrees {
            headingItem = CPListItem(text: "Heading \(Units.cardinal(h))", detailText: "\(Int(h))°",
                                     image: UIImage(systemName: "location.north.line.fill"))
        } else {
            headingItem = CPListItem(text: "Heading", detailText: "—", image: UIImage(systemName: "location.north.line.fill"))
        }

        let np: CPListItem
        if let item = music.nowPlaying {
            np = CPListItem(text: item.title ?? "Unknown",
                            detailText: item.artist,
                            image: music.artwork(item, size: 120) ?? UIImage(systemName: "music.note"))
            np.isPlaying = music.isPlaying
        } else {
            np = CPListItem(text: "Nothing playing",
                            detailText: "Pick something in Playlists or Songs",
                            image: UIImage(systemName: "music.note"))
        }
        np.accessoryType = .disclosureIndicator
        np.handler = { [weak self] _, done in
            self?.showNowPlaying()
            done()
        }

        return [
            CPListSection(items: [np], header: "Music", sectionIndexTitle: nil),
            CPListSection(items: [time, speed, weatherItem, headingItem], header: "Now", sectionIndexTitle: nil)
        ]
    }

    // MARK: Music tabs

    private var maxItems: Int { max(1, CPListTemplate.maximumItemCount - 1) }

    private func playlistSection() -> CPListSection {
        guard music.authorized else { return CPListSection(items: [needsAccessItem()]) }
        let lists = music.playlists
        if lists.isEmpty {
            return CPListSection(items: [CPListItem(text: "No playlists", detailText: nil)])
        }
        let items = lists.prefix(maxItems).map { pl -> CPListItem in
            let it = CPListItem(text: pl.name ?? "Playlist",
                                detailText: "\(pl.count) songs",
                                image: music.artwork(pl.representativeItem, size: 120) ?? UIImage(systemName: "music.note.list"))
            it.accessoryType = .disclosureIndicator
            it.handler = { [weak self] _, done in
                self?.openPlaylist(pl)
                done()
            }
            return it
        }
        return CPListSection(items: items)
    }

    private func songSection() -> CPListSection {
        guard music.authorized else { return CPListSection(items: [needsAccessItem()]) }
        let all = music.songs
        return CPListSection(items: songItems(all))
    }

    private func openPlaylist(_ pl: MPMediaPlaylist) {
        let t = CPListTemplate(title: pl.name ?? "Playlist", sections: [CPListSection(items: songItems(pl.items))])
        interfaceController?.pushTemplate(t, animated: true, completion: nil)
    }

    /// "Shuffle" row followed by the songs. Tapping a song plays the whole list from there.
    private func songItems(_ songs: [MPMediaItem]) -> [CPListItem] {
        guard !songs.isEmpty else { return [CPListItem(text: "No songs", detailText: nil)] }

        let shuffle = CPListItem(text: "Shuffle", detailText: "\(songs.count) songs", image: UIImage(systemName: "shuffle"))
        shuffle.handler = { [weak self] _, done in
            self?.music.play(songs, shuffle: true)
            self?.showNowPlaying()
            done()
        }

        let rows = songs.prefix(maxItems - 1).map { song -> CPListItem in
            let it = CPListItem(text: song.title ?? "Unknown",
                                detailText: song.artist,
                                image: music.artwork(song, size: 120))
            it.handler = { [weak self] _, done in
                self?.music.play(songs, startAt: song)
                self?.showNowPlaying()
                done()
            }
            return it
        }
        return [shuffle] + rows
    }

    private func needsAccessItem() -> CPListItem {
        CPListItem(text: "Open DashDeck on your iPhone", detailText: "Allow Music access in the Music app tile")
    }

    private func showNowPlaying() {
        guard let ic = interfaceController else { return }
        if ic.topTemplate === CPNowPlayingTemplate.shared { return }
        ic.pushTemplate(CPNowPlayingTemplate.shared, animated: true, completion: nil)
    }
}
