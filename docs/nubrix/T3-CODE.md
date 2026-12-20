# T3 Code threads in the notch

Nubrix can show the threads of the [T3 Code](https://t3.codes) desktop app in the notch's Agents tab, next to your Claude Code sessions. Turn it on in Settings, T3 Code. It is read-only: Nubrix never answers, approves or sends anything to T3.

## What you see

Each open thread is one row with its title, branch, the latest message and a **T3 · provider** chip (for example `T3 · omp` or `T3 · codex`). Threads that need you come first, then working, failed, done and idle ones. At most 12 rows are shown.

| T3 thread | In Nubrix |
| --- | --- |
| A blocking request is pending (command, file change, permission, question, …), the thread is waiting, or a proposed plan is ready for review | **Needs you** |
| Preparing, queued, starting or running | **Working** |
| Failed or interrupted | **Failed**, with the first line of the error |
| Completed | **Done** |
| Anything else (idle, cancelled, rolled back) | **Idle** |

Archived, deleted and snoozed threads, subagent threads, side chats and workflow steps are left out.

A thread that turns Done, Failed or Needs you raises the same banner and notification item as a Claude Code session. Threads that already exist when Nubrix starts or when you turn the feature on don't raise banners. If you remove a row with ✕ or Clear, it stays hidden until something changes in that thread.

Clicking a row or its banner opens the thread in T3 Code (Settings, T3 Code, "Open the thread in T3 Code when you click it"). Nubrix hands a `t3code://` link to the T3 Code app itself and never opens it in a browser. If the link can't be built, the app is only brought to the front.

## Requirements

- The T3 Code desktop app, running on this Mac, with its command at `~/.t3/bin/t3`.
- Nubrix connects only to T3's local server on `127.0.0.1`.

## Token

On first connect, Nubrix's helper (the same unsandboxed helper that reads Claude plan usage) runs `~/.t3/bin/t3 auth session issue --scope orchestration:read --ttl 30d --label Nubrix`. The token can only read threads, lasts 30 days, is stored in the macOS Keychain and is renewed automatically. Settings, T3 Code, **Reconnect** drops it and issues a new one.

To revoke it, run `~/.t3/bin/t3 auth session list` to find the session labelled Nubrix, then `~/.t3/bin/t3 auth session revoke <session-id>`. Nubrix shows the error in Settings until you reconnect.

## Privacy

Thread titles, branches and the text of each thread's latest message are read locally from T3 Code and never leave your Mac.

## Limitation

T3 threads that use the Claude provider run Claude Code underneath. If the Nubrix hooks are installed, such a thread also shows up as a Claude Code row.
