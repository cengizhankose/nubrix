import XCTest
@testable import Nubrix

final class T3TokenIssuerTests: XCTestCase {
    private let issuedAt = Date(timeIntervalSince1970: 1_800_000_000)

    private func isNearExpiry(afterDays days: Double) -> Bool {
        T3TokenIssuer.isNearExpiry(issuedAt: issuedAt, now: issuedAt.addingTimeInterval(days * 24 * 60 * 60))
    }

    func testFreshTokenIsNotNearExpiry() {
        XCTAssertFalse(isNearExpiry(afterDays: 1))
        XCTAssertFalse(isNearExpiry(afterDays: 28))
    }

    func testTokenInRenewalWindowIsNearExpiry() {
        XCTAssertTrue(isNearExpiry(afterDays: 29))
        XCTAssertTrue(isNearExpiry(afterDays: 31))
    }

    func testStoredTokenRoundTripsThroughJSON() throws {
        let stored = T3StoredToken(token: "abcdefghijklmnopqrstuvwxyz", issuedAt: issuedAt)
        let data = try JSONEncoder().encode(stored)
        XCTAssertEqual(try JSONDecoder().decode(T3StoredToken.self, from: data), stored)
    }
}
