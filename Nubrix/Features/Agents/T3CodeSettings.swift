import Defaults
import SwiftUI

struct T3CodeSettings: View {
    @Default(.t3Enabled) var enabled
    @ObservedObject var store = T3ThreadStore.shared

    static func statusText(_ status: T3ConnectionStatus) -> String {
        switch status {
        case .off: return "Off"
        case .notRunning: return "T3 Code isn't running"
        case .connecting: return "Connecting…"
        case .connected(let threads): return threads == 1 ? "Connected, 1 thread" : "Connected, \(threads) threads"
        case .authFailed(let message), .failed(let message): return message
        }
    }

    var body: some View {
        Form {
            Section {
                Defaults.Toggle(key: .t3Enabled) {
                    Text("Show T3 Code threads in the notch")
                }
                Defaults.Toggle(key: .t3OpenThread) {
                    Text("Open the thread in T3 Code when you click it")
                }
                .disabled(!enabled)
                HStack {
                    Text("Status")
                    Spacer()
                    Text(Self.statusText(store.status))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                        .multilineTextAlignment(.trailing)
                    Button("Reconnect") { store.reconnect() }
                        .disabled(!enabled)
                }
            } footer: {
                SettingsFooter(
                    "Nubrix reads your threads from the T3 Code app running on this Mac with a read-only token it creates with the t3 command. It never answers or approves anything in T3.",
                    link: ("How it works", SettingsLinks.t3CodeGuide)
                )
            }
        }
        .settingsPage(.t3Code)
    }
}
