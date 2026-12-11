import Foundation
import Security

/// Spotify sign-in tokens, shared by the app and the widgets through the App Group
/// (Keychain with the group as access group; App Group defaults as a fallback).
/// Also a minimal Web API client the widgets use for now playing + controls.
enum SpotifyAuth {
    private static let service = "com.scouted444.dashdeck.spotify"
    private static let refreshKey = "refresh"
    private static let accessKey = "spotify.access"
    private static let expiryKey = "spotify.expiry"

    // MARK: Client ID

    static var clientID: String {
        if let s = SharedStore.defaults.string(forKey: "spotifyClientID"), !s.isEmpty { return s }
        let baked = (Bundle.main.object(forInfoDictionaryKey: "SpotifyClientID") as? String) ?? ""
        return baked.hasPrefix("$(") ? "" : baked
    }

    // MARK: Stored tokens

    static var refreshToken: String? {
        // Shared defaults first-class fallback: if a sideloader renamed the keychain group, the
        // widgets can still find the token through the (resolved) App Group.
        get { keychainGet() ?? SharedStore.defaults.string(forKey: "spotify.refreshFallback") }
        set {
            if !keychainSet(newValue) {
                SharedStore.defaults.set(newValue, forKey: "spotify.refreshFallback")
            } else {
                SharedStore.defaults.removeObject(forKey: "spotify.refreshFallback")
            }
        }
    }

    static var isConnected: Bool { refreshToken != nil }

    static func store(access: String, expiresIn: Int, refresh: String?) {
        SharedStore.defaults.set(access, forKey: accessKey)
        SharedStore.defaults.set(Date().addingTimeInterval(TimeInterval(expiresIn - 60)).timeIntervalSince1970, forKey: expiryKey)
        if let refresh { refreshToken = refresh }
    }

    static func signOut() {
        refreshToken = nil
        SharedStore.defaults.removeObject(forKey: accessKey)
        SharedStore.defaults.removeObject(forKey: expiryKey)
    }

    // MARK: Tokens

    enum AuthError: Error { case notConnected, rejected }

    /// A valid access token, refreshing it if needed.
    static func accessToken() async throws -> String {
        if let t = SharedStore.defaults.string(forKey: accessKey),
           Date().timeIntervalSince1970 < SharedStore.defaults.double(forKey: expiryKey) {
            return t
        }
        guard let refresh = refreshToken else { throw AuthError.notConnected }
        do {
            return try await refreshAccess(using: refresh)
        } catch AuthError.rejected {
            // Spotify rotates refresh tokens. If the app or a widget refreshed at the
            // same moment, a newer token is stored now — use that instead of giving up.
            try? await Task.sleep(for: .milliseconds(600))
            if let t = SharedStore.defaults.string(forKey: accessKey),
               Date().timeIntervalSince1970 < SharedStore.defaults.double(forKey: expiryKey) {
                return t
            }
            if let newer = refreshToken, newer != refresh {
                return try await refreshAccess(using: newer)
            }
            throw AuthError.rejected
        }
    }

    /// Clears the cached access token (after a 401).
    static func invalidateAccess() {
        SharedStore.defaults.removeObject(forKey: expiryKey)
    }

    private static func refreshAccess(using refresh: String) async throws -> String {
        let t = try await tokenRequest(["grant_type": "refresh_token", "refresh_token": refresh, "client_id": clientID])
        store(access: t.access_token, expiresIn: t.expires_in, refresh: t.refresh_token)
        return t.access_token
    }

    struct TokenResponse: Decodable {
        let access_token: String
        let expires_in: Int
        let refresh_token: String?
    }

    static func tokenRequest(_ form: [String: String]) async throws -> TokenResponse {
        var req = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        req.httpMethod = "POST"
        req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        var comps = URLComponents()
        comps.queryItems = form.map { URLQueryItem(name: $0.key, value: $0.value) }
        req.httpBody = comps.percentEncodedQuery?.replacingOccurrences(of: "+", with: "%2B").data(using: .utf8)
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if code == 400 || code == 401 { throw AuthError.rejected }
        return try JSONDecoder().decode(TokenResponse.self, from: data)
    }

    // MARK: Minimal Web API (used by widgets)

    static func call(_ method: String, _ path: String, query: [URLQueryItem] = []) async throws -> (Data, Int) {
        let token = try await accessToken()
        var comps = URLComponents(string: "https://api.spotify.com/v1" + path)!
        if !query.isEmpty { comps.queryItems = query }
        var req = URLRequest(url: comps.url!)
        req.httpMethod = method
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if method != "GET" { req.httpBody = Data() }
        let (data, resp) = try await URLSession.shared.data(for: req)
        let code = (resp as? HTTPURLResponse)?.statusCode ?? 0
        if code == 401 { invalidateAccess() }
        return (data, code)
    }

    struct Playing {
        var title: String
        var artist: String
        var artURL: URL?
        var isPlaying: Bool
        var device: String?
    }

    /// What's playing right now, or nil if nothing is.
    static func nowPlaying() async throws -> Playing? {
        let (data, code) = try await call("GET", "/me/player", query: [URLQueryItem(name: "additional_types", value: "episode")])
        guard code == 200, !data.isEmpty else { return nil }
        struct Img: Decodable { let url: String }
        struct Name: Decodable { let name: String }
        struct Item: Decodable {
            let name: String
            let artists: [Name]?
            let show: Name?
            let album: Album?
            let images: [Img]?
            struct Album: Decodable { let images: [Img]? }
        }
        struct State: Decodable { let is_playing: Bool; let item: Item?; let device: Name? }
        let s = try JSONDecoder().decode(State.self, from: data)
        guard let item = s.item else { return nil }
        // Smallest image that's still ≥ 200px keeps widget memory low.
        let imgs = item.album?.images ?? item.images ?? []
        let art = (imgs.count > 1 ? imgs[1] : imgs.first).flatMap { URL(string: $0.url) }
        return Playing(title: item.name,
                       artist: item.artists?.map(\.name).joined(separator: ", ") ?? item.show?.name ?? "",
                       artURL: art, isPlaying: s.is_playing, device: s.device?.name)
    }

    static func togglePlayback() async {
        let playing = (try? await nowPlaying())?.isPlaying ?? false
        _ = try? await call("PUT", playing ? "/me/player/pause" : "/me/player/play")
    }

    static func next() async { _ = try? await call("POST", "/me/player/next") }
    static func previous() async { _ = try? await call("POST", "/me/player/previous") }

    // MARK: Keychain (shared through the App Group)

    private static func baseQuery(group: Bool) -> [String: Any] {
        var q: [String: Any] = [kSecClass as String: kSecClassGenericPassword,
                                kSecAttrService as String: service,
                                kSecAttrAccount as String: refreshKey]
        if group { q[kSecAttrAccessGroup as String] = SharedStore.groupID }
        return q
    }

    @discardableResult
    private static func keychainSet(_ value: String?) -> Bool {
        let q = baseQuery(group: true)
        SecItemDelete(q as CFDictionary)
        guard let value, let data = value.data(using: .utf8) else { return true }
        var add = q
        add[kSecValueData as String] = data
        add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
        return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
    }

    private static func keychainGet() -> String? {
        var q = baseQuery(group: true)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: AnyObject?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let data = out as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }
}
