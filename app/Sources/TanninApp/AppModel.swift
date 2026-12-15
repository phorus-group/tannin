import AppKit
import Metal
import Foundation
import Observation
import TanninKit

enum Page: Hashable {
    case games, installed, steam, bottles
    case game(Int)
    case program(String)
    case storeGame(Int)
    case bottle(String)
}

enum SetupPage: String, Equatable {
    case welcome, checks, engine, steamOffer, steamInstalling, steamFailed, signIn, done
}

struct AppAlert: Equatable {
    let title: String
    let message: String
}

struct CrashedGame: Equatable {
    let appid: Int
    let ranFor: TimeInterval
}

enum EngineUpdate: Equatable {
    case available
    case installing(Double)
    case blocked(String)
}

enum EnginePhase: Equatable {
    case downloading, paused, verifying, unpacking, done
    case network, disk, checksum
    case blocked(String)
}

enum SteamStep: Int, CaseIterable {
    case bottle, download, install, firstStart

    var title: String {
        switch self {
        case .bottle: T("setup.steam.step.bottle")
        case .download: T("setup.steam.step.download")
        case .install: T("setup.steam.step.install")
        case .firstStart: T("setup.steam.step.firstStart")
        }
    }

    var doing: String { T("setup.steam.step.\(key).doing") }

    func after(_ line: String) -> SteamStep {
        self == .download && line.contains("] starting ") && line.localizedCaseInsensitiveContains("SteamSetup") ? .install : self
    }

    private var key: String {
        switch self {
        case .bottle: "bottle"
        case .download: "download"
        case .install: "install"
        case .firstStart: "firstStart"
        }
    }
}

struct LibraryProgram: Identifiable, Hashable {
    let id: String
    let name: String
    let bottle: String
    let pinID: UUID
    var hue: Double { Double(abs(id.hashValue) % 997) / 997 }
}

struct ProgramChoice: Equatable {
    let bottle: String
    let files: [String]
}

struct LibraryGame: Identifiable, Hashable {
    let appid: Int
    let name: String
    let compat: Compat
    let antiCheat: String?
    let kernelAntiCheat: Bool
    let installed: SteamGame?
    let art: URL?
    let renderer: String?
    var id: Int { appid }
    var hue: Double { Double(appid % 997) / 997 }
}

@MainActor @Observable
final class AppModel {
    static let steamBottleName = "Steam"

    let paths: TanninPaths
    var page: Page = .games {
        didSet {
            if oldValue != page { steamOpenWaitPage = nil }
        }
    }
    var search = ""
    var showSetup = false
    var setupPage: SetupPage = .welcome {
        didSet {
            guard setupPage != oldValue else { return }
            if setupPage == .done { setupDefaults.removeObject(forKey: Self.setupPageKey) }
            else { setupDefaults.set(setupPage.rawValue, forKey: Self.setupPageKey) }
        }
    }

    var engine: InstalledEngine?
    @ObservationIgnored var processChecks = 0
    var engineChoiceRevision = 0
    @ObservationIgnored var programBitsCache: [Int: GameProgram.Bits] = [:]
    var appleSiliconMac = Machine.isAppleSilicon
    var engineBottleSetup: EngineKind?
    var engineBottleReady: Int?
    @ObservationIgnored var askForDocuments: (() -> Void)?
    @ObservationIgnored var installScriptStamp: [String: Date] = [:]
    var engineSetupAsk: LibraryGame?
    var bundledARM64ManifestURL: URL? = AppModel.arm64EngineManifestURL()
    @ObservationIgnored private var ticking = false
    var enginePhase: EnginePhase = .downloading
    var engineBytes: (done: Int64, total: Int64) = (0, 0)
    var engineStarted = Date()
    private var engineTask: Task<Void, Never>?

    var steamStep: SteamStep = .bottle
    var steamFailedStep: SteamStep? {
        didSet { setupDefaults.set(steamFailedStep?.rawValue, forKey: Self.failedStepKey) }
    }
    var steamDownloadDamaged = false
    var steamStarted: Date?
    var steamRestarted = false
    private(set) var steamOpenWaitPage: Page?
    var steamPollInterval: Duration = .seconds(3)
    var steamFirstStartLimit: TimeInterval = 45 * 60
    var steamQuietLimit: TimeInterval = 120
    private var steamTask: Task<Void, Never>?

    var bottles: [Bottle] = []
    var programs: [LibraryProgram] = []
    var pendingProgramFile: URL?
    private var pendingLinks: [URL] = []
    var programChoice: ProgramChoice?
    var steamRunning = false
    var steamSignedIn = false
    var macSteamOpen = false
    var games: [LibraryGame] = []
    var runningGames: [Int: Date] = [:]
    var otherGamesRunning: Set<String> = [] {
        didSet { writeRunningGames() }
    }
    private var lastWrittenRunning: [String]?
    private var outcomes: [String: RunningGames.Outcome] = [:]
    private var activeRequests: Set<String> = []
    private var steamRequests: [Int: String] = [:]
    private var runningCounts: [String: Int] = [:]
    private(set) var friendsGames: Set<Int> = []
    var startingGame: Int?
    var menuBarStart = false
    var installingUpdate = false
    private var launchModeKnown = false
    private var startupDone = false
    var startingSince: Date?
    private var crashHandlerSeen: Set<Int> = []
    private var stoppedGames: Set<Int> = []
    var gameLogs: [Int: URL] = [:]
    var startTimes: [Int: Date] = [:]
    private var launchFacts: [Int: (renderer: String, engine: String)] = [:]
    private var playAttempts: [Int: UUID] = [:]
    @ObservationIgnored private var checkingEngines: Set<String> = []
    private var calibrationStops: Set<Int> = []
    private var programStarts: [String: Date] = [:]
    private(set) var restartingForStep: String?
    private(set) var macCalibrationStep: Int?
    private var measuredGames: [Int: Bool] = [:]
    private var calibrationRestarts: Set<String> = []
    private(set) var calibrationRestart: Task<Void, Never>?
    static let shortRun: TimeInterval = 30
    var gameStartLimit: TimeInterval = 180
    var crashedGame: CrashedGame?
    var alert: AppAlert?
    var steamBroken = false
    private(set) var steamRunningSince: Date?
    private(set) var runningSteamName: String?
    private(set) var gameBottleNames: [Int: String] = [:]
    var steamRepairing = false
    var libraryLoaded = true
    private var libraryStamp: [String: Date] = [:]
    var setupDefaults: UserDefaults = AppDefaults.standard
    static let setupPageKey = "setupPage"
    static let steamOfferDoneKey = "steamOfferDone"
    static let failedStepKey = "setupFailedStep"
    static let blockedEnginesKey = "blockedEngines"
    static let pendingEnginesKey = "pendingEngineChecks"
    var logSubject: String?
    var logTitle: String?
    var logText = ""
    var addGameOpen = false
    var addGameTab = 0
    var newBottleOpen = false
    var bottleToDelete: Bottle?
    var friendsSheetOpen = false
    var lastMessage: String?
    var tour: GuidedTour?
    var settingsTab: SettingsTab = .general

    var gameDB = GameDB(directories: [])
    var bundledManifestURL: URL? = AppModel.engineManifestURL()
    var engineUpdate: EngineUpdate?
    var movingBottles: Set<String> = []
    var unmovedBottles: [String: String] = [:]
    var settingsDefaults: UserDefaults
    var updatesGameList: Bool
    var openInBrowser: (URL) -> Void = { NSWorkspace.shared.open($0) }
    var gameListUpdater: @Sendable (TanninPaths) async throws -> Void = { try await GameListUpdate.update(paths: $0) }
    private var gameListUpdating = false
    private var gameListFailed: Date?
    private var poll: Timer?
    private let servicesStarted: Bool
    private var macAppsTask: Task<Void, Never>?
    private var macAppsAgain = false
    var openMainWindow: (() -> Void)?
    private(set) var macAppsRevision = 0
    private(set) var upscalingRevision = 0
    let upscalingSupported = MetalFXUpscaling.supported

    struct Startup {
        var settings: UserDefaults = AppSettings.defaults
        var standard: UserDefaults = AppDefaults.standard
        var gameDirectories: @MainActor () -> [URL] = { AppModel.gameDirectories() }
        var gameListUpdater: @Sendable (TanninPaths) async throws -> Void = { try await GameListUpdate.update(paths: $0) }
    }

    init(paths: TanninPaths = TanninPaths(), startServices: Bool = true, startup: Startup = Startup()) {
        self.paths = paths
        self.servicesStarted = startServices
        settingsDefaults = startServices ? startup.settings : AppDefaults.standard
        updatesGameList = startServices
        guard startServices else { return }
        askForDocuments = {
            Task.detached { _ = try? FileManager.default.contentsOfDirectory(atPath: FileManager.default.homeDirectoryForCurrentUser.appending(path: "Documents").path) }
        }
        setupDefaults = startup.standard
        gameListUpdater = startup.gameListUpdater
        gameDB = GameDB(directories: startup.gameDirectories())
        chooseEngine()
        reloadBottles()
        checkEngineUpdate()
        if let page = resumePage() { resumeSetup(at: page) }
        poll = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.tick() }
        }
        Task { await refreshProcesses() }
        loadLibraryFirstTime()
        IconFrame.apply(paths: paths)
        let defaults = startup.settings
        Task {
            await checkPendingEngines()
            await moveBottlesToEngine()
            startupDone = true
            startSteamIfAsked(defaults)
        }
        updateGameListIfDue()
        startHousekeeping()
        MetalFXUpscaling.migrate(defaults: startup.standard)
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.writeRunningGames(quitting: true)
                if self?.installingUpdate != true { self?.quitSteamIfAsked() }
            }
        }
        AcceptanceDriver.start(self)
    }

    @discardableResult
    func startHousekeeping() -> Task<Void, Never> {
        pruneLogs()
    }

    @discardableResult
    func pruneLogs() -> Task<Void, Never> {
        let logs = paths.logs
        return Task.detached(priority: .utility) { LogPruner.prune(directory: logs) }
    }

    @discardableResult
    func updateGameListIfDue() -> Task<Void, Never>? {
        let defaults = settingsDefaults
        guard !gameListUpdating, Date().timeIntervalSince(gameListFailed ?? .distantPast) > 3600,
              AppSettings.gameListUpdateDue(enabled: defaults.object(forKey: AppSettings.updateGameListKey) as? Bool ?? true,
                                            last: defaults.object(forKey: AppSettings.gameListCheckedKey) as? Date) else { return nil }
        let paths = paths
        let update = gameListUpdater
        gameListUpdating = true
        return Task.detached {
            defer { Task { @MainActor in self.gameListUpdating = false } }
            do {
                try await update(paths)
                await MainActor.run {
                    defaults.set(Date(), forKey: AppSettings.gameListCheckedKey)
                    self.gameDB = GameDB(directories: Self.gameDirectories())
                    self.reloadLibrary()
                }
            } catch {
                await MainActor.run {
                    self.gameListFailed = Date()
                    self.appendLog("note: the compatibility list was not updated: \(error.localizedDescription)")
                }
            }
        }
    }

    func tick() async {
        guard !ticking else { return }
        ticking = true
        defer { ticking = false }
        await refreshProcesses()
        if let bottle = steamBottle, libraryLoaded {
            let stamp = SteamLibrary.manifestStamp(of: bottle)
            if stamp != libraryStamp { reloadLibrary() }
        }
        prepareInstallScripts()
        if updatesGameList { updateGameListIfDue() }
        if upgradeTargets.contains(where: { !EngineUpgrade.movable(bottles, to: $0.id).allSatisfy { unmovedBottles[$0.name] != nil } }) {
            await moveBottlesToEngine()
        }
    }

    func prepareInstallScripts() {
        guard let bottle = runningSteam, bottle.name != Self.steamBottleName, let runner = runner(for: bottle) else { return }
        let stamp = SteamLibrary.manifestStamp(of: bottle)
        guard stamp != installScriptStamp else { return }
        installScriptStamp = stamp
        Task.detached {
            await runner.prepareSteamInstallScripts(appids: SteamLibrary.games(in: bottle).filter(\.isFullyInstalled).map(\.appid)) { line in
                Task { @MainActor in self.appendLog(line) }
            }
        }
    }

    func launched(menuBarStart: Bool) {
        self.menuBarStart = menuBarStart
        launchModeKnown = true
        startSteamIfAsked(settingsDefaults)
    }

    private func startSteamIfAsked(_ defaults: UserDefaults) {
        guard launchModeKnown, startupDone else { return }
        startupDone = false
        let steamInstalled = steamExe.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
        if AppSettings.startsSteam(enabled: defaults.object(forKey: AppSettings.startSteamKey) as? Bool ?? true,
                                   steamInstalled: steamInstalled, steamRunning: steamRunning, setupOpen: showSetup,
                                   menuBarStart: menuBarStart) {
            startSteamWindow()
        }
    }

    func gameRunningForUpdate() -> Bool {
        !runningGames.isEmpty || !otherGamesRunning.isEmpty || startingGame != nil || !movingBottles.isEmpty
            || QuietInstall.gameRunning(inPrefixes: bottles.map(\.url))
    }

    func quitSteamIfAsked() {
        guard AppSettings.quitsSteam(enabled: AppSettings.defaults.bool(forKey: AppSettings.quitSteamKey), steamRunning: steamRunning),
              let bottle = runningSteam, let runner = runner(for: bottle), !runner.steamGameIsRunning() else { return }
        let done = DispatchSemaphore(value: 0)
        Task.detached {
            try? await runner.stopSteam()
            done.signal()
        }
        _ = done.wait(timeout: .now() + 40)
    }

    static func gameDirectories() -> [URL] {
        var dirs: [URL] = []
        if let downloaded = GameListUpdate.gamesDirectory(paths: TanninPaths()) {
            dirs.append(downloaded)
        } else if let res = Bundle.main.resourceURL, FileManager.default.fileExists(atPath: res.appending(path: "db-games").path) {
            dirs.append(res.appending(path: "db-games"))
        } else {
            dirs.append(sourceTree.appending(path: "compat-data/games"))
        }
        return dirs
    }

    nonisolated static var sourceTree: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardizedFileURL
    }

    nonisolated static func recipe(_ id: String, paths: TanninPaths) throws -> Recipe {
        func recipeURL(in directory: URL, kinds: [String] = ["launchers", "games", "tweaks"]) -> URL? {
            for kind in kinds {
                let url = directory.appending(path: "\(kind)/\(id).json")
                if FileManager.default.fileExists(atPath: url.path) { return url }
            }
            return nil
        }

        let downloaded = GameListUpdate.directory(paths: paths).appending(path: "recipes")
        if let url = recipeURL(in: downloaded, kinds: ["games", "tweaks"]),
           let recipe = try? Recipe.load(from: url), recipe.kind != .launcher {
            return recipe
        }
        if let url = Bundle.main.url(forResource: id, withExtension: "json") { return try Recipe.load(from: url) }
        let source = sourceTree.appending(path: "compat-data/recipes")
        return try Recipe.load(from: recipeURL(in: source) ?? source.appending(path: "launchers/\(id).json"))
    }

    nonisolated static func gameRecipe(for entry: GameDBEntry?, paths: TanninPaths) -> Recipe? {
        guard let entry, let recipe = try? recipe(entry.id, paths: paths), recipe.kind == .game else { return nil }
        return recipe
    }

    func chooseEngine() {
        let complete = installedEngines
        let kind = generalEngineKind
        let ofKind = complete.filter { EngineKind(manifest: $0.manifest) == kind }
        let bundledID = kind == .appleSilicon ? bundledARM64Manifest?.id : bundledManifest?.id
        engine = EngineStore.defaultEngine(installed: ofKind.isEmpty ? complete : ofKind, bundledID: ofKind.isEmpty ? bundledManifest?.id : bundledID)
    }

    var bundledManifest: EngineManifest? { bundledManifestURL.flatMap { try? EngineManifest.load(from: $0) } }

    func checkEngineUpdate() {
        guard engineUpdate == nil, !newerEngines.isEmpty else { return }
        engineUpdate = .available
    }

    private var bundledEngines: [EngineManifest] {
        [bundledManifest, appleSiliconMac ? bundledARM64Manifest : nil].compactMap { $0 }
    }

    private var newerEngines: [EngineManifest] {
        let used = [engine?.id].compactMap { $0 } + bottles.filter { !$0.settings.engineExplicit }.map(\.settings.engineID)
        let installed = Set(installedEngines.map(\.id))
        return bundledEngines.filter { bundled in
            !installed.contains(bundled.id) && bundled.runs(onMacOS: EngineManifest.currentMacOS)
                && used.contains { EngineUpgrade.isNewer(bundled.id, than: $0) }
        }
    }

    private var upgradeTargets: [InstalledEngine] {
        let general = engine.map { EngineKind(manifest: $0.manifest) }
        let other = EngineKind.allCases.filter { kind in
            kind != general && bottles.contains { Self.engineKind(of: $0) == kind }
        }
        return [engine].compactMap { $0 } + other.compactMap { installedEngine($0) }
    }

    @discardableResult
    func installEngineUpdate() -> Task<Void, Never>? {
        let manifests = newerEngines
        guard engineUpdate == .available, !manifests.isEmpty else { return nil }
        engineUpdate = .installing(0)
        let paths = paths
        return Task {
            do {
                for manifest in manifests {
                    engineUpdate = .installing(0)
                    markPending(manifest.id, true)
                    let installed = try await EngineStore(paths: paths).install(manifest) { _, done, total in
                        Task { @MainActor in
                            if let total, total > 0 { self.engineUpdate = .installing(Double(done) / Double(total)) }
                        }
                    }
                    await finishEngineUpdate(installed)
                    if case .blocked = engineUpdate { return }
                }
            } catch {
                engineUpdate = .available
                appendLog("error: the new engine was not installed: \(error.localizedDescription)")
            }
        }
    }

    func checkPendingEngines() async {
        let store = EngineStore(paths: paths)
        for id in setupDefaults.stringArray(forKey: Self.pendingEnginesKey) ?? [] {
            guard let installed = try? store.engine(id), installed.isComplete else { continue }
            await finishEngineUpdate(installed)
        }
    }

    private func markPending(_ id: String, _ pending: Bool) {
        var set = Set(setupDefaults.stringArray(forKey: Self.pendingEnginesKey) ?? [])
        if pending { set.insert(id) } else { set.remove(id) }
        setupDefaults.set(Array(set), forKey: Self.pendingEnginesKey)
    }

    func checkEngineUpdateAgain() {
        let blocked = setupDefaults.stringArray(forKey: Self.blockedEnginesKey) ?? []
        guard let id = bundledEngines.map(\.id).first(where: blocked.contains) ?? bundledManifest?.id,
              let installed = try? EngineStore(paths: paths).engine(id) else { return }
        Task { await finishEngineUpdate(installed) }
    }

    func finishEngineUpdate(_ installed: InstalledEngine) async {
        var blocked = Set(setupDefaults.stringArray(forKey: Self.blockedEnginesKey) ?? [])
        let file = await Task.detached(priority: .userInitiated) { EngineUpgrade.blockedFile(in: installed) }.value
        markPending(installed.id, false)
        if let file {
            blocked.insert(installed.id)
            setupDefaults.set(Array(blocked), forKey: Self.blockedEnginesKey)
            engineUpdate = .blocked(file.lastPathComponent)
            return
        }
        blocked.remove(installed.id)
        setupDefaults.set(Array(blocked), forKey: Self.blockedEnginesKey)
        engineUpdate = nil
        chooseEngine()
        await moveBottlesToEngine()
    }

    func moveBottlesToEngine() async {
        guard movingBottles.isEmpty else { return }
        reloadBottles()
        for engine in upgradeTargets { await moveBottles(to: engine) }
    }

    private func moveBottles(to engine: InstalledEngine) async {
        let paths = paths
        for bottle in EngineUpgrade.movable(bottles, to: engine.id) where unmovedBottles[bottle.name] == nil {
            guard startingGame == nil || !steamBottles.contains(where: { $0.name == bottle.name }) else { continue }
            movingBottles.insert(bottle.name)
            let old = self.engine(for: bottle)
            let renderer = old.map { Renderer.defaultMode(for: $0) } == bottle.settings.renderer ? Renderer.defaultMode(for: engine) : nil
            let result = await Task.detached(priority: .utility) {
                Result { try EngineUpgrade.move(bottle, to: engine.id, paths: paths, renderer: renderer) }
            }.value
            movingBottles.remove(bottle.name)
            switch result {
            case .success: appendLog("note: moved the bottle \(bottle.name) from \(bottle.settings.engineID) to \(engine.id)")
            case .failure(let error):
                if let failed = error as? EngineUpgrade.CopyFailed { unmovedBottles[bottle.name] = failed.reason }
                appendLog("note: \(Self.problemText(error))")
            }
            reloadBottles()
        }
    }

    static func engineManifestURL() -> URL? {
        if let path = ProcessInfo.processInfo.environment["TANNIN_ENGINE_MANIFEST"] { return URL(fileURLWithPath: path) }
        return Bundle.main.url(forResource: "engine-manifest", withExtension: "json")
    }

    var steamBottle: Bottle? { bottles.first { $0.name == Self.steamBottleName } }

    var steamRoot: URL? { steamBottle.flatMap { SteamLibrary.steamRoot(of: $0) } }

    func reloadBottles() {
        bottles = ((try? BottleStore(paths: paths).list()) ?? []).sorted { $0.name < $1.name }
        programs = bottles.flatMap { bottle in
            bottle.settings.pins.filter {
                !LibraryIndex.isLauncherPin($0) && FileManager.default.fileExists(atPath: $0.executableURL(driveC: bottle.driveC).path)
            }.map { LibraryProgram(id: PlayLink.Target.pin(bottle: bottle.name, id: $0.id).libraryID, name: $0.name, bottle: bottle.name, pinID: $0.id) }
        }
        .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    func runner(for bottle: Bottle) -> WineRunner? {
        guard let engine = engine(for: bottle) else { return nil }
        return WineRunner(paths: paths, engine: engine, bottle: bottle)
    }

    func engine(for bottle: Bottle) -> InstalledEngine? {
        let id = bottle.settings.engineID
        if (setupDefaults.stringArray(forKey: Self.blockedEnginesKey) ?? []).contains(id) { return nil }
        if (setupDefaults.stringArray(forKey: Self.pendingEnginesKey) ?? []).contains(id) {
            checkPendingEngine(id)
            return nil
        }
        return (try? EngineStore(paths: paths).engine(id)) ?? engine
    }

    private func checkPendingEngine(_ id: String) {
        guard !checkingEngines.contains(id), let installed = try? EngineStore(paths: paths).engine(id), installed.isComplete else { return }
        checkingEngines.insert(id)
        Task {
            await finishEngineUpdate(installed)
            checkingEngines.remove(id)
        }
    }

    struct Checks {
        let macOS: String
        let macOSSupported: Bool
        let needsRosetta: Bool
        let rosetta: Bool
        let freeBytes: Int64
        let neededBytes: Int64
        var ok: Bool { macOSSupported && (!needsRosetta || rosetta) && freeBytes >= neededBytes }
    }

    func checks() -> Checks {
        let v = ProcessInfo.processInfo.operatingSystemVersion
        let values = try? freeSpaceFolder.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return Checks(macOS: "\(v.majorVersion).\(v.minorVersion)", macOSSupported: v.majorVersion >= AppSettings.minimumMacOS,
                      needsRosetta: Machine.isAppleSilicon,
                      rosetta: !Machine.rosettaMissing(),
                      freeBytes: values?.volumeAvailableCapacityForImportantUsage ?? 0, neededBytes: 8_000_000_000)
    }

    var freeSpaceFolder: URL {
        var folder = paths.home.standardizedFileURL
        while !FileManager.default.fileExists(atPath: folder.path), folder.path != "/" { folder = folder.deletingLastPathComponent() }
        return folder
    }

    func installRosetta() {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/softwareupdate")
        p.arguments = ["--install-rosetta", "--agree-to-license"]
        try? p.run()
    }

    func startEngineInstall() {
        setupPage = .engine
        enginePhase = .downloading
        engineBytes = (0, 0)
        engineStarted = Date()
        engineTask?.cancel()
        engineTask = Task {
            do {
                guard let url = bundledManifestURL else { throw TanninError.missing("engine-manifest.json") }
                let manifest = try EngineManifest.load(from: url)
                markPending(manifest.id, true)
                if manifest.components.values.allSatisfy({ $0.url.isFileURL }) { enginePhase = .verifying }
                let installed = try await EngineStore(paths: paths).install(manifest) { _, done, total in
                    Task { @MainActor in
                        self.engineBytes = (done, total ?? 0)
                        if let total, total > 0, done >= total { self.enginePhase = .unpacking }
                    }
                }
                checkEngineBlocked(installed)
                if enginePhase == .done {
                    markPending(installed.id, false)
                    engine = installed
                }
            } catch is CancellationError {
                enginePhase = .paused
            } catch let error as TanninError {
                if case .checksumMismatch = error { enginePhase = .checksum } else { enginePhase = .network }
                lastMessage = error.localizedDescription
            } catch let error as URLError where error.code == .cancelled {
                enginePhase = .paused
            } catch let error as CocoaError where error.code == .fileWriteOutOfSpace {
                enginePhase = .disk
            } catch {
                enginePhase = .network
                lastMessage = error.localizedDescription
            }
        }
    }

    func pauseEngineInstall() {
        engineTask?.cancel()
        enginePhase = .paused
    }

    func cancelSetup() {
        engineTask?.cancel()
        steamTask?.cancel()
        switch setupPage {
        case .engine: setupPage = .checks
        case .steamInstalling, .steamFailed: stopSteam(); setupPage = .steamOffer
        default: break
        }
    }

    func skipSteam() {
        setupDefaults.set(true, forKey: Self.steamOfferDoneKey)
        setupPage = .done
    }

    func installSteam() {
        setupPage = .steamInstalling
        steamFailedStep = nil
        steamDownloadDamaged = false
        steamRestarted = false
        steamStarted = nil
        steamTask?.cancel()
        steamTask = Task { await runSteamInstall() }
    }

    private func runSteamInstall() async {
        defer { steamRepairing = false }
        askForDocuments?()
        guard let engine else { steamFailedStep = .bottle; setupPage = .steamFailed; return }
        do {
            steamStep = .bottle
            var bottle: Bottle
            if let existing = steamBottle {
                bottle = existing
            } else {
                bottle = try await BottleStore(paths: paths).create(name: Self.steamBottleName, engine: engine)
            }
            reloadBottles()
            let recipe = try Self.recipe("steam", paths: paths)
            steamStep = .download
            var recipeRunner = RecipeRunner(paths: paths, engine: engine, bottle: bottle)
            let notes = try await recipeRunner.apply(recipe) { line in
                Task { @MainActor in
                    self.appendLog(line)
                    self.steamStep = self.steamStep.after(line)
                }
            }
            for note in notes { appendLog("note: \(note)") }
            reloadBottles()
            bottle = steamBottle ?? recipeRunner.bottle
            await firstStartSteam(bottle)
            guard setupPage == .signIn else { return }
            setupDefaults.set(true, forKey: Self.steamOfferDoneKey)
            await waitForSignIn()
        } catch is CancellationError {
        } catch {
            appendLog("error: \(error.localizedDescription)")
            if case TanninError.checksumMismatch = error {
                steamDownloadDamaged = true
                steamFailedStep = .download
            } else {
                steamFailedStep = steamStep
            }
            setupPage = .steamFailed
        }
    }

    func waitForSignIn() async {
        var quietSince: Date?
        while !Task.isCancelled, setupPage == .signIn {
            try? await Task.sleep(for: steamPollInterval)
            await refreshProcesses()
            if steamSignedIn { setupPage = .done; reloadLibrary(); return }
            quietSince = steamRunning ? nil : quietSince ?? Date()
            if steamBroken || Date().timeIntervalSince(quietSince ?? Date()) > steamQuietLimit {
                appendLog("error: " + (steamBroken ? "Steam shows a black window" : "Steam quit before the sign-in"))
                failSteamSetup(at: .firstStart)
            }
        }
    }

    func firstStartSteam(_ bottle: Bottle) async {
        steamStep = .firstStart
        let started = Date()
        steamStarted = started
        let ended = SteamStartEnd()
        guard let runner = runner(for: bottle), let pin = steamPin(of: bottle) else {
            appendLog("error: the bottle \(bottle.name) has no Steam program")
            failSteamSetup(at: .firstStart)
            return
        }
        let environment = steamEnvironment(for: bottle)
        Task.detached {
            do {
                let result = try await runner.startResumingKnownSteamCrash(pin: pin, extraEnvironment: environment) { line in
                    Task { @MainActor in self.appendLog(line) }
                }
                if result.resumed { await MainActor.run { self.steamRestarted = true } }
                ended.set(nil)
            } catch {
                ended.set(error)
            }
        }
        var quietSince: Date?
        while !Task.isCancelled {
            try? await Task.sleep(for: steamPollInterval)
            await refreshProcesses()
            quietSince = ended.done && !steamRunning ? quietSince ?? Date() : nil
            let running = steamRunning || Date().timeIntervalSince(quietSince ?? Date()) < (ended.error == nil ? 30 : 0)
            switch Self.steamWait(started: started, now: Date(), limit: steamFirstStartLimit, ready: steamWindowReady,
                                  startEnded: ended.done, running: running, broken: steamBroken) {
            case .wait: continue
            case .ready: setupPage = .signIn
            case .failed:
                appendLog("error: " + (ended.error.map { "\($0)" } ?? "Steam did not show its window"))
                failSteamSetup(at: .firstStart)
            }
            return
        }
    }

    private func failSteamSetup(at step: SteamStep) {
        steamFailedStep = step
        setupPage = .steamFailed
    }

    func steamPin(of bottle: Bottle) -> Pin? {
        bottle.settings.pins.first { $0.path.lowercased().hasSuffix("steam.exe") }
    }

    enum SteamWait: Equatable { case wait, ready, failed }

    nonisolated static func steamWait(started: Date, now: Date, limit: TimeInterval, ready: Bool, startEnded: Bool, running: Bool,
                                      broken: Bool = false) -> SteamWait {
        if broken { return .failed }
        if ready { return .ready }
        if startEnded && !running { return .failed }
        return now.timeIntervalSince(started) > limit ? .failed : .wait
    }

    var steamWindowReady: Bool {
        guard let root = steamRoot, steamRunning else { return false }
        return FileManager.default.fileExists(atPath: root.appending(path: "steamui.dll").path)
            && runningCommandLines().contains { $0.localizedCaseInsensitiveContains("steamwebhelper.exe") }
    }

    @discardableResult
    func startSteamWindow(_ bottle: Bottle? = nil, requestedFrom page: Page? = nil) -> Task<Void, Never>? {
        guard let bottle = bottle ?? steamBottle, !movingBottles.contains(bottle.name), let runner = runner(for: bottle),
              let pin = bottle.settings.pins.first(where: { $0.path.lowercased().hasSuffix("steam.exe") }) else { return nil }
        guard !askToStopGame(outside: bottle) else { return nil }
        let environment = steamEnvironment(for: bottle)
        let others = otherSteamRunners(than: bottle)
        return Task.detached {
            for other in others where other.steamIsRunning() { try? await other.stopSteam() }
            await runner.prepareSteamInstallScripts(appids: SteamLibrary.games(in: runner.bottle).map(\.appid)) { line in
                Task { @MainActor in self.appendLog(line) }
            }
            do {
                let result = try await runner.startResumingKnownSteamCrash(pin: pin, extraEnvironment: environment) { line in
                    Task { @MainActor in self.appendLog(line) }
                }
                if result.resumed { await MainActor.run { self.steamRestarted = true } }
            } catch {
                if let page { await self.recordSteamFailure(error, on: page, runner: runner) }
            }
            await self.refreshProcesses()
        }
    }

    @discardableResult
    func openSteam() -> Task<Void, Never>? {
        steamOpenWaitPage = nil
        if steamRunning { return steamURL("steam://open/main") }
        return startSteamWindow(requestedFrom: page)
    }

    var runningSteam: Bottle? { runningSteamName.flatMap { name in bottles.first { $0.name == name } } }

    private func otherSteamRunners(than bottle: Bottle) -> [WineRunner] {
        steamBottles.filter { $0.name != bottle.name }.compactMap { runner(for: $0) }
    }

    private func askToStopGame(in runners: [WineRunner]) -> Bool {
        guard let busy = runners.first(where: { $0.steamGameIsRunning() }) else { return false }
        let appid = gameBottleNames.first { $0.value == busy.bottle.name && runningGames[$0.key] != nil }?.key
        alert = AppAlert(title: T("steam.other.game", appid.flatMap { game($0)?.name } ?? T("steam.other.game.unknown")),
                         message: T("steam.other.game.body"))
        return true
    }

    private func askToStopGame(outside bottle: Bottle) -> Bool { askToStopGame(in: otherSteamRunners(than: bottle)) }

    func quitSteam() {
        guard let runner = (runningSteam ?? steamBottle).flatMap({ runner(for: $0) }), !askToStopGame(in: [runner]) else { return }
        stopSteam()
    }

    func stopSteam() {
        guard let bottle = runningSteam ?? steamBottle, let runner = runner(for: bottle) else { return }
        Task.detached {
            try? await runner.stopSteam()
            await self.refreshProcesses()
        }
    }

    @discardableResult
    func repairSteam() -> Task<Void, Never> {
        steamRepairing = true
        showSetup = true
        let runners = steamBottles.compactMap { runner(for: $0) }
        return Task {
            for runner in runners { try? await Task.detached { try await runner.stopSteam() }.value }
            await refreshProcesses()
            guard !steamRunning else {
                steamRepairing = false
                showSetup = false
                alert = AppAlert(title: T("steam.repair.stopFailed"), message: T("steam.repair.stopFailed.body"))
                return
            }
            installSteam()
        }
    }

    var steamExe: URL? { steamRoot?.appending(path: "steam.exe") }

    func openStorePage(_ appid: Int) {
        if steamExe.map({ FileManager.default.fileExists(atPath: $0.path) }) == true, steamURL("steam://store/\(appid)") != nil { return }
        openInBrowser(URL(string: "https://store.steampowered.com/app/\(appid)")!)
    }

    @discardableResult
    func steamURL(_ url: String) -> Task<Void, Never>? {
        guard let bottle = runningSteam ?? steamBottle, !movingBottles.contains(bottle.name), let runner = runner(for: bottle),
              let exe = SteamLibrary.steamRoot(of: bottle)?.appending(path: "steam.exe") else { return nil }
        let page = page
        steamOpenWaitPage = nil
        let environment = steamRunning ? [:] : steamEnvironment(for: bottle)
        return Task.detached {
            do {
                try await runner.start(exe, arguments: [url], extraEnvironment: environment)
            } catch {
                await self.recordSteamFailure(error, on: page, runner: runner)
            }
        }
    }

    private func recordSteamFailure(_ error: Error, on page: Page, runner: WineRunner) {
        appendLog("error: \(error)")
        if case TanninError.syncModeInUse = error, self.page == page, runner.steamGameIsRunning() {
            steamOpenWaitPage = page
        }
    }

    func quitMacSteam() {
        NSRunningApplication.runningApplications(withBundleIdentifier: MacSteam.bundleID).forEach { $0.terminate() }
    }

    private func runningCommandLines() -> [String] {
        guard let bottle = steamBottle else { return [] }
        return Self.commandLines(ofPrefix: bottle.url)
    }

    nonisolated private static func commandLines(ofPrefix prefix: URL) -> [String] {
        ProcessTable.processes(ofPrefix: prefix).compactMap {
            ProcessTable.commandLineAndEnvironment(of: $0)?.arguments.joined(separator: " ")
        }
    }

    /// Reads the process table and the Steam registry away from the main thread. With a Steam
    /// bottle a read takes about 200 ms, which held the window still every 3 seconds.
    func refreshProcesses() async {
        processChecks += 1
        macSteamOpen = !NSRunningApplication.runningApplications(withBundleIdentifier: MacSteam.bundleID).isEmpty
        guard let bottle = steamBottle ?? steamBottles.first else {
            steamRunning = false
            runningSteamName = nil
            gameBottleNames = [:]
            steamSignedIn = false
            steamBroken = false
            steamRunningSince = nil
            friendsGames.removeAll()
            steamOpenWaitPage = nil
            runningGames = [:]
            writeRunningGames()
            return
        }
        let prefix = bottle.url
        let since = steamRunningSince ?? Date()
        let all = [bottle] + steamBottles.filter { $0.url != prefix }
        let (active, signedIn, linesByBottle, broken) = await Task.detached(priority: .utility) {
            let active = all.first { WineRunner.steamIsRunning(inPrefix: $0.url) }
            return (active, SteamAccounts.signedIn(bottleURL: prefix) != nil, all.map { ($0.name, Self.commandLines(ofPrefix: $0.url)) },
                    active.flatMap { SteamLibrary.steamRoot(of: $0) }.map { SteamFirstStart.isBroken(steamRoot: $0, runningSince: since) } == true)
        }.value
        guard (steamBottle ?? steamBottles.first)?.url == prefix else { return }
        let lines = linesByBottle.flatMap(\.1)
        steamRunningSince = active != nil ? since : nil
        steamRunning = active != nil
        runningSteamName = active?.name
        steamSignedIn = signedIn
        steamBroken = broken
        var now: [Int: Date] = [:]
        for game in games {
            guard let folder = game.installed?.installdir, !folder.isEmpty else { continue }
            let owner = linesByBottle.first { $0.1.contains { $0.contains("common\\\(folder)\\") || $0.contains("common/\(folder)/") } }
            if let owner {
                now[game.appid] = runningGames[game.appid] ?? Date()
                gameBottleNames[game.appid] = owner.0
            }
        }
        if let starting = startingGame, now[starting] != nil { startingGame = nil }
        if let starting = startingGame, now[starting] == nil, Date().timeIntervalSince(startingSince ?? Date()) > gameStartLimit {
            launchFacts[starting] = nil
            finishSteamRequest(starting, status: 1)
            startingGame = nil
            friendsGames.remove(starting)
            crashedGame = CrashedGame(appid: starting, ranFor: 0)
        }
        if lines.contains(where: { $0.localizedCaseInsensitiveContains("winedbg") }) { crashHandlerSeen.formUnion(now.keys) }
        for appid in Set(runningGames.keys).subtracting(now.keys) {
            let ranFor = Date().timeIntervalSince(runningGames[appid] ?? Date())
            let stopped = stoppedGames.remove(appid) != nil
            let bottle = gameBottle(appid) ?? bottle
            SessionWatch.append(SessionRecord(title: game(appid)?.name ?? String(appid), bottle: bottle.name, appid: appid,
                                              started: runningGames[appid] ?? Date(), ended: Date(),
                                              reason: stopped ? "stopped" : "ended",
                                              renderer: launchFacts[appid]?.renderer ?? playRenderer(appid, in: bottle),
                                              engine: launchFacts[appid]?.engine ?? bottle.settings.engineID), to: paths.logs)
            launchFacts[appid] = nil
            finishSteamRequest(appid, status: 0)
            if !stopped, ranFor < Self.shortRun || crashHandlerSeen.contains(appid) { crashedGame = CrashedGame(appid: appid, ranFor: ranFor) }
            crashHandlerSeen.remove(appid)
        }
        let ended = Set(runningGames.keys).subtracting(now.keys)
        for appid in calibrationStops {
            if now[appid] != nil { MetalFXUpscaling.requestStop(.steam(appid), bottle: (gameBottle(appid) ?? bottle).url) }
            else if startingGame != appid { calibrationStops.remove(appid) }
        }
        for appid in now.keys {
            collectUpscaling(appid)
        }
        let finishedFriendsGames = friendsGames.intersection(runningGames.keys).subtracting(now.keys)
        friendsGames.subtract(finishedFriendsGames)
        runningGames = now
        gameBottleNames = gameBottleNames.filter { now[$0.key] != nil }
        checkMeasuredGames(now)
        for appid in ended { self.ended(.steam(appid)) }
        if now.isEmpty { restartSteamForCalibration() }
        writeRunningGames()
        if steamOpenWaitPage != nil, !steamBottles.contains(where: { runner(for: $0)?.steamGameIsRunning() == true }) {
            steamOpenWaitPage = nil
        }
        if !finishedFriendsGames.isEmpty, now.isEmpty, startingGame == nil {
            restoreSteamWindow(in: finishedFriendsGames.first.flatMap { gameBottle($0) } ?? bottle)
        }
    }

    func gameBottle(_ appid: Int) -> Bottle? {
        gameBottleNames[appid].flatMap { name in bottles.first { $0.name == name } } ?? steamBottle(for: engineKind(for: appid)) ?? steamBottle
    }

    func writeRunningGames(quitting: Bool = false, force: Bool = false) {
        let ids = quitting ? [] : runningGames.keys.sorted().map { PlayLink.Target.steam(appid: $0).libraryID } + otherGamesRunning.sorted()
        guard quitting || force || ids != lastWrittenRunning else { return }
        lastWrittenRunning = ids
        RunningGames.write(ids, outcomes: outcomes, requests: activeRequests.sorted(), paths: paths)
    }

    private func restoreSteamWindow(in bottle: Bottle) {
        guard let runner = runner(for: bottle),
              let pin = bottle.settings.pins.first(where: { $0.path.lowercased().hasSuffix("steam.exe") }) else { return }
        Task {
            guard !runner.steamGameIsRunning(), startingGame == nil else { return }
            do {
                let sync = runner.launcherSync(for: pin.launchURL(driveC: bottle.driveC))
                let environment = pin.environment.merging(sync?.environment ?? [:]) { $1 }.merging(self.steamEnvironment(for: bottle)) { $1 }
                let outcome = try await runner.restartSteamIfMismatched(renderer: pin.renderer, extraEnvironment: environment)
                guard startingGame == nil else { return }
                switch outcome {
                case .noClient, .restarted: startSteamWindow(bottle)
                case .serves, .kept: break
                }
            } catch {
                appendLog("error: \(error)")
            }
        }
    }

    func reloadLibrary() {
        programBitsCache = [:]
        guard let bottle = steamBottle else { games = []; libraryLoaded = true; return }
        let stamp = SteamLibrary.manifestStamp(of: bottle)
        setLibrary(installed: SteamLibrary.games(in: bottle), owned: SteamOwnedLibrary.games(in: bottle).map { ($0.appid, $0.name, $0.localCapsule) },
                   stamp: stamp)
    }

    @discardableResult
    func loadLibraryFirstTime() -> Task<Void, Never>? {
        guard let bottle = steamBottle else { reloadLibrary(); return nil }
        libraryLoaded = false
        return Task.detached(priority: .userInitiated) {
            let stamp = SteamLibrary.manifestStamp(of: bottle)
            let installed = SteamLibrary.games(in: bottle)
            let owned = SteamOwnedLibrary.games(in: bottle).map { ($0.appid, $0.name, $0.localCapsule) }
            await MainActor.run {
                guard self.steamBottle?.url == bottle.url else { self.reloadLibrary(); return }
                self.setLibrary(installed: installed, owned: owned, stamp: stamp)
            }
        }
    }

    private func setLibrary(installed list: [SteamGame], owned ownedList: [(Int, String, URL?)], stamp: [String: Date]) {
        libraryLoaded = true
        defer {
            let waiting = pendingLinks
            pendingLinks = []
            waiting.forEach(handle)
        }
        libraryStamp = stamp
        let installed = Dictionary(list.map { ($0.appid, $0) }) { a, _ in a }
        var owned = ownedList
        for game in installed.values where !owned.contains(where: { $0.0 == game.appid }) { owned.append((game.appid, game.name, nil)) }
        games = owned.map { appid, name, art in
            let entry = gameDB[appid]
            return LibraryGame(appid: appid, name: name, compat: Self.compat(entry), antiCheat: entry?.anticheat?.names.first,
                               kernelAntiCheat: entry?.status == "blocked-anticheat", installed: installed[appid], art: art,
                               renderer: entry?.renderer?.rawValue)
        }
        .sorted { ($0.compat == .notSupported ? 1 : 0, $0.name.lowercased()) < ($1.compat == .notSupported ? 1 : 0, $1.name.lowercased()) }
        syncMacApps()
    }

    func syncMacApps() {
        guard servicesStarted else { return }
        guard macAppsTask == nil else { macAppsAgain = true; return }
        let steam = steamExe.flatMap { FileManager.default.fileExists(atPath: $0.path) ? $0 : nil }
        let wanted = macAppEntries(defaults: AppDefaults.standard, steamExe: steam)
        let framed = IconFrame.isOn
        macAppsTask = Task.detached(priority: .utility) {
            let result = Result { try MacApps.sync(wanted: wanted, framed: framed, folder: MacApps.folder()) }
            await MainActor.run {
                if case .failure(let error) = result { self.appendLog("error: the apps in Applications were not updated: \(error.localizedDescription)") }
                self.macAppsTask = nil
                if self.macAppsAgain {
                    self.macAppsAgain = false
                    self.syncMacApps()
                }
            }
        }
    }

    func showMainWindow() {
        guard NSApp != nil else { openMainWindow?(); return }
        NSApp.setActivationPolicy(.regular)
        if let openMainWindow {
            openMainWindow()
        } else {
            NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true }?.makeKeyAndOrderFront(nil)
        }
        NSApp.activate()
    }

    func openFiles(_ urls: [URL]) {
        guard let file = urls.first(where: { $0.isFileURL && ["exe", "msi", "bat"].contains($0.pathExtension.lowercased()) }) else { return }
        pendingProgramFile = file
        addGameTab = 1
        addGameOpen = true
        showMainWindow()
    }

    func program(_ id: String) -> LibraryProgram? { programs.first { $0.id == id } }

    var listedPrograms: [LibraryProgram] {
        programs.filter { search.isEmpty || $0.name.localizedCaseInsensitiveContains(search) }
    }

    @discardableResult
    func addProgram(_ file: URL, to bottle: Bottle) -> Task<Void, Never>? {
        guard ProgramInstall.isInstaller(file) else {
            pinProgram(file, in: bottle)
            guard let running = run(file, in: bottle) else { return nil }
            return Task { _ = await running.value }
        }
        let driveC = bottle.driveC
        return Task {
            let before = await Task.detached(priority: .utility) { ProgramInstall.programs(in: driveC) }.value
            let prefix = bottle.url
            let running = Set(ProcessTable.processes(ofPrefix: prefix))
            guard await run(file, in: bottle)?.value == 0 else { return }
            await ProgramInstall.waitForInstaller(prefix: prefix, before: running)
            let after = await Task.detached(priority: .utility) { ProgramInstall.programs(in: driveC) }.value
            finishInstall(ProgramInstall.added(before: before, after: after), in: bottle)
        }
    }

    func finishInstall(_ added: [String], in bottle: Bottle) {
        if added.count == 1 {
            pinProgram(bottle.driveC.appending(path: added[0]), in: bottle)
        } else {
            programChoice = ProgramChoice(bottle: bottle.name, files: added)
        }
    }

    func pinProgram(_ file: URL, in bottle: Bottle) {
        do { try ProgramInstall.pin(file, in: bottle, paths: paths) } catch { report(error, title: T("bottle.save.failed")) }
        reloadBottles()
    }

    func pin(of program: LibraryProgram) -> (Bottle, Pin)? {
        guard let bottle = bottles.first(where: { $0.name == program.bottle }),
              let pin = bottle.settings.pins.first(where: { $0.id == program.pinID }) else { return nil }
        return (bottle, pin)
    }

    @discardableResult
    func launch(_ target: PlayLink.Target, request: String? = nil) -> Task<Void, Never>? {
        guard movingBottles.isEmpty else { return nil }
        let id = target.libraryID
        switch target {
        case .steam:
            return nil
        case .pin:
            guard let program = program(id), var (bottle, pin) = pin(of: program) else { return nil }
            if let game = upscalingGame(program) {
                bottle = (try? Bottle.load(bottle.url)) ?? bottle
                pin.environment = upscalingEnvironment(game, in: bottle).merging(pin.environment) { $1 }
            }
            let (startBottle, startPin) = (bottle, pin)
            return start(id: id, name: program.name, tracked: true, request: request) { [paths] in
                guard let engine = await self.engine(for: startBottle) else { throw TanninError.missing("engine \(startBottle.settings.engineID)") }
                return try await LibraryLaunch.pin(startPin, runner: WineRunner(paths: paths, engine: engine, bottle: startBottle)).exitStatus
            }
        case let .launcher(launcherID):
            let bottles = bottles
            return start(id: id, name: launcherID, tracked: false, request: request) { [paths] in
                let recipe = try? AppModel.recipe(launcherID, paths: paths)
                guard let (bottle, pin) = LibraryLaunch.launcherPin(launcherID, bottles: bottles, recipe: recipe),
                      let engine = await self.engine(for: bottle) else { throw TanninError.missing("\(launcherID) in a bottle") }
                return try await LibraryLaunch.pin(pin, runner: WineRunner(paths: paths, engine: engine, bottle: bottle)).exitStatus
            }
        case .epic, .gog, .battlenet:
            return start(id: id, name: id, tracked: true, request: request) { [paths] in
                guard let item = LibraryIndex.current(paths: paths, epic: { if case .epic = target { return true }; return false }())
                        .first(where: { $0.id == id }), item.installed,
                      let bottle = try? BottleStore(paths: paths).get(item.bottleName ?? ""),
                      let engine = await self.engine(for: bottle) else { throw TanninError.missing("\(id) installed in a bottle") }
                switch target {
                case let .epic(name): return try await LibraryLaunch.epic(name, bottle: bottle, engine: engine, paths: paths).exitStatus
                case let .gog(gogID): return try await LibraryLaunch.gog(gogID, bottle: bottle, engine: engine, paths: paths).exitStatus
                case let .battlenet(product): return try await LibraryLaunch.battleNet(product, bottle: bottle, engine: engine, paths: paths).exitStatus
                default: return 0
                }
            }
        }
    }

    private func start(id: String, name: String, tracked: Bool, request: String?, _ body: @escaping @Sendable () async throws -> Int32) -> Task<Void, Never> {
        if let request { activeRequests.insert(request) }
        if tracked {
            runningCounts[id, default: 0] += 1
            otherGamesRunning.insert(id)
            programStarts[id] = Date()
            if let game = program(id).flatMap(upscalingGame) { watchCalibration(game) }
        }
        writeRunningGames(force: true)
        return Task.detached {
            var status: Int32 = 1
            do {
                status = try await body()
            } catch {
                await MainActor.run { self.report(error, title: T("bottle.run.failed", name)) }
            }
            let ended = status
            await MainActor.run {
                self.outcomes[request ?? id] = RunningGames.Outcome(at: Date(), status: ended, request: request)
                if let request { self.activeRequests.remove(request) }
                if tracked {
                    self.runningCounts[id, default: 1] -= 1
                    if self.runningCounts[id] ?? 0 <= 0 {
                        self.runningCounts[id] = nil
                        self.otherGamesRunning.remove(id)
                        self.programStarts[id] = nil
                        if let game = self.program(id).flatMap(self.upscalingGame) { self.ended(game) }
                    }
                }
                self.writeRunningGames(force: true)
            }
        }
    }

    private func watchCalibration(_ game: MetalFXUpscaling.Game) {
        Task {
            while otherGamesRunning.contains(game.id) {
                collectUpscaling(game)
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    func stop(_ program: LibraryProgram) {
        guard let (bottle, pin) = pin(of: program) else { return }
        let exe = pin.executableURL(driveC: bottle.driveC).lastPathComponent
        let pids = ProcessTable.processes(ofPrefix: bottle.url).filter { pid in
            ProcessTable.commandLineAndEnvironment(of: pid)?.arguments.joined(separator: " ").localizedCaseInsensitiveContains(exe) == true
        }
        _ = ProcessTable.terminate(pids)
    }

    func handle(_ url: URL) {
        if !libraryLoaded, case .steam? = PlayLink.parse(url)?.target {
            pendingLinks.append(url)
            return
        }
        switch linkAction(url) {
        case .play(let appid):
            if let game = game(appid) { play(game, withFriends: false, request: PlayLink.requestID(in: url)) }
        case .showGame(let appid):
            page = .game(appid)
            showMainWindow()
        case .openSteam:
            openSteam()
        case .launch(let target):
            launch(target, request: PlayLink.requestID(in: url))
        case .showProgram(let id):
            page = .program(id)
            showMainWindow()
        case .showWindow:
            showMainWindow()
        case nil:
            appendLog("note: Tannin cannot open \(url.absoluteString)")
        }
    }

    static func compat(_ entry: GameDBEntry?) -> Compat {
        switch entry?.status {
        case nil: .untested
        case "blocked-anticheat": .notSupported
        case "blocked-publisher": .fails
        case "verified-local": .works
        default: .issues
        }
    }

    var showUnsupported: Bool { AppDefaults.standard.object(forKey: "showUnsupported") as? Bool ?? true }

    var listedGames: [LibraryGame] {
        games.filter { (showUnsupported || $0.compat != .notSupported) && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) }
    }

    var catalog: [GameDBEntry] { gameDB.byAppID.values.sorted { $0.title.lowercased() < $1.title.lowercased() } }

    func resumePage() -> SetupPage? {
        let stored = setupDefaults.string(forKey: Self.setupPageKey).flatMap(SetupPage.init(rawValue:))
        if stored == .engine { return .engine }
        guard engine != nil else { return stored == .checks ? .checks : .welcome }
        switch stored {
        case .signIn where steamBottle != nil: return .signIn
        case .steamInstalling, .steamFailed, .steamOffer: return stored
        case .signIn: return .steamOffer
        default: break
        }
        return steamBottle == nil && !setupDefaults.bool(forKey: Self.steamOfferDoneKey) ? .steamOffer : nil
    }

    func resumeSetup(at page: SetupPage) {
        setupPage = page
        showSetup = true
        switch page {
        case .signIn: steamTask = Task { await waitForSignIn() }
        case .engine:
            if let id = bundledManifest?.id, let intended = try? EngineStore(paths: paths).engine(id), intended.isComplete {
                checkEngineBlocked(intended)
                if enginePhase == .done {
                    markPending(intended.id, false)
                    engine = intended
                }
            } else {
                startEngineInstall()
            }
        case .steamInstalling: installSteam()
        case .steamFailed: steamFailedStep = (setupDefaults.object(forKey: Self.failedStepKey) as? Int).flatMap(SteamStep.init(rawValue:)) ?? .firstStart
        default: break
        }
    }

    func checkEngineBlocked(_ engine: InstalledEngine) {
        enginePhase = EngineUpgrade.blockedFile(in: engine).map { .blocked($0.lastPathComponent) } ?? .done
    }

    func continueAfterEngine() {
        setupPage = steamBottle == nil ? .steamOffer : .done
    }

    func runWindowsProgram() {
        addGameTab = 1
        addGameOpen = true
    }

    func entry(_ appid: Int) -> GameDBEntry? { gameDB[appid] }

    func game(_ appid: Int) -> LibraryGame? { games.first { $0.appid == appid } }

    func storeGame(_ appid: Int) -> LibraryGame? {
        guard let entry = gameDB[appid] else { return nil }
        return LibraryGame(appid: appid, name: entry.title, compat: Self.compat(entry), antiCheat: entry.anticheat?.names.first,
                           kernelAntiCheat: entry.status == "blocked-anticheat", installed: nil, art: nil, renderer: entry.renderer?.rawValue)
    }

    func openFromAddGame(_ appid: Int) {
        addGameOpen = false
        page = game(appid) == nil ? .storeGame(appid) : .game(appid)
    }

    func canPlay(_ game: LibraryGame) -> Bool {
        game.installed?.isFullyInstalled == true && game.compat != .notSupported
            && startingGame != game.appid && runningGames[game.appid] == nil
    }

    func needsSteamSignIn(_ appid: Int) -> Bool {
        engineBottleReady == appid && !(steamBottle(for: engineKind(for: appid)).map { SteamAccounts.hasAccount(bottleURL: $0.url) } ?? false)
    }

    @discardableResult
    func play(_ game: LibraryGame, withFriends: Bool, request: String? = nil) -> Task<Void, Never>? {
        let kind = engineKind(for: game.appid)
        guard steamBottle != nil, steamExe != nil else { return nil }
        guard let cached = steamBottle(for: kind) else {
            engineSetupAsk = game
            page = .game(game.appid)
            return nil
        }
        guard !movingBottles.contains(cached.name) else { return nil }
        let bottle = (try? Bottle.load(cached.url)) ?? cached
        guard let engine = engine(for: bottle) else { return nil }
        if bottle.name != Self.steamBottleName, !SteamAccounts.hasAccount(bottleURL: bottle.url) {
            engineBottleReady = game.appid
            return startSteamWindow(bottle)
        }
        guard !askToStopGame(outside: bottle) else { return nil }
        let others = otherSteamRunners(than: bottle)
        let vulkan = vulkanEnvironment(for: game.appid, engine: engine)
        if let request {
            finishSteamRequest(game.appid, status: 1)
            steamRequests[game.appid] = request
            activeRequests.insert(request)
            writeRunningGames(force: true)
        }
        startingGame = game.appid
        startingSince = Date()
        gameLogs[game.appid] = nil
        startTimes[game.appid] = Date()
        if crashedGame?.appid == game.appid { crashedGame = nil }
        if withFriends {
            friendsGames.insert(game.appid)
            steamOpenWaitPage = nil
        }
        let entry = gameDB[game.appid]
        let recipe = Self.gameRecipe(for: entry, paths: paths)
        let attempt = UUID()
        playAttempts[game.appid] = attempt
        launchFacts[game.appid] = nil
        let paths = paths
        let upscaling = upscalingEnvironment(.steam(game.appid), in: bottle)
        return Task.detached {
            do {
                for other in others where WineRunner.steamIsRunning(inPrefix: other.bottle.url) { try? await other.stopSteam() }
                let result = try await SteamPlay.launch(appid: game.appid, entry: entry, recipe: recipe, paths: paths, engine: engine,
                                           bottle: bottle, withFriends: withFriends, upscaling: upscaling, vulkan: vulkan,
                                           resolve: { id in try? AppModel.recipe(id, paths: paths) },
                                           onLog: { url in Task { @MainActor in self.logOpened(game.appid, url, attempt: attempt) } },
                                           log: { line in Task { @MainActor in self.appendLog(line) } })
                await MainActor.run {
                    if self.playAttempts[game.appid] == attempt { self.gameLogs[game.appid] = result.log }
                }
                if result.exitStatus != 0 {
                    await self.clearFailedLaunch(game.appid, crashed: true)
                }
            } catch {
                await MainActor.run {
                    var syncInUse = false
                    if case TanninError.syncModeInUse = error { syncInUse = true }
                    self.clearFailedLaunch(game.appid, crashed: !syncInUse)
                    if withFriends {
                        self.recordSteamFailure(error, on: .game(game.appid),
                                                runner: WineRunner(paths: paths, engine: engine, bottle: bottle))
                    } else {
                        self.appendLog("error: \(error)")
                    }
                }
            }
        }
    }

    func logOpened(_ appid: Int, _ log: URL, attempt: UUID) {
        guard playAttempts[appid] == attempt else { return }
        gameLogs[appid] = log
        launchFacts[appid] = AppModel.launchFacts(fromLog: log)
    }

    private func finishSteamRequest(_ appid: Int, status: Int32) {
        guard let request = steamRequests.removeValue(forKey: appid) else { return }
        activeRequests.remove(request)
        outcomes[request] = RunningGames.Outcome(at: Date(), status: status, request: request)
        writeRunningGames(force: true)
    }

    private func clearFailedLaunch(_ appid: Int, crashed: Bool) {
        guard startingGame == appid else { return }
        finishSteamRequest(appid, status: 1)
        launchFacts[appid] = nil
        startingGame = nil
        friendsGames.remove(appid)
        if crashed { crashedGame = CrashedGame(appid: appid, ranFor: 0) }
    }

    func stop(_ game: LibraryGame) {
        guard let bottle = gameBottle(game.appid), let folder = game.installed?.installdir else { return }
        stoppedGames.insert(game.appid)
        let pids = ProcessTable.processes(ofPrefix: bottle.url).filter { pid in
            ProcessTable.commandLineAndEnvironment(of: pid)?.arguments.joined(separator: " ").contains(folder) == true
        }
        _ = ProcessTable.terminate(pids)
        Task { await refreshProcesses() }
    }

    func createBottle(name: String, windows: WindowsVersion) async throws {
        guard let engine else { throw TanninError.missing("engine") }
        _ = try await BottleStore(paths: paths).create(name: name, engine: engine, windowsVersion: windows)
        reloadBottles()
    }

    func createBottleProblem(name: String, windows: WindowsVersion) async -> String? {
        do {
            try await createBottle(name: name, windows: windows)
            return nil
        } catch {
            appendLog("error: \(error)")
            return Self.problemText(error)
        }
    }

    nonisolated static func problemText(_ error: Error) -> String {
        let text: String
        switch error as? TanninError {
        case let .invalid(what)?, let .failed(what)?, let .syncModeInUse(what)?: text = what
        default: text = error.localizedDescription
        }
        return text.prefix(1).uppercased() + text.dropFirst()
    }

    func report(_ error: Error, title: String) {
        appendLog("error: \(error)")
        alert = AppAlert(title: title, message: Self.problemText(error))
    }

    func deleteBottle(_ bottle: Bottle) {
        do {
            _ = try BottleStore(paths: paths).delete(bottle.name)
        } catch {
            report(error, title: T("bottle.delete.failed"))
        }
        reloadBottles()
        if page == .bottle(bottle.name) { page = .bottles }
    }

    func saveSettings(of bottle: Bottle) {
        do { try bottle.save() } catch { report(error, title: T("bottle.save.failed")) }
        reloadBottles()
    }

    @discardableResult
    func run(_ file: URL, in bottle: Bottle) -> Task<Int32?, Never>? {
        guard !movingBottles.contains(bottle.name) else { return nil }
        guard let runner = runner(for: bottle) else {
            alert = AppAlert(title: T("bottle.run.failed", file.lastPathComponent), message: Self.problemText(TanninError.missing("engine \(bottle.settings.engineID)")))
            return nil
        }
        return Task.detached {
            do {
                let status = try await runner.start(file).exitStatus
                if status != 0 {
                    await MainActor.run {
                        self.alert = AppAlert(title: T("bottle.run.failed", file.lastPathComponent), message: T("bottle.run.exitCode", Int(status)))
                    }
                }
                return status
            } catch {
                await MainActor.run { self.report(error, title: T("bottle.run.failed", file.lastPathComponent)) }
                return nil
            }
        }
    }

    static func duration(_ seconds: TimeInterval) -> String {
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        formatter.allowedUnits = seconds >= 3600 ? [.hour, .minute] : [.minute, .second]
        return formatter.string(from: seconds) ?? ""
    }

    static func lastTestLine(_ entry: GameDBEntry?) -> String? {
        guard let day = entry?.lastVerified else { return nil }
        let parser = DateFormatter()
        parser.locale = Locale(identifier: "en_US_POSIX")
        parser.dateFormat = "yyyy-MM-dd"
        guard let date = parser.date(from: day) else { return nil }
        let shown = date.formatted(date: .abbreviated, time: .omitted)
        return entry?.verified?.chip.map { T("game.compat.lastTest.mac", shown, $0) } ?? T("game.compat.lastTest", shown)
    }

    static func graphicsLine(_ settings: BottleSettings) -> String {
        settings.rendererExplicit ? Renderer.displayName(settings.renderer) : T("bottle.graphics.auto")
    }

    static func bytes(_ count: Int64) -> String { ByteCountFormatter.string(fromByteCount: count, countStyle: .file) }

    func size(of bottle: Bottle) -> String { Self.bytes(EngineStore.diskBytes(of: bottle.url)) }

    func appendLog(_ line: String) {
        logText += line.hasSuffix("\n") ? line : line + "\n"
        if logText.count > 400_000 { logText = String(logText.suffix(300_000)) }
    }

    func openGameLog(_ appid: Int, title: String) {
        let bottle = gameBottle(appid)?.name ?? AppModel.steamBottleName
        if gameLogs[appid] == nil, startingGame != appid, let since = startTimes[appid] {
            let logs = (try? FileManager.default.contentsOfDirectory(at: paths.logs, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
            gameLogs[appid] = logs.filter { $0.lastPathComponent.contains("-\(bottle)-") && $0.modificationDate >= since.addingTimeInterval(-1) }
                .max { $0.modificationDate < $1.modificationDate }
        }
        logText = gameLogs[appid].flatMap { try? String(contentsOf: $0, encoding: .utf8) }.map { String($0.suffix(300_000)) } ?? ""
        logTitle = title
        logSubject = bottle
    }

    func openLog(_ subject: String, title: String? = nil) {
        let logs = (try? FileManager.default.contentsOfDirectory(at: paths.logs, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        if let newest = logs.filter({ $0.lastPathComponent.contains(subject) }).max(by: { $0.modificationDate < $1.modificationDate }),
           let text = try? String(contentsOf: newest, encoding: .utf8) {
            logText = String(text.suffix(300_000))
        } else {
            logText = ""
        }
        logTitle = title ?? subject
        logSubject = subject
    }

    @discardableResult
    func reportProblem(samplingLiveGames: Bool = true) -> Task<Void, Never> {
        let paths = paths
        return Task.detached(priority: .userInitiated) {
            let url = BugReport.url(version: Self.appVersion, paths: paths, samplingLiveGames: samplingLiveGames)
            await MainActor.run { self.openInBrowser(url) }
        }
    }

    nonisolated static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "source build"
    }

    func reportResult(_ program: LibraryProgram) {
        guard let bottle = bottles.first(where: { $0.name == program.bottle }) else { return }
        let pinRenderer = bottle.settings.pins.first { $0.id == program.pinID }?.renderer
        let used = engine(for: bottle).flatMap { try? bottle.effectiveRenderer(requested: pinRenderer, engine: $0).renderer } ?? pinRenderer ?? bottle.settings.renderer
        let url = PlayReport.url(title: program.name, appid: nil, renderer: used.rawValue,
                                 chip: Machine.chip(), macos: Machine.macOSVersion(), engine: bottle.settings.engineID,
                                 minutes: nil, version: Self.appVersion, settings: PlayReport.settingsSummary(bottle.settings))
        openInBrowser(url)
    }

    nonisolated static func launchFacts(fromLog log: URL) -> (renderer: String, engine: String)? {
        guard let handle = try? FileHandle(forReadingFrom: log), let data = try? handle.read(upToCount: 4096) else { return nil }
        try? handle.close()
        guard let first = String(decoding: data, as: UTF8.self).split(whereSeparator: \.isNewline).first, first.hasPrefix("# tannin ") else { return nil }
        let parts = first.split(separator: " ")
        guard parts.count > 2, let renderer = parts.first(where: { $0.hasPrefix("renderer=") }) else { return nil }
        return (String(renderer.dropFirst("renderer=".count)), String(parts[2]))
    }

    func recordLaunchFacts(_ appid: Int, renderer: String, engine: String) {
        launchFacts[appid] = (renderer, engine)
    }

    func playRenderer(_ appid: Int, in bottle: Bottle) -> String {
        let wanted = bottle.settings.rendererExplicit ? nil : gameDB[appid]?.effectiveRenderer()
        if let wanted, let engine = engine(for: bottle), wanted.unavailableReason(in: engine) == nil { return wanted.rawValue }
        return bottle.settings.renderer.rawValue
    }

    func reportResult(_ game: LibraryGame) {
        let bottle = steamBottle(for: engineKind(for: game.appid)) ?? steamBottle
        let settings = bottle?.settings
        let session = SessionWatch.last(appid: game.appid, in: paths.logs)
        let minutes = session.map { max(1, $0.seconds / 60) }
        var summary = settings.map { PlayReport.settingsSummary($0) }
        if showsVulkanChoice(game.appid), let driver = vulkanDriver(for: game.appid) {
            summary = (summary.map { $0 + "\n" } ?? "") + "Vulkan driver \(driver.displayName)"
        }
        let url = PlayReport.url(title: game.name, appid: game.appid,
                                 renderer: session?.renderer ?? bottle.map { playRenderer(game.appid, in: $0) } ?? game.renderer,
                                 chip: Machine.chip(), macos: Machine.macOSVersion(), engine: session?.engine ?? settings?.engineID ?? "",
                                 minutes: minutes, version: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                                 settings: summary)
        openInBrowser(url)
    }
}

enum LinkAction: Equatable {
    case play(Int), showGame(Int), openSteam
    case launch(PlayLink.Target), showProgram(String), showWindow
}

extension AppModel {
    var menuBarInstalled: [LibraryGame] {
        games.filter { $0.installed?.isFullyInstalled == true && $0.compat != .notSupported }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }

    var menuBarRecent: [LibraryGame] {
        Array(menuBarInstalled.filter { $0.installed?.lastPlayed != nil }
            .sorted { ($0.installed?.lastPlayed ?? .distantPast) > ($1.installed?.lastPlayed ?? .distantPast) }
            .prefix(3))
    }

    func linkAction(_ url: URL) -> LinkAction? {
        guard let request = PlayLink.parse(url) else { return nil }
        switch request.target {
        case .steam(let appid):
            guard let game = game(appid) else { return nil }
            let trusted = request.token == PlayLink.token(in: paths)
            return trusted && menuBarInstalled.contains(game) ? .play(appid) : .showGame(appid)
        case .launcher(let id) where id == "steam":
            return .openSteam
        case .pin:
            guard program(request.target.libraryID) != nil else { return nil }
            return request.token == PlayLink.token(in: paths) ? .launch(request.target) : .showProgram(request.target.libraryID)
        case .epic, .gog, .battlenet, .launcher:
            return request.token == PlayLink.token(in: paths) ? .launch(request.target) : .showWindow
        }
    }

    func macAppEntries(defaults: UserDefaults, steamExe: URL?) -> [MacApps.Entry] {
        let on = AppSettings.macAppsShown(defaults)
        let overrides = AppSettings.macAppOverrides(defaults)
        let token = PlayLink.token(in: paths)
        var entries: [MacApps.Entry] = []
        let steam = PlayLink.Target.launcher(id: "steam")
        if let steamExe, MacApps.shown(steam.libraryID, defaultOn: on, overrides: overrides) {
            entries.append(MacApps.Entry(libraryID: steam.libraryID, title: T("sidebar.steam"), link: PlayLink.url(for: steam, token: token),
                                         program: steamExe, cover: nil))
        }
        for game in menuBarInstalled.sorted(by: { $0.appid < $1.appid }) {
            let target = PlayLink.Target.steam(appid: game.appid)
            guard MacApps.shown(target.libraryID, defaultOn: on, overrides: overrides) else { continue }
            entries.append(MacApps.Entry(libraryID: target.libraryID, title: game.name, link: PlayLink.url(for: target, token: token),
                                         program: game.installed?.installFolder, cover: game.art ?? cachedCover(game.appid)))
        }
        return entries
    }

    private func cachedCover(_ appid: Int) -> URL? {
        let file = SteamCoverArt(paths: paths).cachedFile(appid: appid)
        return FileManager.default.fileExists(atPath: file.path) ? file : nil
    }

    func macAppShown(_ libraryID: String, defaults: UserDefaults = AppDefaults.standard) -> Bool {
        MacApps.shown(libraryID, defaultOn: AppSettings.macAppsShown(defaults), overrides: AppSettings.macAppOverrides(defaults))
    }

    static func usesRetinaPixels(_ settings: BottleSettings?, backingScale: Double) -> Bool {
        settings.map { WineRunner.displayRegistry(for: $0, backingScale: backingScale).retinaMode == "y" } ?? (backingScale > 1)
    }

    func connectedScreens(for bottle: Bottle?) -> [GameScreen] {
        let retina = Self.usesRetinaPixels(bottle?.settings, backingScale: Double(NSScreen.screens.first?.backingScaleFactor ?? 1))
        return NSScreen.screens.map { screen in
            let points = retina ? 2.0 : 1.0
            return GameScreen(size: PixelSize(Int(screen.frame.width * points), Int(screen.frame.height * points)),
                              refreshRate: screen.maximumFramesPerSecond,
                              most: screen.backingScaleFactor < points ? .half : .full)
        }
    }

    func upscalingGame(_ program: LibraryProgram) -> MetalFXUpscaling.Game? {
        pin(of: program).flatMap { bottle, pin in
            .program(id: program.id, pin: pin.id, file: pin.executableURL(driveC: bottle.driveC).lastPathComponent)
        }
    }

    private func appid(of game: MetalFXUpscaling.Game) -> Int? {
        game.id.hasPrefix("steam:") ? Int(game.id.dropFirst("steam:".count)) : nil
    }

    func upscalingBottle(_ game: MetalFXUpscaling.Game) -> Bottle? {
        if let appid = appid(of: game) { return gameBottle(appid) }
        return program(game.id).flatMap { pin(of: $0)?.0 }
    }

    func isRunning(_ game: MetalFXUpscaling.Game) -> Bool {
        appid(of: game).map { runningGames[$0] != nil } ?? otherGamesRunning.contains(game.id)
    }

    func isStarting(_ game: MetalFXUpscaling.Game) -> Bool { appid(of: game).map { startingGame == $0 } ?? false }

    func runningSince(_ game: MetalFXUpscaling.Game) -> Date? {
        appid(of: game).flatMap { runningGames[$0] } ?? programStarts[game.id]
    }

    private func playForUpscaling(_ game: MetalFXUpscaling.Game) {
        if let appid = appid(of: game) {
            if let entry = self.game(appid) { _ = play(entry, withFriends: false) }
        } else if let program = program(game.id) {
            launch(.pin(bottle: program.bottle, id: program.pinID))
        }
    }

    private func stopForUpscaling(_ game: MetalFXUpscaling.Game) {
        if let appid = appid(of: game) {
            if let entry = self.game(appid) { stop(entry) }
        } else if let program = program(game.id) {
            stop(program)
        }
    }

    func gameScreen(_ game: MetalFXUpscaling.Game, defaults: UserDefaults = AppDefaults.standard) -> GameScreen? {
        MetalFXUpscaling.gameScreen(game.id, connected: connectedScreens(for: upscalingBottle(game)), defaults: defaults)
    }

    func upscalingSetting(_ game: MetalFXUpscaling.Game, byHand: Bool = true, defaults: UserDefaults = AppDefaults.standard) -> MetalFXUpscaling.Setting? {
        gameScreen(game, defaults: defaults).map { MetalFXUpscaling.setting(game.id, screen: $0, defaults: defaults, byHand: byHand) }
    }

    func upscalingContext(_ game: MetalFXUpscaling.Game) -> MetalFXUpscaling.Context {
        .init(engine: upscalingBottle(game)?.settings.engineID ?? "", gpu: MTLCreateSystemDefaultDevice()?.name ?? "")
    }

    func collectUpscaling(_ game: MetalFXUpscaling.Game, defaults: UserDefaults = AppDefaults.standard) {
        guard let bottle = upscalingBottle(game) else { return }
        let found = MetalFXUpscaling.collect(game, bottle: bottle.url, screens: connectedScreens(for: bottle), defaults: defaults)
        guard found != .none else { return }
        upscalingRevision += 1
        if isRunning(game) { NSApplication.shared.requestUserAttention(.informationalRequest) }
    }

    func collectUpscaling(_ appid: Int, defaults: UserDefaults = AppDefaults.standard) { collectUpscaling(.steam(appid), defaults: defaults) }

    func upscalingEnvironment(_ game: MetalFXUpscaling.Game, in bottle: Bottle, defaults: UserDefaults = AppDefaults.standard) -> [String: String] {
        collectUpscaling(game, defaults: defaults)
        if MetalFXUpscaling.isCalibrating(game.id, defaults: defaults) { MetalFXUpscaling.clear(game, bottle: bottle.url) }
        guard appid(of: game) == nil else { return steamEnvironment(for: bottle, defaults: defaults) }
        return upscalingApplies(game) ? startEnvironment([game], for: bottle, defaults: defaults) : [:]
    }

    private func startEnvironment(_ games: [MetalFXUpscaling.Game], for bottle: Bottle, defaults: UserDefaults) -> [String: String] {
        let env = MetalFXUpscaling.environment(games, connected: connectedScreens(for: bottle), defaults: defaults, supported: upscalingSupported)
        for game in games where (env[MetalFXUpscaling.compatdbVariable] ?? "").contains("\\\(game.folder)") {
            try? FileManager.default.createDirectory(at: MetalFXUpscaling.folder(bottle: bottle.url, game: game), withIntermediateDirectories: true)
        }
        return env
    }

    func steamEnvironment(for bottle: Bottle, defaults: UserDefaults = AppDefaults.standard) -> [String: String] {
        guard steamBottles.contains(where: { $0.name == bottle.name }), engine(for: bottle) != nil else { return [:] }
        let installed = games.isEmpty ? SteamLibrary.games(in: steamBottle ?? bottle).map(\.appid) : games.filter { $0.installed != nil }.map(\.appid)
        let found = installed.filter { gameBottle($0)?.name == bottle.name }.map { MetalFXUpscaling.Game.steam($0) }
        let earlier = found.filter { upscalingApplies($0, engine: MetalFXUpscaling.engineUpscalesTheEarlierWay) }
        guard earlier.isEmpty else {
            return MetalFXUpscaling.earlierEnvironment(earlier, connected: connectedScreens(for: bottle), defaults: defaults, supported: upscalingSupported,
                                                       logicalMode: WineRunner.appliedScale(bottle.settings).retinaMode == "y")
        }
        return startEnvironment(found.filter { upscalingApplies($0) }, for: bottle, defaults: defaults)
    }

    func gameMeasured(_ game: MetalFXUpscaling.Game) -> Bool? { appid(of: game).flatMap { measuredGames[$0] } }

    private func checkMeasuredGames(_ running: [Int: Date]) {
        var found: [Int: Bool] = [:]
        for appid in running.keys where MetalFXUpscaling.isCalibrating(MetalFXUpscaling.Game.steam(appid).id, defaults: AppDefaults.standard) {
            guard let folder = game(appid)?.installed?.installdir, let bottle = gameBottle(appid) else { continue }
            let environments = ProcessTable.processes(ofPrefix: bottle.url).compactMap { ProcessTable.commandLineAndEnvironment(of: $0) }
                .filter { $0.arguments.joined(separator: " ").contains(folder) }
            guard !environments.isEmpty else { continue }
            found[appid] = environments.contains { MetalFXUpscaling.measures(.steam(appid), environment: $0.environment) }
        }
        measuredGames = found
    }

    @discardableResult
    func restartSteamForCalibration() -> Task<Void, Never>? {
        guard let bottle = runningSteam ?? steamBottle, steamRunning, startingGame == nil, !movingBottles.contains(bottle.name),
              let runner = runner(for: bottle), !runner.steamGameIsRunning() else { return nil }
        let wanted = steamEnvironment(for: bottle)
        guard !MetalFXUpscaling.calibrating(defaults: AppDefaults.standard).isEmpty, !wanted.isEmpty, let live = runner.runningSteamEnvironment(), wanted.contains(where: { live[$0.key] != $0.value }) else { return nil }
        let key = wanted.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: "\n")
        guard !calibrationRestarts.contains(key) else { return nil }
        calibrationRestarts.insert(key)
        appendLog("note: restarting Steam so the game being calibrated is measured")
        let restart = Task {
            try? await Task.detached { try await runner.stopSteam() }.value
            await refreshProcesses()
            if steamRunning { calibrationRestarts.remove(key) }
            guard startingGame == nil, !steamRunning else { return }
            await startSteamWindow(bottle)?.value
        }
        calibrationRestart = restart
        return restart
    }

    func upscalingApplies(_ game: MetalFXUpscaling.Game, engine supports: (URL) -> Bool = MetalFXUpscaling.engineSupports) -> Bool {
        guard upscalingSupported, let bottle = upscalingBottle(game) else { return false }
        let appid = appid(of: game)
        guard let engine = appid.map({ gameEngine(for: $0) }) ?? engine(for: bottle),
              supports(engine.engineDir) else { return false }
        if let renderer = program(game.id).flatMap({ pin(of: $0)?.1.renderer }) { return renderer == .dxmt }
        return MetalFXUpscaling.applies(entry: appid.flatMap { gameDB[$0] }, settings: bottle.settings)
    }

    func upscalingOn(_ game: MetalFXUpscaling.Game, defaults: UserDefaults = AppDefaults.standard) -> Bool {
        upscalingSupported && upscalingSetting(game, defaults: defaults)?.upscales == true
    }

    func setUpscaling(_ game: MetalFXUpscaling.Game, on: Bool, defaults: UserDefaults = AppDefaults.standard) {
        guard let screen = gameScreen(game, defaults: defaults) else { return }
        if on, MetalFXUpscaling.calibration(game.id, screen: screen, defaults: defaults)?.gamesOwnSize != nil {
            return setUpscalingScale(game, nil, screen: screen, defaults: defaults)
        }
        let automatic = upscalingSetting(game, byHand: false, defaults: defaults)
        let scale = !on ? screen.most : automatic.flatMap { $0.scale < screen.most ? $0.scale : nil } ?? Self.upscaledScale(screen, defaults: defaults)
        setUpscalingScale(game, scale == automatic?.scale ? nil : scale, screen: screen, defaults: defaults)
    }

    static func upscaledScale(_ screen: GameScreen, defaults: UserDefaults) -> RenderScale {
        [MetalFXUpscaling.macSetting(screen, defaults: defaults, byHand: false), MetalFXUpscaling.tanninDefault(screen)]
            .first { $0.scale < screen.most }?.scale ?? screen.steps[2]
    }

    func setUpscalingScale(_ game: MetalFXUpscaling.Game, _ scale: RenderScale?, screen: GameScreen, defaults: UserDefaults = AppDefaults.standard) {
        MetalFXUpscaling.setByHand(game.id, scale?.over(screen.most), defaults: defaults)
        upscalingRevision += 1
    }

    func setUpscalingToDefault(_ game: MetalFXUpscaling.Game, defaults: UserDefaults = AppDefaults.standard) {
        MetalFXUpscaling.setToDefault(game.id, defaults: defaults)
        upscalingRevision += 1
    }

    func calibrateUpscaling(_ game: MetalFXUpscaling.Game, defaults: UserDefaults = AppDefaults.standard) {
        guard let screen = gameScreen(game, defaults: defaults) else { return }
        MetalFXUpscaling.startCalibration(game.id, screen: screen, context: upscalingContext(game), defaults: defaults)
        upscalingRevision += 1
        playForUpscaling(game)
    }

    func continueCalibration(_ game: MetalFXUpscaling.Game) {
        guard isRunning(game) else { return playForUpscaling(game) }
        restartingForStep = game.id
        stopForUpscaling(game)
    }

    func stopCalibratingUpscaling(_ game: MetalFXUpscaling.Game, defaults: UserDefaults = AppDefaults.standard) {
        if let bottle = upscalingBottle(game) { MetalFXUpscaling.requestStop(game, bottle: bottle.url) }
        MetalFXUpscaling.stopCalibration(game.id, defaults: defaults)
        MetalFXUpscaling.close(game.id, defaults: defaults)
        if restartingForStep == game.id { restartingForStep = nil }
        if let appid = appid(of: game), isRunning(game) || isStarting(game) { calibrationStops.insert(appid) }
        upscalingRevision += 1
    }

    private func ended(_ game: MetalFXUpscaling.Game) {
        collectUpscaling(game)
        MetalFXUpscaling.close(game.id, defaults: AppDefaults.standard)
        upscalingRevision += 1
        guard restartingForStep == game.id else { return }
        restartingForStep = nil
        playForUpscaling(game)
    }

    func macScreen() -> GameScreen? { connectedScreens(for: nil).first }

    func setUpscalingDefault(on: Bool, screen: GameScreen, defaults: UserDefaults = AppDefaults.standard) {
        let automatic = MetalFXUpscaling.macSetting(screen, defaults: defaults, byHand: false).scale
        let scale = !on ? screen.most : automatic < screen.most ? automatic : Self.upscaledScale(screen, defaults: defaults)
        setUpscalingDefault(scale == automatic ? nil : scale, screen: screen, defaults: defaults)
    }

    func setUpscalingDefault(_ scale: RenderScale?, screen: GameScreen, asDefault: Bool = false, defaults: UserDefaults = AppDefaults.standard) {
        if asDefault { MetalFXUpscaling.setDefaultToTannins(defaults: defaults) }
        else { MetalFXUpscaling.setDefaultByHand(scale?.over(screen.most), defaults: defaults) }
        upscalingRevision += 1
    }

    func calibrateMac(defaults: UserDefaults = AppDefaults.standard) {
        guard upscalingSupported, macCalibrationStep == nil, let screen = macScreen() else { return }
        let before = MetalFXUpscaling.macSetting(screen, defaults: defaults)
        let games = MetalFXUpscaling.gameChoices(screen, gpu: MTLCreateSystemDefaultDevice()?.name ?? "", defaults: defaults)
        macCalibrationStep = 0
        Task.detached(priority: .userInitiated) {
            let result = MacLoad.calibrate(screen: screen, games: games, before: before) { step in
                Task { @MainActor in if self.macCalibrationStep != nil { self.macCalibrationStep = step } }
            }
            await MainActor.run {
                if let result { MetalFXUpscaling.save(result, defaults: defaults) }
                self.macCalibrationStep = nil
                self.upscalingRevision += 1
            }
        }
    }

    func setMacApp(_ libraryID: String, shown: Bool, defaults: UserDefaults = AppDefaults.standard) {
        var overrides = AppSettings.macAppOverrides(defaults)
        overrides[libraryID] = shown
        defaults.set(overrides, forKey: AppSettings.macAppOverridesKey)
        macAppsRevision += 1
        syncMacApps()
    }
}

private extension URL {
    var modificationDate: Date { (try? resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast }
}

final class SteamStartEnd: @unchecked Sendable {
    private let lock = NSLock()
    private var ended = false
    private var failure: Error?
    var done: Bool { lock.withLock { ended } }
    var error: Error? { lock.withLock { failure } }
    func set(_ error: Error?) { lock.withLock { ended = true; failure = error } }
}
