import Combine
import Defaults
import Foundation

@MainActor
final class T3ThreadStore: ObservableObject {
    static let shared = T3ThreadStore()
    static let pollInterval: TimeInterval = 4
    static let probeInterval: TimeInterval = 15
    static let reissueGap: TimeInterval = 5 * 60
    static let failureLimit = 2

    @Published private(set) var status: T3ConnectionStatus = .off

    private let client = T3Client()
    private let tokens = T3TokenStore()
    private var token: T3StoredToken?
    private var needsReconnect = false
    private var failures = 0
    private var lastIssueAt: Date?
    private var lastIssueFailure: String?
    private var loop: Task<Void, Never>?
    private var started = false
    private var enabledCancellable: AnyCancellable?

    private static let rejectedMessage = "T3 Code rejected Nubrix's token. Press Reconnect to issue a new one."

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

    func reconnect() {
        guard isEnabled else { return }
        token = nil
        needsReconnect = false
        failures = 0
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
        needsReconnect = false
        failures = 0
        lastIssueAt = nil
        lastIssueFailure = nil
        let tokens = tokens
        Task.detached { tokens.delete() }
        AgentSessionStore.shared.syncT3([])
        status = .off
    }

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

    private func poll() async -> TimeInterval {
        let server: T3Server
        switch await T3Server.locate() {
        case .running(let found):
            server = found
        case let lookup:
            guard !Task.isCancelled, isEnabled else { return Self.probeInterval }
            failures = 0
            AgentSessionStore.shared.syncT3([])
            status = lookup == .notRunning ? .notRunning : .failed(T3TokenIssuer.Failure.helperUnavailable.message)
            return Self.probeInterval
        }
        guard !Task.isCancelled, isEnabled else { return Self.pollInterval }
        if needsReconnect {
            status = .authFailed(Self.rejectedMessage)
            return Self.probeInterval
        }
        if status == .notRunning || status == .off { status = .connecting }
        guard let token = await currentToken() else { return Self.pollInterval }
        guard !Task.isCancelled, isEnabled else { return Self.pollInterval }
        do {
            let sessions = try await client.sessions(server: server, token: token.token)
            guard !Task.isCancelled, isEnabled else { return Self.pollInterval }
            AgentSessionStore.shared.syncT3(sessions)
            failures = 0
            status = .connected(threads: sessions.count)
            return Self.pollInterval
        } catch T3ClientFailure.unauthorized {
            guard !Task.isCancelled else { return Self.pollInterval }
            self.token = nil
            failures = 0
            if T3TokenIssuer.isNearExpiry(issuedAt: token.issuedAt, now: Date()) {
                let tokens = tokens
                await Task.detached { tokens.delete() }.value
                return 0
            }
            needsReconnect = true
            AgentSessionStore.shared.syncT3([])
            status = .authFailed(Self.rejectedMessage)
            return Self.probeInterval
        } catch {
            guard !Task.isCancelled else { return Self.pollInterval }
            failures += 1
            if failures >= Self.failureLimit { AgentSessionStore.shared.syncT3([]) }
            status = .failed((error as? T3ClientFailure ?? .network).message)
            return Self.pollInterval
        }
    }

    private func currentToken() async -> T3StoredToken? {
        if let token { return token }
        let tokens = tokens
        if let saved = await Task.detached(operation: { tokens.read() }).value {
            token = saved
            return saved
        }
        guard !Task.isCancelled, isEnabled else { return nil }
        if let last = lastIssueAt, Date().timeIntervalSince(last) < Self.reissueGap {
            if let failure = lastIssueFailure { status = .failed(failure) }
            return nil
        }
        lastIssueAt = Date()
        switch await T3TokenIssuer.issue() {
        case .success(let issued):
            lastIssueFailure = nil
            guard !Task.isCancelled, isEnabled else { return nil }
            let stored = T3StoredToken(token: issued, issuedAt: Date())
            _ = await Task.detached { tokens.save(stored) }.value
            token = stored
            return stored
        case .failure(let failure):
            lastIssueFailure = failure.message
            guard !Task.isCancelled, isEnabled else { return nil }
            status = .failed(failure.message)
            return nil
        }
    }
}
