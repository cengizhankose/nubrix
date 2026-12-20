import Foundation

private final class T3NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
                    newRequest request: URLRequest, completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

enum T3ClientFailure: Error, Equatable {
    case unauthorized
    case http(Int)
    case tooLarge
    case network
    case malformed

    var message: String {
        switch self {
        case .unauthorized: return "T3 Code rejected the token."
        case .http(let code): return "T3 Code answered with HTTP \(code)."
        case .tooLarge: return "T3 Code sent too much data."
        case .network: return "Could not reach T3 Code."
        case .malformed: return "Unexpected response from T3 Code."
        }
    }
}

/// Reads the orchestration shell snapshot from the local T3 Code server. Decoding and mapping
/// run on this actor, off the main thread.
actor T3Client {
    static let protocolVersion = "2"
    static let timeout: TimeInterval = 5
    static let maxBody = 8 * 1024 * 1024

    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.timeoutIntervalForRequest = Self.timeout
        configuration.timeoutIntervalForResource = Self.timeout
        configuration.httpCookieStorage = nil
        configuration.httpShouldSetCookies = false
        configuration.connectionProxyDictionary = [:]
        session = URLSession(configuration: configuration)
    }

    func sessions(server: T3Server, token: String, now: Date = Date()) async throws -> [AgentSession] {
        let data = try await shell(server: server, token: token)
        let snapshot: T3ShellSnapshot
        do { snapshot = try JSONDecoder().decode(T3ShellSnapshot.self, from: data) } catch { throw T3ClientFailure.malformed }
        return T3ThreadMapper.sessions(from: snapshot, environmentID: server.environmentID, now: now)
    }

    private func shell(server: T3Server, token: String) async throws -> Data {
        guard var components = URLComponents(url: server.baseURL, resolvingAgainstBaseURL: false) else {
            throw T3ClientFailure.malformed
        }
        components.path = "/api/orchestration/shell"
        components.queryItems = [URLQueryItem(name: "omitIdleSubagents", value: "1"), URLQueryItem(name: "omitOlderSettled", value: "1")]
        guard let url = components.url else { throw T3ClientFailure.malformed }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: Self.timeout)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue(Self.protocolVersion, forHTTPHeaderField: "x-t3-orchestration-protocol")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let bytes: URLSession.AsyncBytes
        let response: HTTPURLResponse
        do {
            let (stream, r) = try await session.bytes(for: request, delegate: T3NoRedirect())
            guard let http = r as? HTTPURLResponse else { throw T3ClientFailure.network }
            bytes = stream
            response = http
        } catch let failure as T3ClientFailure {
            throw failure
        } catch {
            throw T3ClientFailure.network
        }
        switch response.statusCode {
        case 200...299: break
        case 401, 403: throw T3ClientFailure.unauthorized
        default: throw T3ClientFailure.http(response.statusCode)
        }
        if response.expectedContentLength > Self.maxBody { throw T3ClientFailure.tooLarge }

        var data = Data()
        if response.expectedContentLength > 0 { data.reserveCapacity(Int(response.expectedContentLength)) }
        do {
            for try await byte in bytes {
                data.append(byte)
                if data.count > Self.maxBody { throw T3ClientFailure.tooLarge }
            }
        } catch let failure as T3ClientFailure {
            throw failure
        } catch {
            throw T3ClientFailure.network
        }
        return data
    }
}
