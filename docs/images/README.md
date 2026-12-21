# Images

The README and docs images and animations are rendered from HTML mockups in [`mockups/`](mockups), not captured from a running app. The mockups follow the SwiftUI source (sizes, fonts, colors, radii) and use sample data only: the `acme` organization, made-up branches, people, events and a fictional track. Nothing in them comes from a real account, clipboard, calendar or repository.

| File | Scene | Shows |
|---|---|---|
| `hero.png` | `hero.html` | The open notch on the Claude tab under the menu bar: Needs you, Working, Done and Idle sessions with the usage header |
| `home.png` | `home.html` | The open notch on the Home tab: music player and the Claude plan usage card |
| `claude-sessions.png` | `claude-sessions.html` | Used in `docs/nubrix/CLAUDE-CODE.md`. The Claude tab with Needs you, Working, Done and Idle sessions, source labels, branches, context bars and a PR chip |
| `permission-approval.png` | `permission-approval.html` | A Bash permission card with Deny and Allow, and a risky command in the "Allow anyway" state |
| `vitrin.png` | `vitrin.html` | The Vitrin tab with filter chips, cards and the actions menu of a JSON item |
| `vitrin-panel.png` | `vitrin-panel.html` | The Vitrin showcase panel with search and rows, and the Space preview with developer-insight actions |
| `dev-github.png` | `dev-github.html` | The Dev tab on the GitHub switch: review requests, my PRs and Actions runs |
| `dev-servers.png` | `dev-servers.html` | The Dev tab on the Servers and Notifications switches |
| `closed-notch.png` | `closed-notch.html` | Closed-notch states: Claude activity and banners, notchctl, GitHub, screenshot and meeting |
| `music.png` | `music.html` | Closed-notch music activity, the inline volume HUD and the open player with a lyric line |
| `shelf.png` | `shelf.html` | The shelf tab with the quick-share zone and files |
| `calendar.png` | `calendar.html` | The calendar sheet with the month grid and the day panel |
| `notifications.png` | `notifications.html` | The Notifications tab with app filters, two closed-notch banners, and the Other apps settings next to the Full Disk Access guide |
| `tabs.png` | `tabs.html` | Settings, Tabs: reordered tabs, a hidden tab and a tab whose feature is off, next to the resulting notch tab bar |

## Animations

| GIF | MP4 | Scene | Shows |
|---|---|---|---|
| `approve.gif` | `../videos/approve.mp4` | `motion/approve.html` | Claude working in the closed notch, a Bash permission card for `npm test`, a click on Allow, then the Done banner |
| `sessions.gif` | `../videos/sessions.mp4` | `motion/sessions.html` | The pointer opens the notch on the Claude tab, moves over the sessions and clicks the one that needs you |
| `notchctl.gif` | `../videos/notchctl.mp4` | `motion/notchctl.html` | A terminal runs `npm test && notchctl notify ...` and the closed notch shows the Tests passed banner |
| `tour.gif` | `../videos/tour.mp4` | `motion/tour.html` | The notch opens and the pointer clicks through all seven tabs |
| `tabs.gif` | `../videos/tabs.mp4` | `motion/tabs.html` | Settings, Tabs: a tab dragged to the top and one hidden, with the notch tab bar following, then Restore defaults |
| `vitrin.gif` | `../videos/vitrin.mp4` | `motion/vitrin.html` | A copied JSON response lands in the Vitrin tab, a Text filter and Copy pretty JSON from the card's menu |
| `dev.gif` | `../videos/dev.mp4` | `motion/dev.html` | A GitHub review request banner, then the Dev tab on GitHub, Servers (a port copied) and Notifications |
| `notifications.gif` | `../videos/notifications.mp4` | `motion/notifications.html` | WhatsApp and Slack banners on the closed notch, then the Notifications tab filtered to WhatsApp |
| `shelf.gif` | `../videos/shelf.mp4` | `motion/shelf.html` | A file dragged onto the notch lands in the shelf, and a photo dropped on AirDrop |
| `controls.gif` | `../videos/controls.mp4` | `motion/controls.html` | Mute and unmute, the volume slider dragged, and AirPods Pro picked as the sound output |
| `music.gif` | `../videos/music.mp4` | `motion/music.html` | The closed-notch music activity, the volume HUD and the open player with a moving lyric line |
| `calendar.gif` | `../videos/calendar.mp4` | `motion/calendar.html` | The meeting countdown, the meeting card with Join on Home, and the calendar sheet with a day picked |
| `alerts.gif` | `../videos/alerts.mp4` | `motion/alerts.html` | Everyday banners in turn: AirPods battery, sound output, a drive and screen sharing |

## Rendering

`mockups/render.sh` renders every scene, or only the scenes you name, with headless Google Chrome and writes `docs/images/<scene>.png`. The device scale factor is chosen so each image is 1800 px wide (at most 2x), enough for the README width of about 830 px on a Retina display; set `MAX_WIDTH` to change it:

```sh
docs/images/mockups/render.sh
docs/images/mockups/render.sh hero vitrin
```

Each scene sets its size in a `data-size="WxH"` attribute on its root element. Shared styles are in `mockups/kit.css` and icons in `mockups/icons.js`; icons are hand-drawn or Lucide-style SVG, not SF Symbols. `render.sh` runs `optimize_png.py` for a lossless re-encode when Python 3 and numpy are available.

When you change the UI, update the matching scene and re-render. Keep the text legible at the README width of about 830 px (about 9 px or larger after scaling) and each PNG under 1 MB. Use sample data only: no real names, emails, tokens, repositories, home paths or private commands.

### Rendering animations

`mockups/render-motion.sh` renders every scene in `mockups/motion/`, or only the scenes you name. It needs Node 22 or later, Google Chrome and ffmpeg, and writes `docs/images/<scene>.gif` (1280 px wide, 20 fps) for the README and `docs/videos/<scene>.mp4` (full size, 30 fps, H.264):

```sh
docs/images/mockups/render-motion.sh
docs/images/mockups/render-motion.sh approve
```

Each scene defines `window.SCENE = { width, height, duration, fps, render(t) }`, where `render(t)` draws the frame at `t` seconds with no CSS transitions, timers or randomness, so every render gives the same frames. The renderer drives headless Chrome over the DevTools protocol, captures each frame and encodes them with ffmpeg. Shared motion helpers (easing, springs, the notch outline, the pointer) are in `mockups/motion/motion-kit.js` and `motion-kit.css`. Set `GIF_WIDTH`, `GIF_FPS`, `GIF_DITHER` or `CRF` to change the output. Keep each GIF under about 2 MB; GitHub plays GIFs inline in the README, while the MP4s are there for sharing.

## Still to capture

`gatekeeper-open-anyway.png` for the First launch section is a real screenshot of System Settings, Privacy & Security, with the "Open Anyway" button, not a mockup.
