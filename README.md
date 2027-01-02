# birdo

A small native macOS and iOS app that shows which birds your [BirdNET-Go](https://github.com/tphakala/birdnet-go) station is hearing right now.

birdo mirrors the "currently hearing" section of the BirdNET-Go dashboard in a compact window you can leave in the corner of your screen. Each bird appears as a card with its photo, common and scientific names, and the microphone that heard it. A play button streams the recorded clip. When the yard is quiet, the app shows a simple "Listening…" state. A second tab, **Today**, lists every species heard so far today with its detection count.

[![Download on the App Store](docs/app-store-badge.svg)](https://apps.apple.com/us/app/birdo-see-your-bird-friends/id6818496686)

![birdo showing three birds currently being heard](Screenshot.png)

## Features

- **Live updates** over the BirdNET-Go server-sent event stream — no polling, no page refreshes
- **One card per active bird**, with photo, names, and audio source; cards animate in and out as birds start and stop singing
- **Clip playback**: hear the actual recording that triggered each detection
- **Today tab**: every species heard today, most detections first, with the time each was last heard; refreshes once a minute and within seconds of each new detection
- **Connection status** at a glance, with automatic reconnection and backoff
- **Native SwiftUI** throughout — no webview
- **iOS companion** with the same live list, plus a **"Most Heard" widget** for the Home Screen, Lock Screen, and StandBy
- **Apple Watch app** with today's list, plus "Most Heard", "Today", and "Recent Activity" complications

## Requirements

- macOS 26, iOS 26, or watchOS 26 or later
- A running [BirdNET-Go](https://github.com/tphakala/birdnet-go) instance reachable from your device (v2 API)

## Getting started

1. Open `birdo.xcodeproj` in Xcode 26 or later.
2. Build and run (⌘R).
3. On first launch, enter your BirdNET-Go server URL. birdo verifies the server answers before saving.

Change the server later in **Settings** (⌘,); the app reconnects immediately.

### iOS

The `birdoiOS` scheme builds the iPhone and iPad app together with its widget extension. The app itself works like the Mac version while it is open. Because iOS does not let an app keep the event stream open in the background, the widget takes a different approach:

- **Most Heard** shows the species detected most often in a trailing window (10, 15, 30, or 60 minutes; default 15) and refreshes on roughly the same cadence. The system decides the exact refresh time, so the widget shows the time its data was fetched.
- Medium and large sizes list the runners-up; Lock Screen sizes show the top bird and its count.
- When the window is quiet, the widget shows the last bird heard and when. When the server is unreachable, it keeps the last result and marks it as stale.
- The window length is set in the app's Settings and can be overridden per widget by long-pressing it and choosing **Edit Widget**.

The widget reads the server URL from an App Group shared with the app, so add the widget after connecting the app once.

### Apple Watch

The watch app installs with the iPhone app and lists the species heard today. It has no settings: the iPhone sends it the server address, so connect the iPhone app first.

The **Most Heard** complication shows the bird detected most often in the last 30 minutes and refreshes about that often:

- **Rectangular** lists the top three birds, with counts where they fit.
- **Corner** and **inline** show the bird's name. Long names lose their leading words when space is short, so "White-throated Sparrow" becomes "Sparrow". Names in other languages are cut off at the end instead.
- **Circular** puts the name on the curved text around the top slot of faces such as Infograph. Other circular slots have no room for a name and show only a symbol.

**Today** shows how many species were heard since midnight at the server. Rectangular adds a chart of detections in each hour of the day.

**Recent Activity** shows how many detections there were in the last 30 minutes, and from how many species. Rectangular adds the top two birds.

All three come in the same four styles, refresh about every 30 minutes, and open the watch app when tapped.

The watch contacts the server itself, over the iPhone's connection, Wi-Fi, or cellular. When it cannot reach the server, the complications keep the last result and mark it as old.

## How it works

birdo talks to seven BirdNET-Go v2 API endpoints:

| Endpoint | Purpose |
|---|---|
| `GET /api/v2/detections/stream` | SSE stream; `pending` events carry the currently-heard birds |
| `GET /api/v2/media/image/{species}` | Species photo |
| `GET /api/v2/audio/{id}` | Recorded clip for a detection |
| `GET /api/v2/detections/recent` | Seeds clip IDs at launch |
| `GET /api/v2/detections` | Widgets and complications: the newest detections, filtered to the window |
| `GET /api/v2/analytics/species/daily` | Today tab, watch app, and Today complication: per-species counts for the current day |
| `GET /api/v2/health` | The server's time zone, which decides when its day starts and ends |

The Mac app is sandboxed with only the outgoing-network entitlement; the iOS app and widget share an App Group for the server URL and cached species photos. Bird photos come from your BirdNET-Go server, which sources them from providers such as [Avicommons](https://avicommons.org); hover over a photo to see its credit.

## Tests

`sharedTests` covers the widget's window, ranking, and caching logic, the Today tab's query helpers, and the watch's settings and name shortening without a server:

```sh
xcodebuild -project birdo.xcodeproj -scheme sharedTests -destination 'platform=macOS' test
```

## License

birdo is licensed under the GNU Affero General Public License v3.0. See [LICENSE](LICENSE) for the full text.
