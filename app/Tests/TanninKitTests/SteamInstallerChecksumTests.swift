import CryptoKit
import Security
import XCTest
@testable import TanninKit

final class SteamInstallerChecksumTests: XCTestCase {
    private var root: URL!
    private let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()

    override func setUpWithError() throws {
        root = FileManager.default.temporaryDirectory.appending(path: "tannin-steam-sha-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        try? FileManager.default.removeItem(at: root)
    }

    private func apply(installer file: URL, sha256: String? = nil) async throws -> (pinned: String?, error: Error?) {
        var steam = try Recipe.load(from: repo.appending(path: "compat-data/recipes/launchers/steam.json"))
        var pinned: String?
        steam.steps = steam.steps.map { step in
            guard case let .installer(_, pin, arguments, label, slow, okExitCodes, signer) = step else { return step }
            pinned = pin
            return .installer(url: file, sha256: sha256 ?? pin, arguments: arguments, label: label, slow: slow,
                              okExitCodes: okExitCodes, signer: signer)
        }
        let manifest = try EngineManifest.load(from: repo.appending(path: "app/Tests/Fixtures/highball-engines/engine-manifest.json"))
        let bottleDir = root.appending(path: "bottle")
        try FileManager.default.createDirectory(at: bottleDir, withIntermediateDirectories: true)
        var runner = RecipeRunner(paths: TanninPaths(home: root.appending(path: "home")),
                                  engine: InstalledEngine(manifest: manifest, root: root.appending(path: "engine")),
                                  bottle: Bottle(url: bottleDir, settings: BottleSettings(name: "Steam", engineID: manifest.id)))
        do {
            _ = try await runner.apply(steam)
            return (pinned, nil)
        } catch {
            return (pinned, error)
        }
    }

    private func isChecksumMismatch(_ error: Error?) -> Bool {
        if case TanninError.checksumMismatch = error as? TanninError ?? .missing("") { return true }
        return false
    }

    private func valveSetup() async throws -> URL {
        let url = URL(string: "https://cdn.akamai.steamstatic.com/client/installer/SteamSetup.exe")!
        guard let (download, response) = try? await URLSession.shared.download(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200 else { throw XCTSkip("SteamSetup.exe could not be downloaded") }
        let file = root.appending(path: "SteamSetup.exe")
        try FileManager.default.moveItem(at: download, to: file)
        return file
    }

    func testTheSteamRecipeRunsAnInstallerThatMatchesItsChecksum() async throws {
        let file = root.appending(path: "SteamSetup.exe")
        try Data("testname".utf8).write(to: file)
        let sha = SHA256.hash(data: Data("testname".utf8)).map { String(format: "%02x", $0) }.joined()
        let result = try await apply(installer: file, sha256: sha)
        XCTAssertFalse(isChecksumMismatch(result.error), "\(String(describing: result.error))")
    }

    func testTheSteamRecipeRunsAValveSignedInstallerWithAnotherChecksum() async throws {
        let file = try await valveSetup()
        var bytes = [UInt8](try Data(contentsOf: file))
        let pe = Int(bytes[0x3c]) | Int(bytes[0x3d]) << 8 | Int(bytes[0x3e]) << 16 | Int(bytes[0x3f]) << 24
        bytes[pe + 24 + 64] ^= 0xff
        try Data(bytes).write(to: file)
        let result = try await apply(installer: file)
        XCTAssertEqual(result.pinned?.count, 64)
        XCTAssertFalse(isChecksumMismatch(result.error), "\(String(describing: result.error))")
    }

    func testTheSteamRecipeRefusesAnInstallerThatIsNeitherPinnedNorSignedByValve() async throws {
        let file = root.appending(path: "SteamSetup.exe")
        try Data("testname".utf8).write(to: file)
        let result = try await apply(installer: file)
        guard case let TanninError.checksumMismatch(name, expected, _)? = result.error as? TanninError else {
            return XCTFail("the installer ran: \(String(describing: result.error))")
        }
        XCTAssertEqual(name, "SteamSetup.exe")
        XCTAssertEqual(expected, result.pinned)
    }

    func testTheSteamRecipeRefusesAnInstallerValidlySignedBySomeoneElse() async throws {
        let url = URL(string: "https://downloader.battle.net/download/getInstaller?os=win&installer=Battle.net-Setup.exe")!
        guard let (download, response) = try? await URLSession.shared.download(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200 else { throw XCTSkip("Battle.net-Setup.exe could not be downloaded") }
        let file = root.appending(path: "SteamSetup.exe")
        try FileManager.default.moveItem(at: download, to: file)
        let signer = try XCTUnwrap(Authenticode.signerName(of: file), "The other installer must have a valid signature")
        XCTAssertNotEqual(signer, "Valve Corp.")

        let result = try await apply(installer: file)
        XCTAssertTrue(isChecksumMismatch(result.error), "the installer ran: \(String(describing: result.error))")
    }

    func testAChangedByteBreaksTheValveSignature() async throws {
        let file = try await valveSetup()
        XCTAssertEqual(Authenticode.signerName(of: file), "Valve Corp.")
        var bytes = [UInt8](try Data(contentsOf: file))
        bytes[5000] ^= 0xff
        try Data(bytes).write(to: file)
        XCTAssertNil(Authenticode.signerName(of: file))
    }

    func testInstallerAndTimestampSignersRequireTheirOwnCertificateUsage() async throws {
        let file = try await valveSetup()
        let image = try XCTUnwrap(Authenticode.PEImage([UInt8](Data(contentsOf: file))))
        let blob = try XCTUnwrap(image.certificate)
        let signed = try XCTUnwrap(Authenticode.verifySignedData(blob))
        let date = try XCTUnwrap(signed.timestamp)
        let timestampSigner = try XCTUnwrap(signed.certificates.first { certificate in
            var name: CFString?
            SecCertificateCopyCommonName(certificate, &name)
            return (name as String?) == "DigiCert Timestamp 2023"
        })

        XCTAssertTrue(Authenticode.trusted(signed.signer, signed.certificates, at: date, usage: .codeSigning))
        XCTAssertTrue(Authenticode.trusted(timestampSigner, signed.certificates, at: date, usage: .timestamping))
        XCTAssertFalse(Authenticode.trusted(signed.signer, signed.certificates, at: date, usage: .timestamping),
                       "The code-signing certificate must not validate a timestamp")
        XCTAssertFalse(Authenticode.trusted(timestampSigner, signed.certificates, at: date, usage: .codeSigning),
                       "The time-stamping certificate must not validate code")
    }
}
