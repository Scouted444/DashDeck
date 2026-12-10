# DashDeck

A dashboard app for iPhone with CarPlay support. Your home screen is a grid of
"apps" you can add, remove and rearrange:

| App | What it does |
|---|---|
| Clock | Big digital + analog clock, 12/24h |
| Maps | Live map with traffic, search places, driving route + ETA, hand off to Apple Maps for turn-by-turn |
| Music | Your Music library: playlists, all songs, search, shuffle, controls |
| Photos | Slideshow tile + full photo grid and viewer |
| Videos | Videos from Photos, plus videos imported from the Files app |
| Speed | GPS speedometer gauge, max speed, trip distance, altitude |
| Weather | Current conditions + high/low where you are (Open-Meteo, no API key) |
| Compass | Heading and direction |

**Editing the home screen:** tap **Edit** (or long-press a tile → Edit Home Screen).
Tiles wiggle; drag one onto another to swap places, tap the red minus to remove,
and tap **Add App** to add more. The layout is saved automatically.

Mounted on the dash? It works in landscape, and **Settings → Keep screen on**
stops the phone from locking.

## CarPlay

DashDeck shows up in CarPlay two ways:

1. **CarPlay app** (`CarPlay/CarPlaySceneDelegate.swift`) with three tabs:
   - **Dash** – now playing, time/date, speed + trip, weather, heading (refreshes live)
   - **Playlists** and **Songs** – tap to play, opens the CarPlay Now Playing screen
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
