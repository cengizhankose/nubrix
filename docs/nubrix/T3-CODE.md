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

A thread that turns Done, Failed or Needs you raises the same banner and notification item as a Claude Code session; with T3 Code on, that notification source is called Agents. Threads that already exist when Nubrix starts or when you turn the feature on don't raise banners, and a thread that moves in and out of the 12 shown rows doesn't raise one again. If you remove a row with ✕ or Clear, it stays hidden until something changes in that thread.

Nubrix asks T3 Code for the threads every 4 seconds. If T3 Code stops answering correctly twice in a row, the T3 rows are cleared until it answers again, so a stale Working row doesn't stay in the notch.

Clicking a row or its banner opens the thread in T3 Code (Settings, T3 Code, "Open the thread in T3 Code when you click it"). Nubrix hands a `t3code://` link to the T3 Code app itself and never opens it in a browser. If the link can't be built, the app is only brought to the front. If the T3 Code app isn't installed, clicking the banner opens the Agents tab instead.

## Requirements

- The T3 Code desktop app, running on this Mac, with its command at `~/.t3/bin/t3`.
- Nubrix connects only to T3's local server on `127.0.0.1`.

## Token

When you turn the feature on, Nubrix's helper (the same unsandboxed helper that reads Claude plan usage) runs `~/.t3/bin/t3 auth session issue --scope orchestration:read --ttl 30d --label Nubrix`. The token can only read threads, lasts 30 days and is stored in the macOS Keychain (item `dev.nubrix.t3`) with the time it was issued. Nubrix sends it only to T3's server on `127.0.0.1`.

If T3 Code rejects the token, Nubrix clears the T3 rows, shows the error in Settings, T3 Code and issues nothing until you press **Reconnect**, also after a restart. The one exception is a token in its last day of the 30: Nubrix then issues one new token by itself. **Reconnect** drops the stored token and issues a new one. Turning the feature off deletes the token from the Keychain; turning it on again issues a new one.

To revoke a token in T3 Code, run `~/.t3/bin/t3 auth session list` to find the session labelled Nubrix, then `~/.t3/bin/t3 auth session revoke <session-id>`. Nubrix keeps showing the error until you press Reconnect. Reconnect and turning the feature off don't revoke the old session in T3 Code; it expires after its 30 days or when you revoke it.

## Privacy

Thread titles, branches and the text of each thread's latest message are read locally from T3 Code and never leave your Mac.

## Limitation

T3 threads that use the Claude provider run Claude Code underneath. If the Nubrix hooks are installed, such a thread also shows up as a Claude Code row.
