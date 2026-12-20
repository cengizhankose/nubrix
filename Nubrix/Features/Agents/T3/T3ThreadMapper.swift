import Foundation

/// Turns a T3 Code shell snapshot into Agents rows. Pure: same input, same rows.
enum T3ThreadMapper {
    static let maxRows = 12
    static let recentWindow: TimeInterval = 12 * 60 * 60
    static let idPrefix = "t3:"

    private static let workingStatuses: Set<String> = ["preparing", "queued", "starting", "running"]
    private static let fractionalDate = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
    private static let plainDate = Date.ISO8601FormatStyle()

    static func sessions(from snapshot: T3ShellSnapshot, environmentID: String, now: Date) -> [AgentSession] {
        var projects: [String: T3Project] = [:]
        for project in snapshot.projects { projects[project.id] = project }

        let rows = snapshot.threads.compactMap { thread -> AgentSession? in
            guard isVisible(thread, now: now) else { return nil }
            let (state, stateDetail) = state(of: thread)
            let active = state == .working || state == .needsAttention
            if present(thread.settledAt), !active { return nil }
            let updatedAt = date(thread.updatedAt) ?? now
            if !active, now.timeIntervalSince(updatedAt) > recentWindow { return nil }

            let project = thread.projectId.flatMap { projects[$0] }
            let cwd = nonEmpty(thread.worktreePath) ?? nonEmpty(project?.workspaceRoot) ?? ""
            var session = AgentSession(
                id: idPrefix + thread.id,
                cwd: AgentText.sanitized(cwd, limit: 1024),
                state: state,
                detail: detail(stateDetail ?? firstLine(thread.latestVisibleMessage?.text), project: project?.title),
                startedAt: date(thread.createdAt) ?? now,
                updatedAt: updatedAt
            )
            session.title = nonEmpty(AgentText.sanitized(thread.title))
            session.branch = nonEmpty(AgentText.sanitized(thread.branch, limit: 256))
            session.modelName = nonEmpty(AgentText.sanitized(thread.modelSelection?.model, limit: 40))
            session.origin = .t3(T3ThreadRef(
                threadID: thread.id,
                environmentID: environmentID,
                provider: AgentText.sanitized(thread.providerInstanceId ?? thread.modelSelection?.instanceId, limit: 64)
            ))
            return session
        }
        let sorted = rows.sorted { lhs, rhs in
            lhs.state == rhs.state ? lhs.updatedAt > rhs.updatedAt : lhs.state < rhs.state
        }
        return Array(sorted.prefix(maxRows))
    }

    static func state(of thread: T3Thread) -> (AgentSessionState, String?) {
        if let request = thread.pendingRuntimeRequest, request.blocking != false {
            return (.needsAttention, requestDetail(request.kind))
        }
        if thread.status == "waiting" { return (.needsAttention, "Waiting for you") }
        let working = workingStatuses.contains(thread.status)
        if thread.hasActionableProposedPlan == true, !working { return (.needsAttention, "Plan ready for review") }
        if working { return (.working, thread.blockedOnThreadWait == true ? "Waiting on other threads" : nil) }
        switch thread.status {
        case "completed": return (.done, nil)
        case "failed", "interrupted": return (.failed, firstLine(thread.lastError))
        default: return (.idle, nil)
        }
    }

    static func date(_ raw: String?) -> Date? {
        guard let raw, !raw.isEmpty else { return nil }
        return (try? fractionalDate.parse(raw)) ?? (try? plainDate.parse(raw))
    }

    private static func isVisible(_ thread: T3Thread, now: Date) -> Bool {
        if present(thread.archivedAt) || present(thread.deletedAt) { return false }
        if let lineage = thread.lineage {
            if lineage.relationshipToParent == "subagent" || lineage.sideChat == true || lineage.workflowStep == true {
                return false
            }
        }
        if let snoozed = date(thread.snoozedUntil), snoozed > now { return false }
        return true
    }

    private static func requestDetail(_ kind: String?) -> String {
        switch kind {
        case "command": return "Wants to run a command"
        case "file-change": return "Wants to edit files"
        case "file-read": return "Wants to read files"
        case "permission": return "Asks for permission"
        case "mcp-elicitation", "user_input": return "Asks you a question"
        case "dynamic_tool_call": return "Waiting on a tool call"
        case "auth_refresh": return "Needs sign-in"
        default: return "Waiting for you"
        }
    }

    private static func detail(_ text: String?, project: String?) -> String? {
        let body = AgentText.sanitized(text, limit: 4096)
        let name = AgentText.sanitized(project, limit: 80)
        let combined: String
        switch (name.isEmpty, body.isEmpty) {
        case (true, true): return nil
        case (true, false): combined = body
        case (false, true): combined = name
        case (false, false): combined = "\(name) · \(body)"
        }
        return nonEmpty(AgentText.sanitized(combined, limit: 120))
    }

    private static func firstLine(_ text: String?) -> String? {
        guard let text else { return nil }
        return text.split(whereSeparator: \.isNewline)
            .lazy
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .first { !$0.isEmpty }
    }

    private static func present(_ value: String?) -> Bool {
        !(value ?? "").isEmpty
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }
}
