import Foundation
import UIKit
import CryptoKit
import AuthenticationServices
import SwiftUI
import Observation
import WidgetKit

/// Spotify through the Web API (no SDK needed).
///
/// Setup: create an app at developer.spotify.com/dashboard, add the redirect URI
/// `dashdeck://spotify-callback`, tick "Web API", and paste the Client ID into
/// DashDeck → Settings → Spotify (or set the SPOTIFY_CLIENT_ID repo secret so
/// it's baked into the build). Controlling playback needs Spotify Premium.
@Observable
final class SpotifyService {
    static let shared = SpotifyService()

    static let redirectURI = "dashdeck://spotify-callback"
    static let callbackScheme = "dashdeck"
    private static let scopes = [
        "user-read-playback-state", "user-modify-playback-state", "user-read-currently-playing",
        "playlist-read-private", "playlist-read-collaborative", "user-library-read"
    ].joined(separator: " ")

    // MARK: Public state

    struct NowPlaying: Equatable {
        var title: String
        var artist: String
        var uri: String
        var artURL: URL?
        var isPlaying: Bool
        var progressMs: Int
        var durationMs: Int
        var deviceName: String?
        var fetchedAt: Date
    }

    struct Playlist: Identifiable, Hashable {
        var id: String
        var name: String
        var uri: String
        var imageURL: URL?
        var trackCount: Int?
        var owner: String?
    }

    struct Track: Identifiable, Hashable {
        var id: String { uri }
        var name: String
        var artist: String
        var uri: String
        var imageURL: URL?
    }

    struct Device: Identifiable, Hashable {
        var id: String
        var name: String
        var type: String
        var isActive: Bool
    }

    var isConnected: Bool = {
        // One-time move of a token saved by older builds into the shared store (for widgets).
        if let old = Keychain.get("spotify.refresh"), SpotifyAuth.refreshToken == nil {
            SpotifyAuth.refreshToken = old
            Keychain.set(nil, for: "spotify.refresh")
        }
        return SpotifyAuth.isConnected
    }()
    var nowPlaying: NowPlaying?
    var artImage: UIImage?
    var playlists: [Playlist] = []
    var likedSongs: [Track] = []
    var devices: [Device] = []
    var errorMessage: String?
    var isBusy = false

    /// Client ID: Settings value first, otherwise the one baked into Info.plist.
    var clientID: String {
        get { SpotifyAuth.clientID }
        set {
            SharedStore.defaults.set(newValue.trimmingCharacters(in: .whitespacesAndNewlines), forKey: "spotifyClientID")
            clientIDVersion += 1
        }
    }
    private var clientIDVersion = 0 // makes `clientID` observable
    var hasClientID: Bool { _ = clientIDVersion; return !clientID.isEmpty }

    // MARK: Private

    @ObservationIgnored private var pollTask: Task<Void, Never>?
    @ObservationIgnored private var lastArtURL: URL?

    // MARK: Sign in / out

    @MainActor
    func connect(using session: WebAuthenticationSession) async {
        guard hasClientID else { errorMessage = "Add your Spotify Client ID first."; return }
        errorMessage = nil
        let verifier = Self.randomString(64)
        let challenge = Self.base64url(Data(SHA256.hash(data: Data(verifier.utf8))))
        let state = Self.randomString(16)

        var comps = URLComponents(string: "https://accounts.spotify.com/authorize")!
        comps.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "redirect_uri", value: Self.redirectURI),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "scope", value: Self.scopes),
            URLQueryItem(name: "state", value: state)
        ]

        do {
            let callback = try await session.authenticate(using: comps.url!,
                                                          callbackURLScheme: Self.callbackScheme,
                                                          preferredBrowserSession: .shared)
            let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
            if let err = items.first(where: { $0.name == "error" })?.value {
                errorMessage = err == "access_denied" ? "Spotify sign-in was cancelled." : "Spotify error: \(err)"
                return
            }
            guard items.first(where: { $0.name == "state" })?.value == state,
                  let code = items.first(where: { $0.name == "code" })?.value else {
                errorMessage = "Spotify sign-in failed."
                return
            }
            let t = try await SpotifyAuth.tokenRequest([
                "grant_type": "authorization_code",
                "code": code,
                "redirect_uri": Self.redirectURI,
                "client_id": clientID,
                "code_verifier": verifier
            ])
            SpotifyAuth.store(access: t.access_token, expiresIn: t.expires_in, refresh: t.refresh_token)
            WidgetCenter.shared.reloadTimelines(ofKind: "DashDeckSpotify")
            isConnected = true
            start()
            await loadLibrary()
        } catch let e as ASWebAuthenticationSessionError where e.code == .canceledLogin {
            // user closed the sheet
        } catch {
            errorMessage = "Spotify sign-in failed: \(error.localizedDescription)"
        }
    }

    @MainActor
    func disconnect() {
        pollTask?.cancel()
        pollTask = nil
        SpotifyAuth.signOut()
        isConnected = false
        WidgetCenter.shared.reloadTimelines(ofKind: "DashDeckSpotify")
        nowPlaying = nil
        artImage = nil
        playlists = []
        likedSongs = []
        devices = []
    }

    // MARK: Polling

    /// Starts refreshing "now playing" every few seconds (safe to call repeatedly).
    func start() {
        guard isConnected, pollTask == nil else { return }
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                await self?.refreshPlayback()
                try? await Task.sleep(for: .seconds(4))
            }
        }
    }

    // MARK: Playback

    @MainActor
    func refreshPlayback() async {
        guard isConnected else { return }
        do {
            let (data, code) = try await api("GET", "/me/player", query: [URLQueryItem(name: "additional_types", value: "episode")])
            if code == 204 || data.isEmpty { nowPlaying = nil; return }
            guard code == 200 else { return }
            let p = try JSONDecoder().decode(PlaybackDTO.self, from: data)
            guard let item = p.item else { nowPlaying = nil; return }
            let art = (item.album?.images ?? item.images ?? []).first.flatMap { URL(string: $0.url) }
            let artist = item.artists?.map(\.name).joined(separator: ", ") ?? item.show?.name ?? ""
            let changed = nowPlaying?.uri != item.uri || nowPlaying?.isPlaying != p.is_playing
            nowPlaying = NowPlaying(title: item.name, artist: artist, uri: item.uri, artURL: art,
                                    isPlaying: p.is_playing, progressMs: p.progress_ms ?? 0,
                                    durationMs: item.duration_ms ?? 0, deviceName: p.device?.name, fetchedAt: Date())
            if changed { WidgetCenter.shared.reloadTimelines(ofKind: "DashDeckSpotify") }
            if art != lastArtURL {
                lastArtURL = art
                artImage = await Self.downloadImage(art)
            }
        } catch {
            // network hiccup: keep last state
        }
    }

    @MainActor func togglePlay() async {
        guard let np = nowPlaying else { await resume(); return }
        nowPlaying?.isPlaying.toggle()
        _ = try? await api("PUT", np.isPlaying ? "/me/player/pause" : "/me/player/play")
        await refreshSoon()
    }

    @MainActor func next() async {
        _ = try? await api("POST", "/me/player/next")
        await refreshSoon()
    }

    @MainActor func previous() async {
        _ = try? await api("POST", "/me/player/previous")
        await refreshSoon()
    }

    @MainActor func resume() async { await play(body: [:]) }

    @MainActor func play(playlist: Playlist) async { await play(body: ["context_uri": playlist.uri]) }

    @MainActor func play(track: Track, in list: [Track]) async {
        let uris = list.map(\.uri)
        let index = uris.firstIndex(of: track.uri) ?? 0
        await play(body: ["uris": uris, "offset": ["position": index]])
    }

    @MainActor func shuffleLiked() async {
        _ = try? await api("PUT", "/me/player/shuffle", query: [URLQueryItem(name: "state", value: "true")])
        if likedSongs.isEmpty { await loadLikedSongs() }
        guard let first = likedSongs.randomElement() else { return }
        await play(track: first, in: likedSongs)
    }

    @MainActor func transfer(to device: Device) async {
        _ = try? await api("PUT", "/me/player", body: ["device_ids": [device.id], "play": true])
        await refreshSoon()
        await loadDevices()
    }

    /// Starts playback. If Spotify has no active device, picks this phone (or any device) and retries.
    @MainActor
    private func play(body: [String: Any]) async {
        errorMessage = nil
        do {
            var (data, code) = try await api("PUT", "/me/player/play", body: body.isEmpty ? nil : body)
            if code == 404 {
                await loadDevices()
                #if targetEnvironment(macCatalyst)
                let preferred = "computer"
                #else
                let preferred = "smartphone"
                #endif
                let pick = devices.first(where: { $0.type.lowercased() == preferred }) ?? devices.first
                if let pick {
                    (data, code) = try await api("PUT", "/me/player/play",
                                                 query: [URLQueryItem(name: "device_id", value: pick.id)],
                                                 body: body.isEmpty ? nil : body)
                } else {
                    errorMessage = "Open the Spotify app once so it shows up as a device, then try again."
                    return
                }
            }
            if code == 403 {
                errorMessage = Self.message(from: data) ?? "Spotify Premium is needed to control playback."
            } else if code >= 400 {
                errorMessage = Self.message(from: data) ?? "Spotify couldn't start playback (\(code))."
            }
            await refreshSoon()
        } catch {
            errorMessage = "Couldn't reach Spotify."
        }
    }

    @MainActor private func refreshSoon() async {
        try? await Task.sleep(for: .milliseconds(450))
        await refreshPlayback()
    }

    // MARK: Library

    @MainActor
    func loadLibrary() async {
        isBusy = true
        defer { isBusy = false }
        await loadPlaylists()
        await loadLikedSongs()
        await loadDevices()
    }

    @MainActor
    func loadPlaylists() async {
        guard let r = try? await api("GET", "/me/playlists", query: [URLQueryItem(name: "limit", value: "50")]),
              r.1 == 200,
              let page = try? JSONDecoder().decode(PageDTO<PlaylistDTO?>.self, from: r.0) else { return }
        playlists = page.items.compactMap { $0 }.map {
            Playlist(id: $0.id, name: $0.name, uri: $0.uri,
                     imageURL: $0.images?.first.flatMap { URL(string: $0.url) },
                     trackCount: $0.items?.total ?? $0.tracks?.total,
                     owner: $0.owner?.display_name)
        }
    }

    @MainActor
    func loadLikedSongs() async {
        guard let r = try? await api("GET", "/me/tracks", query: [URLQueryItem(name: "limit", value: "50")]),
              r.1 == 200,
              let page = try? JSONDecoder().decode(PageDTO<SavedDTO>.self, from: r.0) else { return }
        likedSongs = page.items.compactMap { $0.track ?? $0.item }.map {
            Track(name: $0.name,
                  artist: $0.artists?.map(\.name).joined(separator: ", ") ?? "",
                  uri: $0.uri,
                  imageURL: ($0.album?.images ?? []).last.flatMap { URL(string: $0.url) })
        }
    }

    @MainActor
    func loadDevices() async {
        guard let resp = try? await api("GET", "/me/player/devices"), resp.1 == 200,
              let r = try? JSONDecoder().decode(DevicesDTO.self, from: resp.0) else { return }
        devices = r.devices.compactMap { d in
            guard let id = d.id else { return nil }
            return Device(id: id, name: d.name, type: d.type ?? "", isActive: d.is_active ?? false)
        }
    }

    // MARK: Networking

    private func api(_ method: String, _ path: String, query: [URLQueryItem] = [],
                     body: [String: Any]? = nil) async throws -> (Data, Int) {
        let token: String
        do {
            token = try await SpotifyAuth.accessToken()
        } catch SpotifyAuth.AuthError.rejected {
            await MainActor.run { self.disconnect(); self.errorMessage = "Spotify signed out. Connect again in Settings." }
            throw URLError(.userAuthenticationRequired)
        }
        var comps = URLComponents(string: "https://api.spotify.com/v1" + path)!
        if !query.isEmpty { comps.queryItems = query }
        var req = URLRequest(url: comps.url!)
        req.httpMethod = method
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        } else if method != "GET" {
            req.httpBody = Data() // Spotify wants Content-Length: 0
        }
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if code == 401 { SpotifyAuth.invalidateAccess() }
        return (data, code)
    }

    // MARK: Helpers

    static func downloadImage(_ url: URL?) async -> UIImage? {
        guard let url, let r = try? await URLSession.shared.data(from: url) else { return nil }
        return UIImage(data: r.0)
    }

    private static func message(from data: Data) -> String? {
        struct E: Decodable { struct Inner: Decodable { let message: String? }; let error: Inner? }
        return (try? JSONDecoder().decode(E.self, from: data))?.error?.message
    }

    private static func randomString(_ n: Int) -> String {
        let chars = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        return String((0..<n).map { _ in chars.randomElement()! })
    }

    private static func base64url(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}

// MARK: - API shapes

private struct ImageDTO: Decodable { let url: String }
private struct NameDTO: Decodable { let name: String }
private struct TotalDTO: Decodable { let total: Int? }

private struct ItemDTO: Decodable {
    let name: String
    let uri: String
    let duration_ms: Int?
    let artists: [NameDTO]?
    let album: AlbumDTO?
    let show: NameDTO?
    let images: [ImageDTO]?
    struct AlbumDTO: Decodable { let images: [ImageDTO]? }
}

private struct PlaybackDTO: Decodable {
    let is_playing: Bool
    let progress_ms: Int?
    let item: ItemDTO?
    let device: DeviceDTO?
}

private struct DeviceDTO: Decodable {
    let id: String?
    let name: String
    let type: String?
    let is_active: Bool?
}

private struct DevicesDTO: Decodable { let devices: [DeviceDTO] }

private struct PageDTO<T: Decodable>: Decodable { let items: [T] }

private struct PlaylistDTO: Decodable {
    let id: String
    let name: String
    let uri: String
    let images: [ImageDTO]?
    let items: TotalDTO?   // field name since Feb 2026
    let tracks: TotalDTO?  // older field name
    let owner: OwnerDTO?
    struct OwnerDTO: Decodable { let display_name: String? }
}

/// /me/tracks rows: `track` (older) or `item` (newer naming).
private struct SavedDTO: Decodable {
    let track: ItemDTO?
    let item: ItemDTO?
}
