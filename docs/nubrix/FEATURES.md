# Nubrix features

Every feature in detail. For the short version, see [Features](../../README.md#features) in the README. Images and animations are rendered from HTML mockups with sample data, not recorded from a running app; see [docs/images](../images/README.md).

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/home.png">
    <img src="../images/tour.gif" alt="Animation: the closed notch opens on Home and the pointer clicks through all seven tabs, Home, Controls, Shelf, Vitrin, Claude, Dev and Notifications, then the notch closes" width="100%">
  </picture>
</p>

## Every Claude Code session at a glance

See which session is waiting for you without checking every tab.

- Each session shows as **Needs you**, **Working**, **Failed**, **Done** or **Idle**, with the most urgent first.
- Every row shows the project, git branch and where the session runs: the Claude desktop app, Terminal, iTerm, Ghostty, Warp, VS Code, Cursor, Zed and more.
- A context bar and token count show how full each session is.
- With GitHub connected, a chip shows your PR for the session's branch and its CI result. Click the chip to open the PR.
- Works with the Claude Code CLI, the Claude desktop app and the VS Code extension.
- Optionally shows your [T3 Code](T3-CODE.md) threads in the same list, read-only, and opens them in T3 Code on click.

## Approve permission requests from the notch

When Claude Code asks to run a command or edit a file, the request appears in the notch with the full command, file or diff, and **Allow** and **Deny**.

- Allow needs a real mouse click after the card has been on screen briefly. Risky requests, such as `rm -rf`, `sudo`, force pushes or writes to sensitive files, need a second "Allow anyway" click.
- Nothing is approved automatically. If Nubrix is not running, the screen is locked or no answer arrives in time, Claude Code asks in its own dialog as before.
- The hook trusts only a reply that the running Nubrix signs with an HMAC over a fresh nonce.
- Claude's own questions and plan approvals stay in Claude.

<p align="center">
  <img src="../images/approve.gif" alt="Animation: while Claude Code works on acme-api, a request to run npm test drops into the notch with Deny and Allow. The pointer clicks Allow, the notch goes back to the working spinner and then shows a green Done banner." width="100%">
</p>

<details>
<summary>A risky request</summary>
<p align="center">
  <img src="../images/permission-approval.png" alt="Two permission cards in the notch: a Bash command with Deny and Allow, and a risky recursive delete that needs Allow anyway" width="100%">
</p>
</details>

Rules, risk flags and wait times: [CLAUDE-CODE.md](CLAUDE-CODE.md#approving-permissions-from-the-notch).

## Jump straight to the session

Click a session row, or a Claude banner on the closed notch, and Nubrix opens that exact session.

- A Claude desktop app session opens in Claude.
- In Terminal, iTerm or Ghostty 1.4 or later, the session's own tab comes to the front. macOS asks once whether Nubrix may control the app.
- In Ghostty 1.3, Nubrix picks the tab by its working directory, and only if exactly one tab has it. Older Ghostty is brought to the front.
- In Warp (recent builds), the session's own tab comes to the front. No permission is needed.
- Other terminals and editors are brought to the front.

<p align="center">
  <img src="../images/sessions.gif" alt="Animation: the pointer moves onto the closed Nubrix notch, which opens on the Claude tab with four sessions. The pointer moves over the rows and clicks the session that needs you, and the notch closes." width="100%">
</p>

[How it works](CLAUDE-CODE.md#opening-a-session).

## Plan usage and context

- Your 5-hour session and weekly plan usage as percentages, in the Claude tab and on a Home tab card next to the music player.
- The numbers come from `claude /usage`, a local command that uses no tokens. It needs a Claude subscription and a signed-in Claude CLI.
- Today's tokens and estimated cost, marked `~` because they come from list prices.
- Alerts when a session's context passes 85%, and when plan usage passes 80% and 95%.

<p align="center">
  <img src="../images/home.png" alt="The open Nubrix notch on the Home tab with the music player and the Claude plan usage card" width="100%">
</p>

Sources, limits and what is stored: [CLAUDE-CODE.md](CLAUDE-CODE.md#usage-context-and-cost).

## Banners on the closed notch

A session that finishes, fails or needs you shows a short banner on the closed notch and lands in the inbox. Banners also appear for `notchctl` messages, GitHub events, new screenshots and upcoming meetings.

<p align="center">
  <img src="../images/closed-notch.png" alt="Closed-notch states: Claude working, session Done and Needs you banners, a notchctl banner, a GitHub review request, a screenshot banner and a meeting countdown" width="100%">
</p>

## Vitrin: clipboard and screenshot history

What you copy, and every new screenshot, stays within reach. Open it from its tab or with Control-Option-V.

- Images, text, links and screenshots appear as cards, with filters, search and keyboard navigation.
- Nubrix detects JSON, Base64, URL-encoded text, timestamps, colors, UUIDs and the language of code snippets. Each card gets one-click actions, such as copying pretty or minified JSON.
- Text that looks like a credential is never stored: private keys, `sk-` keys, GitHub, AWS and Slack tokens, JWTs, `Bearer` tokens and long random strings.
- Nothing is stored while a password manager or another app you exclude is in front.
- History expires after 30 days by default, and pinned items stay. The panel is hidden from screen sharing by default.
- History is encrypted on disk with AES-GCM. The key is in your login keychain, and search runs on an index that lives in memory only. [What is and is not covered](PRIVACY-AND-SECURITY.md#encryption).

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/vitrin.png">
    <img src="../images/vitrin.gif" alt="Animation: a JSON response is copied in a terminal, the notch opens on the Vitrin tab with the new JSON card at the front, and the pointer filters by Text and picks Copy pretty JSON from the card's menu" width="100%">
  </picture>
</p>

<details>
<summary>The Vitrin panel</summary>
<p align="center">
  <img src="../images/vitrin-panel.png" alt="The Vitrin showcase panel with search and rows of images, text and links, and the Space preview of a JSON item with its copy actions" width="100%">
</p>
</details>

## Dev tab and notchctl

- `notchctl` puts a banner on the notch from any script: `gh run watch && notchctl notify "CI green"`. It needs only `bash` and `curl`.
- The Dev tab keeps your last notifications and shows which localhost ports are listening. Common dev ports are watched by default, and you can edit the list. Click an HTTP port to open it.

<p align="center">
  <img src="../images/notchctl.gif" alt="Animation: a terminal runs npm test followed by notchctl notify, the tests pass and the closed notch shows a green Tests passed banner for acme-api" width="100%">
</p>

```sh
~/.config/nubrix/bin/notchctl notify "Build done" --title api --style success
~/.config/nubrix/bin/notchctl ping
```

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/dev-servers.png">
    <img src="../images/dev.gif" alt="Animation: a GitHub review request banner on the closed notch, then the Dev tab switching from GitHub to Servers, where a click copies the Postgres address, and on to the notchctl notifications" width="100%">
  </picture>
</p>

Styles, duration and adding it to your `PATH`: [notchctl](../../cli/README.md). `notchctl` needs the Dev tab to be on.

## GitHub integration

- The Dev tab's GitHub view shows three columns: PRs waiting for your review, your open PRs (CI, review decision, conflicts, draft) and recent Actions runs.
- Banners tell you when someone requests your review, your PR's CI turns red or green, a conflict appears, or a workflow fails on a default branch, on one of your PR or Claude session branches, or in a run you started.
- Nubrix only reads. It uses a fine-grained token you create for the repositories you choose (Settings, GitHub, "Create token on GitHub"), with read access to Metadata, Pull requests, Actions, Commit statuses and optionally Checks.
- The token lives in the macOS Keychain and goes only to `api.github.com`. Nubrix never uses your `gh` login or SSH keys, which can write.

<p align="center">
  <img src="../images/dev-github.png" alt="The Dev tab on the GitHub switch with review requests, my PRs and recent Actions runs" width="100%">
</p>

Requests, polling and why this kind of token: [GITHUB.md](GITHUB.md).

## Notifications from other apps

Optional and off by default. Pick the apps, such as WhatsApp, Slack or Mail. Nubrix can show their notifications, their unread counts, or both, each with its own switch.

**Notifications** need Full Disk Access, because macOS has no public way to read other apps' notifications. A short guide walks you through granting it, and "Quit & Reopen" brings you back to where you started.

- New notifications appear on the closed notch and in the Notifications tab, which keeps the last 50.
- A notification shows as one line beside the notch. It disappears after 6 seconds and opens the app when clicked. New messages from the same chat update the line and its counter instead of opening a new one.
- The tab groups notifications by conversation (the default), by app, or not at all. A group shows the newest message and "+N"; click it to see them all, or clear the whole group with its x. A group or channel name, or a mail subject, gets its own small line and is never mixed into the message.
- Only the apps you tick are read, and the list lives in memory only. You can hide message text, and notifications from the app in front are skipped.

**Unread counts** need no permission. "Show unread counts" shows the number on the Dock icon of each ticked app that is running.

- Counts are kept in memory and never added to the inbox.
- How they are read, including the private macOS interface they use: [Privacy and security](PRIVACY-AND-SECURITY.md#unread-counts-dock-badges).

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/notifications.png">
    <img src="../images/notifications.gif" alt="Animation: a WhatsApp and then a Slack banner arrive on the closed notch, the notch opens on the Notifications tab grouped by conversation, and the pointer filters to WhatsApp" width="100%">
  </picture>
</p>

<details>
<summary>The Notifications settings and the Full Disk Access guide</summary>
<p align="center">
  <img src="../images/notifications.png" alt="The Notifications tab listing a WhatsApp, a Slack and a Mail notification with app filters, two closed-notch banners, and the Other apps settings next to the Full Disk Access guide" width="100%">
</p>
</details>

## Everyday alerts and device batteries

Small one-line alerts beside the notch for a few seconds. Each has its own switch in Settings, Everyday, and all are on by default:

- **AirPods and other devices.** When AirPods, Beats, a Magic Mouse, Keyboard or Trackpad connects, the alert shows its battery (left, right and case for AirPods), and again once when it drops to 20% or less. The battery menu in the notch lists every connected device. macOS asks for Bluetooth access the first time.
- **Where sound plays.** "Sound plays on AirPods Pro" when the output moves to headphones, speakers or a display.
- **Drives and memory cards.** The name and free space when one is connected, with an Eject button, and a note when it is safe to unplug.
- **Microphone and camera.** An alert when an app starts using the microphone or a camera, with the app's name on macOS 14.2 and later. Nubrix only reads whether they are in use and records nothing.
- **Internet.** "You're offline" when the connection drops and "Back online" when it returns.
- **Screen sharing.** "Screen is shared" (with "Notch hidden" or "Notch visible") when another app starts sharing or recording your screen, or when it is mirrored to an AirPlay display or TV. Tap it to open Controls. Nubrix only asks macOS whether someone is watching; it never captures the screen.

None of this needs an account or leaves your Mac. [How each one is read](PRIVACY-AND-SECURITY.md#device-batteries-and-everyday-alerts).

<p align="center">
  <img src="../images/alerts.gif" alt="Animation: the closed notch shows everyday banners in turn: AirPods Pro at 85%, sound output switched to Bluetooth, a drive named Backup SSD, and screen sharing" width="100%">
</p>

## Controls

The Controls tab, next to Home, puts the everyday switches in one place. Hide it in Settings, Tabs if you do not want it.

- **Quick toggles and levels.** Five round switches like on an iPhone: Wi-Fi, Bluetooth, Sound (mute), Mic (mute) and Mirroring. Mirroring is lit while your screen is mirrored to another display or an AirPlay TV; macOS has no way for apps to start AirPlay, so the button opens Displays settings, where you start or stop it. Wi-Fi and Bluetooth also open their list on the right. Under them three Control Center style capsule sliders: volume, brightness and keyboard light. Drag anywhere to set a level, click to jump; tap the speaker to mute. A slider that cannot work on your Mac is dimmed and says "Not available". Brightness follows the display macOS can control, so with an external main display it moves the built-in screen. Dragging never shows the volume or brightness HUD. Muting the microphone sets its level to 0 and brings it back when you switch it on again; if the microphone does not allow changing its level, the Mic switch is dimmed.
- **Devices.** A switcher for Wi-Fi, Bluetooth, Output and Input, and Drives while a drive is connected. Wi-Fi shows the current network with its IP address and signal, and other networks nearby; click an open network to join it, a secured one opens Wi-Fi settings (Nubrix never asks for or stores passwords). macOS treats network names as location data, so names appear only after you click "Show network names" and allow Location; nothing asks for it before that. Click a row to pick where sound plays or records; the selected device has an accent-colored circle and each row says how it is connected (Built-in, Bluetooth, HDMI, USB...). The microphone level slider sits at the top of the Input list ("Fixed" when the microphone does not allow changing it). Bluetooth shows paired devices with their battery (for AirPods-style devices each part: L, R and Case); click a row to connect or disconnect. The Bluetooth switch turns Bluetooth on or off through Nubrix's helper; if your Mac does not allow that, it opens Bluetooth settings instead. Drives and memory cards show their free space and an eject button. The notch is taller on this tab so four rows fit without scrolling.
- **Screen sharing banner.** While your screen is shared, recorded or mirrored, an orange strip under the sliders says so ("Mirroring to Living Room TV" or "Another app can see your screen") and has a "Hide notch" / "Show notch" button for the "Hide from screen recording" setting.
- Tapping a "Sound plays on...", drive or screen sharing alert on the closed notch opens this tab.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/controls.png">
    <img src="../images/controls.gif" alt="Animation: on the Controls tab the pointer mutes and unmutes sound, drags the volume slider down and picks AirPods Pro as the sound output" width="100%">
  </picture>
</p>

## Calendar, meetings and mirror

- A calendar sheet drops from the notch, from the date pill or Control-Option-K, with a day panel and quick add.
- A countdown to your next meeting appears on the closed notch. A Join button appears for Zoom, Google Meet, Teams, Webex, Whereby and Slack Huddle links.
- Mirror opens a camera preview from the notch (Control-Option-M).

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/calendar.png">
    <img src="../images/calendar.gif" alt="Animation: a countdown to the next meeting on the closed notch, the Home tab with the meeting card and its Join button, then the calendar sheet, where picking the 12th shows that day's events" width="100%">
  </picture>
</p>

## Music, HUDs and shelf

The everyday notch features are here too:

- Now playing with controls and a visualizer. The default source, "Any app (Now Playing)", follows whatever plays, browsers included; Apple Music, Spotify and YouTube Music can be picked instead. If Now Playing does not work on your Mac, Nubrix uses Spotify or Apple Music by itself. Synced lyrics are optional.
- Volume, display brightness and keyboard brightness HUDs in the notch (optional).
- A file shelf with drag and drop and AirDrop.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/music.png">
    <img src="../images/music.gif" alt="Animation: the closed-notch music activity with a moving visualizer, the volume HUD, then the open player with the progress bar and the synced lyric line moving" width="100%">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/shelf.png">
    <img src="../images/shelf.gif" alt="Animation: a zip file dragged onto the notch lands in the Shelf tab next to three other files, then a photo dropped on the AirDrop zone starts sharing" width="100%">
  </picture>
</p>

## Make it yours

- Every feature that needs a permission or controls another app has its own switch in Settings. When a switch is off, Nubrix asks for nothing and runs nothing for that feature. Turning it back on takes effect at once, with no restart.
- In Settings, Tabs, drag the notch tabs into any order and hide the ones you don't use.
- In Settings, Mouse, make the wheel of a USB or Bluetooth mouse scroll the other way while the trackpad keeps natural scrolling. Pick "When a mouse is connected" to have it happen on its own when you plug a mouse in, or "Always". The trackpad and Magic Mouse are never changed.
- Settings, Permissions shows the live status of every permission with a Grant or Open System Settings button. It reads the status without asking, so opening it never shows a system dialog.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="../images/tabs.png">
    <img src="../images/tabs.gif" alt="Animation: in Settings, Tabs, Claude is dragged to the top of the list and Shelf is switched off while the notch tab bar follows, then Restore defaults puts it back" width="100%">
  </picture>
</p>

Every switch and where it lives: [PERMISSIONS-AND-SETTINGS.md](PERMISSIONS-AND-SETTINGS.md#settings).
