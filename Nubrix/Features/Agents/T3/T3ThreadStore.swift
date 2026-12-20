import Combine
import Defaults
import Foundation

/// Polls the local T3 Code server while the T3 integration is on and feeds its threads into
/// `AgentSessionStore`. Read-only: it never answers anything in T3.
@MainActor
final class T3ThreadStore: ObservableObject {
    static let shared = T3ThreadStore()
    static let pollInterval: TimeInterval = 4
    static let probeInterval: TimeInterval = 15
    static let reissueGap: TimeInterval = 5 * 60

    @Published private(set) var status: T3ConnectionStatus = .off

    private let client = T3Client()
    private let tokens = T3TokenStore()
    private var token: String?
    private var lastIssueAt: Date?
    private var lastIssueFailure: String?
    private var loop: Task<Void, Never>?
    private var started = false
    private var enabledCancellable: AnyCancellable?

    private var isEnabled: Bool { Defaults[.t3Enabled] }

    func start() {
        guard !started else { return }
        started = true
        enabledCancellable = Defaults.publisher(.t3Enabled, options: [])
            .receive(on: DispatchQueue.main)
            .sink { [weak self] change in
                if change.newValue { self?.activate() } else { self?.deactivate() }
            }
        if isEnabled { activate() }
    }

    /// Drops the stored token, issues a new one and polls right away.
    func reconnect() {
        guard isEnabled else { return }
        token = nil
        lastIssueAt = nil
        lastIssueFailure = nil
        status = .connecting
        restartLoop(dropStoredToken: true)
    }

    private func activate() {
        guard isEnabled else { return }
        status = .connecting
        restartLoop(dropStoredToken: false)
    }

    private func deactivate() {
        loop?.cancel()
        loop = nil
        token = nil
        lastIssueAt = nil
        lastIssueFailure = nil
        AgentSessionStore.shared.syncT3([])
        status = .off
    }

    /// The new loop waits for the previous one to wind down, so only one request is ever in flight.
    private func restartLoop(dropStoredToken: Bool) {
        let previous = loop
        previous?.cancel()
        let tokens = tokens
        loop = Task { [weak self] in
            await previous?.value
            if dropStoredToken { await Task.detached { tokens.delete() }.value }
            while !Task.isCancelled {
                guard let self, self.isEnabled else { return }
                let delay = await self.poll()
                if Task.isCancelled { return }
                try? await Task.sleep(for: .seconds(delay), tolerance: .seconds(1))
            }
        }
    }

    /// One poll; returns the delay before the next one.
    private func poll() async -> TimeInterval {
        let server: T3Server
        switch await T3Server.locate() {
        case .running(let found):
            server = found
        case let lookup:
            guard !Task.isCancelled, isEnabled else { return Self.probeInterval }
            AgentSessionStore.shared.syncT3([])
            status = lookup == .notRunning ? .notRunning : .failed(T3TokenIssuer.Failure.helperUnavailable.message)
            return Self.probeInterval
        }
        guard !Task.isCancelled, isEnabled else { return Self.pollInterval }
        if status == .notRunning || status == .off { status = .connecting }
        guard let token = await currentToken() else { return Self.pollInterval }
        guard !Task.isCancelled, isEnabled else { return Self.pollInterval }
        do {
            let sessions = try await client.sessions(server: server, token: token)
            guard !Task.isCancelled, isEnabled else { return Self.pollInterval }
            AgentSessionStore.shared.syncT3(sessions)
            status = .connected(threads: sessions.count)
            return Self.pollInterval
        } catch T3ClientFailure.unauthorized {
            guard !Task.isCancelled else { return Self.pollInterval }
            self.token = nil
            let tokens = tokens
            await Task.detached { tokens.delete() }.value
            if let last = lastIssueAt, Date().timeIntervalSince(last) < Self.reissueGap {
                status = .authFailed("T3 Code rejected Nubrix's token. Try Reconnect.")
                return Self.pollInterval
            }
            return 0
        } catch {
            guard !Task.isCancelled else { return Self.pollInterval }
            status = .failed((error as? T3ClientFailure ?? .network).message)
            return Self.pollInterval
        }
    }

    /// The in-memory token, else the Keychain one, else a freshly issued one (at most once per `reissueGap`).
    private func currentToken() async -> String? {
        if let token { return token }
        let tokens = tokens
        if let saved = await Task.detached(operation: { tokens.read() }).value, T3TokenIssuer.validated(saved) == saved {
            token = saved
            return saved
        }
        guard !Task.isCancelled, isEnabled else { return nil }
        if let last = lastIssueAt, Date().timeIntervalSince(last) < Self.reissueGap {
            status = lastIssueFailure.map { .failed($0) } ?? .authFailed("T3 Code rejected Nubrix's token. Try Reconnect.")
            return nil
        }
        lastIssueAt = Date()
        switch await T3TokenIssuer.issue() {
        case .success(let issued):
            lastIssueFailure = nil
            _ = await Task.detached { tokens.save(issued) }.value
            guard !Task.isCancelled, isEnabled else { return nil }
            token = issued
            return issued
        case .failure(let failure):
            lastIssueFailure = failure.message
            guard !Task.isCancelled, isEnabled else { return nil }
            status = .failed(failure.message)
            return nil
        }
    }
}
