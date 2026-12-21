<h1 align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/branding/nubrix-logo-dark.svg">
    <img src="docs/branding/nubrix-logo.svg" alt="Nubrix" width="300">
  </picture>
</h1>

<h3 align="center">The Mac notch, built for developers.</h3>

<p align="center">
  Nubrix shows every Claude Code session in the notch, lets you approve permission requests right there, and takes you to the session that needs you. Your PRs, CI runs, dev servers and clipboard history sit next to music, your calendar, AirPods battery and small everyday alerts. Not a developer? Switch the developer parts off during setup and keep the rest.
</p>

<p align="center">
  Free and open source · Runs locally · Signed and notarized · Works with or without a notch
</p>

<p align="center">
  <a href="#install">Install</a> ·
  <a href="#claude-code-setup">Claude Code setup</a> ·
  <a href="#features">Features</a> ·
  <a href="#privacy-and-security">Privacy</a> ·
  <a href="#documentation">Docs</a> ·
  <a href="CHANGELOG.md">Changelog</a> ·
  <a href="#building-and-contributing">Contributing</a>
</p>

<p align="center">
  <a href="https://github.com/murathanbakti/nubrix/actions/workflows/build.yml"><img src="https://github.com/murathanbakti/nubrix/actions/workflows/build.yml/badge.svg" alt="CI"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-GPL--3.0-blue.svg" alt="License: GPL-3.0"></a>
  <a href="#requirements"><img src="https://img.shields.io/badge/macOS-14%2B-lightgrey.svg" alt="macOS 14+"></a>
  <a href="https://github.com/murathanbakti/nubrix/releases/latest"><img src="https://img.shields.io/github/v/release/murathanbakti/nubrix" alt="Latest release"></a>
  <a href="https://github.com/murathanbakti/nubrix/commits/main"><img src="https://img.shields.io/github/last-commit/murathanbakti/nubrix" alt="Last commit"></a>
</p>

<p align="center">
  Actively developed. Every release is in the <a href="CHANGELOG.md">Changelog</a>, and <a href="#building-and-contributing">contributions are welcome</a>.
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/hero.png">
    <img src="docs/images/sessions.gif" alt="Animation: the pointer moves onto the closed Nubrix notch, which opens on the Claude tab with four sessions marked Needs you, Working, Done and Idle under a header with today's tokens and plan usage. A click on the session that needs you closes the notch." width="100%">
  </picture>
  <br>
  <sub>Images and animations are rendered from HTML mockups with sample data, not recorded from a running app. See <a href="docs/images/README.md">docs/images</a>.</sub>
</p>

## Approve Claude Code from the notch

When Claude Code wants to run a command or edit a file, the request drops into the notch with the full command, file or diff. Click **Allow** or **Deny** and keep working. You don't have to find the right terminal tab.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/permission-approval.png">
    <img src="docs/images/approve.gif" alt="Animation: while Claude Code works on acme-api, a request to run npm test drops into the notch with Deny and Allow. The pointer clicks Allow, the notch goes back to the working spinner and then shows a green Done banner." width="100%">
  </picture>
</p>

- Nothing is approved automatically. If Nubrix isn't running or you don't answer, Claude Code asks in its own dialog as before.
- Risky requests such as `rm -rf`, `sudo` or force pushes need a second "Allow anyway" click.
- Every session shows as Needs you, Working, Done or Idle, and a click brings you to it.

To set it up, see [Install](#install) and [Claude Code setup](#claude-code-setup). Rules, risk flags and wait times: [Approving permissions from the notch](docs/nubrix/CLAUDE-CODE.md#approving-permissions-from-the-notch).

## Install

Quick start with Homebrew:

**1. Install.**

```sh
brew tap murathanbakti/tap
brew trust --tap murathanbakti/tap
brew install --cask nubrix
```

**2. Open Nubrix.**

```sh
open -a Nubrix
```

The first launch asks for no permissions. It shows which features will ask later and lets you pick a music source. Each permission is asked the first time you use the feature that needs it.

**3. Connect Claude Code.** Run the hook installer, then merge the snippet it prints into `~/.claude/settings.json`. Nubrix never edits your Claude settings.

```sh
bash /Applications/Nubrix.app/Contents/Resources/nubrix-hooks/scripts/install-hooks.sh
```

**4. Start a new Claude Code session.** It appears in the notch's Claude tab.

More on steps 3 and 4: [Claude Code setup](#claude-code-setup).

### Other ways to install

Install script. It verifies the checksum and code signature before it installs:

```sh
curl -fsSL https://raw.githubusercontent.com/murathanbakti/nubrix/main/scripts/install.sh | bash
```

From source (Xcode 26 or later):

```sh
git clone https://github.com/murathanbakti/nubrix.git
cd nubrix
scripts/install-local.sh --open
```

Releases from 0.1.1 on are signed with a Developer ID and notarized by Apple, so macOS opens them without a warning. Options, checks and signing your own build: [docs/nubrix/INSTALL.md](docs/nubrix/INSTALL.md).

## Claude Code setup

Nubrix learns about your sessions through Claude Code hooks. The quick start above is the short version. Here is what each step does.

**1. Install the hook scripts** with the command from step 3 of the quick start. From a source checkout, run `scripts/install-hooks.sh` (`scripts/install-local.sh` already does). The installer verifies the app's signature and copies `nubrix-hook`, `nubrix-permission`, `nubrix-statusline` and `notchctl` to `~/.config/nubrix/bin/` as read-only files, outside any repository, so neither Claude nor a `git pull` can change what your hooks run ([why](docs/nubrix/CLAUDE-CODE.md#why-sealed-copies)). Run it again after every Nubrix update. Settings, Claude Code shows the same command with a Copy button.

**2. Merge the printed snippet into `~/.claude/settings.json`.** It has the exact paths for your machine. It adds the same hook block for SessionStart, UserPromptSubmit, PreToolUse, PostToolUse, PostToolUseFailure, PermissionRequest, PermissionDenied, Notification, Stop, StopFailure and SessionEnd, a `statusLine` and some `permissions.deny` rules.

<details>
<summary>What the snippet looks like (shortened)</summary>

```json
{
  "hooks": {
    "SessionStart": [
      { "hooks": [ { "type": "command", "command": "~/.config/nubrix/bin/nubrix-hook", "async": true, "timeout": 5 } ] }
    ],
    "Stop": [
      { "hooks": [ { "type": "command", "command": "~/.config/nubrix/bin/nubrix-hook", "async": true, "timeout": 5 } ] }
    ]
  },
  "statusLine": { "type": "command", "command": "~/.config/nubrix/bin/nubrix-statusline" },
  "permissions": {
    "deny": [
      "Edit(~/.config/nubrix/**)", "Write(~/.config/nubrix/**)",
      "Edit(~/.config/nubrix-run/**)", "Write(~/.config/nubrix-run/**)",
      "Read(~/.config/nubrix-run/**)"
    ]
  }
}
```

</details>

- The `permissions.deny` rules keep Claude from editing the scripts or reading Nubrix's local token. They are added to your existing list.
- If you already use a status line, call `nubrix-statusline` from it, or pipe its input to both.
- The `PermissionRequest` block also holds the `nubrix-permission` hook for [notch approvals](#approve-claude-code-from-the-notch). Leave it out to keep Claude Code's own permission dialogs only.

**3. Start a new Claude Code session.** It appears in the notch's Claude tab. The info button there says "All connected", or lists what is missing with a one-line fix.

The event hooks are asynchronous, time out quickly and always exit 0, so they never block Claude Code. If Nubrix is not running, they do nothing. To try it without touching your settings, load the status-only [plugin](docs/nubrix/CLAUDE-CODE.md#plugin-status-only-source-checkout) from a source checkout.

## Features

The short version. Every feature with its animations and details: [docs/nubrix/FEATURES.md](docs/nubrix/FEATURES.md).

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/home.png">
    <img src="docs/images/tour.gif" alt="Animation: the closed notch opens on Home and the pointer clicks through all seven tabs, Home, Controls, Shelf, Vitrin, Claude, Dev and Notifications, then the notch closes" width="100%">
  </picture>
</p>

**Claude Code**

- **Every session at a glance.** Needs you, Working, Failed, Done or Idle, most urgent first, with the project, git branch, where it runs, a context bar and a token count. Works with the Claude Code CLI, the Claude desktop app and the VS Code extension, and can list your [T3 Code](docs/nubrix/T3-CODE.md) threads too.
- **Approve from the notch.** Allow or Deny without finding the terminal. [More above](#approve-claude-code-from-the-notch).
- **Jump straight to the session.** A click opens the session in Claude, or brings its own tab to the front in Terminal, iTerm, Ghostty or Warp.
- **Plan usage and context.** Your 5-hour and weekly plan usage, today's tokens and estimated cost, and alerts at 85% context and at 80% and 95% plan usage.
- **Banners on the closed notch** when a session finishes, fails or needs you.

**Dev work**

- **Vitrin.** Clipboard and screenshot history with search and one-click actions for JSON, Base64, timestamps, colors and more. Encrypted on disk, and text that looks like a credential is never stored. Control-Option-V.
- **Dev tab and `notchctl`.** Listening localhost ports, and a banner from any script: `gh run watch && notchctl notify "CI green"`.
- **GitHub.** PRs waiting for your review, your open PRs with CI and conflicts, recent Actions runs, and banners when they change. Read-only token, kept in the Keychain.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/vitrin.png">
    <img src="docs/images/vitrin.gif" alt="Animation: a JSON response is copied in a terminal, the notch opens on the Vitrin tab with the new JSON card at the front, and the pointer filters by Text and picks Copy pretty JSON from the card's menu" width="49%">
  </picture>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/dev-servers.png">
    <img src="docs/images/dev.gif" alt="Animation: a GitHub review request banner on the closed notch, then the Dev tab switching from GitHub to Servers, where a click copies the Postgres address, and on to the notchctl notifications" width="49%">
  </picture>
</p>

**Every day**

- **Notifications from other apps** such as WhatsApp, Slack or Mail, grouped by conversation. Optional and off by default.
- **Everyday alerts** for AirPods and device batteries, where sound plays, drives, microphone and camera use, going offline and screen sharing.
- **Controls** for Wi-Fi, Bluetooth, mute, mirroring, volume, brightness and keyboard light, and for picking audio devices.
- **Calendar and meetings.** A calendar that drops from the notch, a countdown and Join button for your next meeting, and a camera mirror.
- **Music, HUDs and shelf.** Now playing with lyrics, volume and brightness HUDs, and a file shelf with AirDrop.
- **Make it yours.** Reorder or hide tabs, and switch off any feature you don't want.

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/notifications.png">
    <img src="docs/images/notifications.gif" alt="Animation: a WhatsApp and then a Slack banner arrive on the closed notch, the notch opens on the Notifications tab grouped by conversation, and the pointer filters to WhatsApp" width="49%">
  </picture>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/controls.png">
    <img src="docs/images/controls.gif" alt="Animation: on the Controls tab the pointer mutes and unmutes sound, drags the volume slider down and picks AirPods Pro as the sound output" width="49%">
  </picture>
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/calendar.png">
    <img src="docs/images/calendar.gif" alt="Animation: a countdown to the next meeting on the closed notch, the Home tab with the meeting card and its Join button, then the calendar sheet, where picking the 12th shows that day's events" width="49%">
  </picture>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/music.png">
    <img src="docs/images/music.gif" alt="Animation: the closed-notch music activity with a moving visualizer, the volume HUD, then the open player with the progress bar and the synced lyric line moving" width="49%">
  </picture>
</p>

<p align="center">
  <img src="docs/images/alerts.gif" alt="Animation: the closed notch shows everyday banners in turn: AirPods Pro at 85%, sound output switched to Bluetooth, a drive named Backup SSD, and screen sharing" width="100%">
</p>

<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/shelf.png">
    <img src="docs/images/shelf.gif" alt="Animation: a zip file dragged onto the notch lands in the Shelf tab next to three other files, then a photo dropped on the AirDrop zone starts sharing" width="49%">
  </picture>
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/tabs.png">
    <img src="docs/images/tabs.gif" alt="Animation: in Settings, Tabs, Claude is dragged to the top of the list and Shelf is switched off while the notch tab bar follows, then Restore defaults puts it back" width="49%">
  </picture>
</p>

## Building and contributing

Nubrix is built in the open, and help is welcome. Good places to start:

- **More terminals and editors.** Terminal, iTerm, Ghostty and Warp get the exact session tab; other apps are only brought to the front.
- **Intel Macs and Macs without a notch.** Both are supported but less tested. Reports from those Macs help a lot.
- **Bug reports, fixes and docs.**

For anything bigger than a bug fix, open an issue first so we can talk it through.

```sh
xcodebuild -project Nubrix.xcodeproj -scheme Nubrix -configuration Debug \
  -derivedDataPath build -destination 'platform=macOS' build
open build/Build/Products/Debug/Nubrix.app
```

Run the unit tests (`NubrixTests`) with:

```sh
scripts/run-tests.sh
```

Tests run inside a Debug build with its own bundle id, `dev.nubrix.app.debug`, so they never touch an installed Nubrix or ask for permissions. CI runs them on every push.

[CONTRIBUTING.md](CONTRIBUTING.md) covers the development workflow, security-sensitive areas and how releases are cut.

## Privacy and security

- **Local only.** No account, no analytics and no Nubrix server. Automatic updates through Sparkle are on by default and can be turned off in Settings, About, Updates. The network is used only for GitHub (with your token), the signed update feed on github.com (once a day while automatic checks are on, or when you press Check Now), lyrics (off by default), cover art, and a visualizer animation if you turn off the built-in one. Plan usage is read by running your own `claude` CLI. T3 Code threads (off by default) are read from the T3 Code server on `127.0.0.1` with a read-only token. [Complete list](docs/nubrix/PRIVACY-AND-SECURITY.md#network-use).
- **Encrypted history.** Vitrin encrypts what it stores with AES-GCM. The key is a keychain item that does not sync through iCloud.
- **Sandboxed.** The app runs in the macOS sandbox. The only unsandboxed part is the small helper `NubrixHelper`, which handles keys and brightness, reads plan usage and, when you turn them on, opens the notification database read-only and asks the T3 Code CLI for a read-only token.
- **Sealed hooks.** The scripts Claude Code runs are read-only copies the app itself cannot change. They talk to Nubrix over loopback only, with a random port and token, and they verify Nubrix with an HMAC challenge before trusting an answer.
- **Signed releases.** Releases are built by GitHub Actions and, from 0.1.1 on, signed with a Developer ID and notarized by Apple. The signing key is kept away from the build.

Details: [docs/nubrix/PRIVACY-AND-SECURITY.md](docs/nubrix/PRIVACY-AND-SECURITY.md). To report a vulnerability, see [SECURITY.md](SECURITY.md).

## Permissions

The first launch is one screen of switches and asks only for what you switch on there. Otherwise Nubrix asks for a permission the first time you use a feature that needs it, with a short explanation first:

- Calendars for the calendar and meetings
- Camera for Mirror
- Accessibility for the custom HUDs and for reversing the mouse wheel
- Automation for Spotify, Apple Music, and opening Terminal, iTerm or Ghostty sessions
- Your screenshot folder (read-only) for Vitrin
- Full Disk Access for notifications from other apps
- Bluetooth for the battery of AirPods and other devices (asked once setup is done)

Warp tab jump and Dock badge counts need no permission, and there is no Screen Recording permission. Automation for Music or Spotify is asked only when that source is used: after you choose it, or when Now Playing does not work on your Mac and Nubrix falls back to it.

Settings, Permissions shows the live state of each one. Turning a switch off stops the feature. To take back a permission, use System Settings, Privacy & Security. [Full table](docs/nubrix/PERMISSIONS-AND-SETTINGS.md#permissions).

## Requirements

- macOS 14 Sonoma or later
- Apple silicon or Intel (releases are universal builds)
- Xcode 26 or later to build from source

Intel Macs and Macs without a notch are supported but less tested. [Feedback is welcome](https://github.com/murathanbakti/nubrix/issues). On a Mac without a notch, Nubrix draws the bar at the top of the display. Set its height in Settings, General.

## First launch and Gatekeeper

Releases from 0.1.1 on are notarized and open normally. This section is only for a zip of 0.1.0, or another release that is not notarized, downloaded with a browser.

1. Open Nubrix. macOS says "Nubrix" was blocked or cannot be verified. Click **Done** (**Cancel** on macOS 14 Sonoma). Do **not** click **Move to Trash**: that deletes the app.
2. Open System Settings, Privacy & Security, scroll down to "Nubrix was blocked to protect your Mac" and click **Open Anyway**. Confirm with your admin password or Touch ID, then open Nubrix again and confirm.

You do this once per download. On macOS 14 Sonoma you can instead right-click Nubrix in Finder, choose Open and confirm. Do not turn Gatekeeper off (`spctl --master-disable`): it protects every other app on your Mac. If you verified the download's origin and checksum yourself, `xattr -d com.apple.quarantine /Applications/Nubrix.app` removes the quarantine flag for that one app.

## Updating

Nubrix keeps itself up to date. Both switches below are on by default; turn them off in Settings, About, Updates:

- **Check for updates automatically** asks github.com once a day for a signed update feed.
- **Install updates automatically** (needs the first) downloads in the background and installs when you quit Nubrix.
- **Check Now**, also in the menu bar, looks right away. With the automatic install off, an update is installed only after you confirm it. Either way it is installed only if its EdDSA signature and its Apple Developer ID signature check out.

Only Developer ID releases (Homebrew, the install script, the release zip) update themselves. A source or Debug build shows `git pull && scripts/install-local.sh` instead. Nubrix 0.1.2 and older have no updater, so update those once by hand, with the method you installed with:

```sh
brew upgrade --cask nubrix
```

Or run the install script again. `brew upgrade --cask nubrix` keeps working after you turn Sparkle on. After any update, Nubrix tells you in Settings, About, Updates (and in the notch inbox) if the sealed hook copies in `~/.config/nubrix/bin/` are older than the app's, and shows the `install-hooks.sh` command to refresh them. Only a release that is not notarized (0.1.0), downloaded with a browser, needs the [First launch](#first-launch-and-gatekeeper) step.

## Uninstall

1. First remove the Nubrix entries from `~/.claude/settings.json`: the hooks, `statusLine` and the `permissions.deny` rules for `~/.config/nubrix*`. Otherwise Claude Code keeps trying to run scripts that no longer exist.
2. Quit Nubrix and remove it:
   ```sh
   brew uninstall --cask nubrix
   ```
   `brew uninstall --cask --zap nubrix` also removes `~/.config/nubrix`, `~/.config/nubrix-run`, the app container and preferences. Without Homebrew, delete `/Applications/Nubrix.app` and those same folders by hand.
3. Optional: delete the Keychain item `dev.nubrix.github` (Keychain Access), revoke the GitHub token on github.com, and remove Nubrix from System Settings, Privacy & Security, Full Disk Access if you had granted it.

## Troubleshooting

The most common fixes:

- [macOS says Nubrix cannot be opened](docs/nubrix/TROUBLESHOOTING.md#macos-says-nubrix-cannot-be-opened)
- [No Claude sessions show up](docs/nubrix/TROUBLESHOOTING.md#no-claude-sessions-show-up)
- [Approvals do not appear in the notch](docs/nubrix/TROUBLESHOOTING.md#approvals-do-not-appear-in-the-notch)
- [Claude sign-in needed](docs/nubrix/TROUBLESHOOTING.md#claude-sign-in-needed)
- [Keychain or permission prompts after an update](docs/nubrix/TROUBLESHOOTING.md#keychain-or-permission-prompts-after-an-update)

Everything else, including Vitrin, music, HUDs and notifications from other apps: [docs/nubrix/TROUBLESHOOTING.md](docs/nubrix/TROUBLESHOOTING.md).

## Documentation

| Page | What is in it |
|---|---|
| [Features](docs/nubrix/FEATURES.md) | Every feature in detail, with screenshots |
| [Installing Nubrix](docs/nubrix/INSTALL.md) | Every install method, its checks and options, signing your own build |
| [Claude Code integration](docs/nubrix/CLAUDE-CODE.md) | Sealed hooks, opening sessions, usage numbers, notch approvals |
| [GitHub integration](docs/nubrix/GITHUB.md) | Token, requests and polling |
| [notchctl](cli/README.md) | The command-line tool |
| [Permissions and settings](docs/nubrix/PERMISSIONS-AND-SETTINGS.md) | Every permission and every Settings tab |
| [Privacy and security](docs/nubrix/PRIVACY-AND-SECURITY.md) | Network use, sandbox, local endpoint, storage, signing |
| [Troubleshooting](docs/nubrix/TROUBLESHOOTING.md) | Common problems and fixes |
| [Roadmap](docs/nubrix/ROADMAP.md) | What is planned |
| [Changelog](CHANGELOG.md) | What changed in each release |

## License

GNU General Public License v3.0, see [LICENSE](LICENSE). [NOTICE](NOTICE) states that Nubrix is a modified version of boring.notch, which commit it was forked from and who modified it. `LICENSE`, `NOTICE` and `THIRD_PARTY_LICENSES` are also bundled in the app's Resources.

## Credits

- [boring.notch](https://github.com/TheBoredTeam/boring.notch) by TheBoredTeam and its contributors, the project Nubrix is forked from (GPL-3.0)
- Ideas and selected logic for Vitrin from ClipBoardLine (MIT) and Tendedero (MIT)
- [mediaremote-adapter](https://github.com/ungive/mediaremote-adapter) (BSD-3-Clause)
- Every other bundled or linked dependency, with its copyright line and license, is listed in [THIRD_PARTY_LICENSES](THIRD_PARTY_LICENSES)

## Disclaimer

Nubrix is an independent project. It is not affiliated with, endorsed by or sponsored by Anthropic. Claude and Claude Code are trademarks of Anthropic.
