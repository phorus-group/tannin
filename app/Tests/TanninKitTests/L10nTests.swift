import XCTest
@testable import TanninKit

/// Existing English copy assertions must not depend on the developer's macOS language.
/// The argument domain is process-local: no preference file or installed app is changed.
class EnglishCopyTestCase: XCTestCase {
    private var savedArguments: [String: Any] = [:]
    override func setUp() {
        super.setUp()
        savedArguments = UserDefaults.standard.volatileDomain(forName: UserDefaults.argumentDomain)
        var arguments = savedArguments
        arguments["TanninLanguage"] = "en"
        UserDefaults.standard.setVolatileDomain(arguments, forName: UserDefaults.argumentDomain)
    }
    override func tearDown() {
        UserDefaults.standard.setVolatileDomain(savedArguments, forName: UserDefaults.argumentDomain)
        super.tearDown()
    }
}
