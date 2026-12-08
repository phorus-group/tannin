import XCTest
@testable import TanninKit

final class AuthenticodeTests: XCTestCase {
    func testCertificateLengthMustFitTheEntry() {
        XCTAssertNil(Authenticode.certificateEntryLength(7, tableSize: 16))
        XCTAssertNil(Authenticode.certificateEntryLength(17, tableSize: 16))
        XCTAssertEqual(Authenticode.certificateEntryLength(13, tableSize: 16), 13)
        XCTAssertEqual(Authenticode.certificateEntryLength(16, tableSize: 16), 16)
    }

    func testCertificateEnvelopeAllowsOnlyZeroAlignmentPadding() {
        let sequence: [UInt8] = [0x30, 0x03, 0x02, 0x01, 0x01]
        XCTAssertEqual(Authenticode.signedDataEnvelope(sequence + [0, 0, 0]), Data(sequence))
        XCTAssertNil(Authenticode.signedDataEnvelope(sequence + [0, 1, 0]))
        XCTAssertNil(Authenticode.signedDataEnvelope(sequence + Array(repeating: 0, count: 11)))
    }
}
