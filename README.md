# DashDeck

A dashboard app for iPhone with CarPlay support. Your home screen is a grid of
"apps" you can add, remove and rearrange:

| App | What it does |
|---|---|
| Clock | Big digital + analog clock, 12/24h |
| Maps | Live map with traffic, search places, driving route + ETA, hand off to Apple Maps for turn-by-turn |
| Music | Your Apple Music library: playlists, all songs, search, shuffle, controls |
| Spotify | Now playing + controls, playlists, liked songs, pick which device plays |
| Photos | Slideshow tile + full photo grid and viewer |
| Videos | Videos from Photos, plus videos imported from the Files app |
| Speed | GPS speedometer gauge, max speed, trip distance, altitude |
| Weather | Current conditions + high/low where you are (Open-Meteo, no API key) |
| Compass | Heading and direction |

**Tile sizes:** every app comes in **Small** (1×1), **Wide** (2×1) and **Large** (2×2),
and each size shows more (e.g. Large Clock is analog, Large Speed is a gauge,
Large Weather shows the next few hours).

**Editing the home screen:** long-press a tile to change its size or remove it,
or tap **⋯ → Edit Home Screen**. While editing, drag tiles to reorder, use the
corner arrows to resize, and the minus to remove. **+** opens the app picker,
where you can preview any app at each size before adding it.

Mounted on the dash? It works in landscape, and **Settings → Keep screen on**
stops the phone from locking.

## Spotify

DashDeck talks to Spotify through its Web API (playback control needs **Spotify Premium**):

1. Go to [developer.spotify.com/dashboard](https://developer.spotify.com/dashboard) and create an app.
2. Add the redirect URI `dashdeck://spotify-callback` and tick **Web API**.
3. Copy the **Client ID**, then in DashDeck go to **Settings → Spotify**, paste it and tap **Connect**.

Optional: save it as a repository secret named `SPOTIFY_CLIENT_ID` and every
release will have it built in, so you only need to tap Connect.

Spotify limits personal developer apps to 5 users. If nothing plays, open the
Spotify app once so it shows up as a device (or pick one with the speaker button).

## CarPlay

DashDeck shows up in CarPlay two ways:

1. **CarPlay app** (`CarPlay/CarPlaySceneDelegate.swift`) with three tabs:
   - **Dash** – now playing, time/date, speed + trip, weather, heading (refreshes live)
   - **Music** – Apple Music playlists and songs, opens the CarPlay Now Playing screen
   - **Spotify** – play/pause, skip, shuffle liked songs, play your playlists
2. **CarPlay Dashboard widgets** (iOS 26+) – **Clock** and **Weather**. On the
   car screen, swipe left on the CarPlay Dashboard and add them.

Apple only lets apps use its own CarPlay templates (lists, grids, now playing),
so Photos, Videos and the custom-drawn screens stay on the phone.

### The entitlement catch

The CarPlay app needs Apple's `com.apple.developer.carplay-audio` entitlement.
- **Xcode Simulator:** works as-is. Run the app, then in the Simulator menu choose
  I/O → External Displays → CarPlay.
- **Real car:** Apple has to grant the entitlement to your developer account
  (request at developer.apple.com/contact/carplay). Free sideloading
  (AltStore, Sideloadly) strips it, so the CarPlay *app* won't appear — but the
  **widgets work in the car without it** (iOS 26+).

## Building

The Xcode project is generated from `project.yml` with [XcodeGen](https://github.com/yonaskolb/XcodeGen).

**With a Mac:**
```sh
brew install xcodegen
xcodegen generate
open DashDeck.xcodeproj
```
Pick your Apple ID team under Signing & Capabilities for both targets, then run.

**Without a Mac:** grab `DashDeck.ipa` from the latest
[Release](../../releases/latest) and install it with Sideloadly or AltStore.
Every push to `main` builds a new unsigned IPA and publishes it as a release
(`.github/workflows/build.yml`).

Requires iOS 17+. CarPlay widgets require iOS 26+.
