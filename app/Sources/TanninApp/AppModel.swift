import AppKit
import Metal
import Foundation
import Observation
import TanninKit

enum Page: Hashable {
    case games, installed, steam, bottles
    case game(Int)
    case storeGame(Int)
    case bottle(String)
}

enum SetupPage: Equatable {
    case welcome, checks, engine, steamOffer, steamInstalling, steamFailed, signIn, done
}

enum EngineUpdate: Equatable {
    case available
    case installing(Double)
}

enum EnginePhase: Equatable {
    case downloading, paused, verifying, unpacking, done
    case network, disk, checksum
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
    var setupPage: SetupPage = .welcome

    var engine: InstalledEngine?
    var enginePhase: EnginePhase = .downloading
    var engineBytes: (done: Int64, total: Int64) = (0, 0)
    var engineStarted = Date()
    private var engineTask: Task<Void, Never>?

    var steamStep: SteamStep = .bottle
    var steamFailedStep: SteamStep?
    var steamDownloadDamaged = false
    var steamStarted: Date?
    var steamRestarted = false
    private(set) var steamOpenWaitPage: Page?
    var steamPollInterval: Duration = .seconds(3)
    var steamFirstStartLimit: TimeInterval = 45 * 60
    private var steamTask: Task<Void, Never>?

    var bottles: [Bottle] = []
    var steamRunning = false
    var steamSignedIn = false
    var macSteamOpen = false
    var games: [LibraryGame] = []
    var runningGames: [Int: Date] = [:]
    var otherGamesRunning: Set<String> = [] {
        didSet { writeRunningGames() }
    }
    private var lastWrittenRunning: [String]?
    private(set) var friendsGames: Set<Int> = []
    var startingGame: Int?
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

    private var gameDB = GameDB(directories: [])
    var bundledManifestURL: URL? = AppModel.engineManifestURL()
    var engineUpdate: EngineUpdate?
    var settingsDefaults: UserDefaults = AppSettings.defaults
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
    private(set) var measuringMac = false
    let upscalingSupported = MetalFXUpscaling.supported

    init(paths: TanninPaths = TanninPaths(), startServices: Bool = true) {
        self.paths = paths
        self.servicesStarted = startServices
        guard startServices else { return }
        gameDB = GameDB(directories: Self.gameDirectories())
        chooseEngine()
        reloadBottles()
        checkEngineUpdate()
        if engine == nil {
            setupPage = .welcome
            showSetup = true
        } else if steamBottle == nil && !UserDefaults.standard.bool(forKey: "steamOfferDone") {
            setupPage = .steamOffer
            showSetup = true
        }
        poll = Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            Task { @MainActor in await self?.tick() }
        }
        Task { await refreshProcesses() }
        reloadLibrary()
        IconFrame.apply()
        let defaults = AppSettings.defaults
        Task {
            await moveBottlesToEngine()
            let steamInstalled = steamExe.map { FileManager.default.fileExists(atPath: $0.path) } ?? false
            if AppSettings.startsSteam(enabled: defaults.object(forKey: AppSettings.startSteamKey) as? Bool ?? true,
                                       steamInstalled: steamInstalled, steamRunning: steamRunning, setupOpen: showSetup) {
                startSteamWindow()
            }
        }
        updateGameListIfDue()
        pruneLogs()
        if MetalFXUpscaling.macMeasurement(defaults: .standard) == nil { measureMac() }
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.writeRunningGames(quitting: true)
                self?.quitSteamIfAsked()
            }
        }
        AcceptanceDriver.start(self)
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
        await refreshProcesses()
        updateGameListIfDue()
        if let engine, !EngineUpgrade.movable(bottles, to: engine.id).isEmpty {
            await moveBottlesToEngine()
        }
    }

    func quitSteamIfAsked() {
        guard AppSettings.quitsSteam(enabled: AppSettings.defaults.bool(forKey: AppSettings.quitSteamKey), steamRunning: steamRunning),
              let bottle = steamBottle, let runner = runner(for: bottle) else { return }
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
        let complete = ((try? EngineStore(paths: paths).installedEngines()) ?? []).filter(\.isComplete)
        engine = EngineStore.defaultEngine(installed: complete, bundledID: bundledManifest?.id)
    }

    var bundledManifest: EngineManifest? { bundledManifestURL.flatMap { try? EngineManifest.load(from: $0) } }

    func checkEngineUpdate() {
        guard engineUpdate == nil, let current = engine, let bundled = bundledManifest,
              EngineUpgrade.isNewer(bundled.id, than: current.id) else { return }
        engineUpdate = .available
    }

    @discardableResult
    func installEngineUpdate() -> Task<Void, Never>? {
        guard engineUpdate == .available, let manifest = bundledManifest else { return nil }
        engineUpdate = .installing(0)
        let paths = paths
        return Task {
            do {
                _ = try await EngineStore(paths: paths).install(manifest) { _, done, total in
                    Task { @MainActor in
                        if let total, total > 0 { self.engineUpdate = .installing(Double(done) / Double(total)) }
                    }
                }
                engineUpdate = nil
                chooseEngine()
                await moveBottlesToEngine()
            } catch {
                engineUpdate = .available
                appendLog("error: the new engine was not installed: \(error.localizedDescription)")
            }
        }
    }

    func moveBottlesToEngine() async {
        guard let engine else { return }
        reloadBottles()
        for bottle in EngineUpgrade.movable(bottles, to: engine.id) {
            let isSteam = bottle.name == Self.steamBottleName
            if isSteam ? !runningGames.isEmpty || startingGame != nil : ProcessTable.liveServer(forPrefix: bottle.url) != nil {
                continue
            }
            let steamWasRunning = isSteam && steamRunning
            if steamWasRunning, let runner = runner(for: bottle) { try? await runner.stopSteam() }
            do {
                _ = try EngineUpgrade.move(bottle, to: engine.id, paths: paths)
                appendLog("note: moved the bottle \(bottle.name) from \(bottle.settings.engineID) to \(engine.id)")
            } catch {
                appendLog("error: the bottle \(bottle.name) stays on \(bottle.settings.engineID): \(error.localizedDescription)")
            }
            reloadBottles()
            if steamWasRunning { startSteamWindow() }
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
    }

    func runner(for bottle: Bottle) -> WineRunner? {
        guard let engine = engine(for: bottle) else { return nil }
        return WineRunner(paths: paths, engine: engine, bottle: bottle)
    }

    func engine(for bottle: Bottle) -> InstalledEngine? {
        (try? EngineStore(paths: paths).engine(bottle.settings.engineID)) ?? engine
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
                guard let url = Self.engineManifestURL() else { throw TanninError.missing("engine-manifest.json") }
                let manifest = try EngineManifest.load(from: url)
                if manifest.components.values.allSatisfy({ $0.url.isFileURL }) { enginePhase = .verifying }
                let installed = try await EngineStore(paths: paths).install(manifest) { _, done, total in
                    Task { @MainActor in
                        self.engineBytes = (done, total ?? 0)
                        if let total, total > 0, done >= total { self.enginePhase = .unpacking }
                    }
                }
                engine = installed
                enginePhase = .done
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
        UserDefaults.standard.set(true, forKey: "steamOfferDone")
        setupPage = .done
    }

    func installSteam() {
        UserDefaults.standard.set(true, forKey: "steamOfferDone")
        setupPage = .steamInstalling
        steamFailedStep = nil
        steamDownloadDamaged = false
        steamRestarted = false
        steamStarted = nil
        steamTask?.cancel()
        steamTask = Task { await runSteamInstall() }
    }

    private func runSteamInstall() async {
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
            while !Task.isCancelled {
                try await Task.sleep(for: .seconds(3))
                await refreshProcesses()
                if steamSignedIn { setupPage = .done; reloadLibrary(); break }
            }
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
        Task.detached {
            do {
                let result = try await runner.startResumingKnownSteamCrash(pin: pin) { line in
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
                                  startEnded: ended.done, running: running) {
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

    nonisolated static func steamWait(started: Date, now: Date, limit: TimeInterval, ready: Bool, startEnded: Bool, running: Bool) -> SteamWait {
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
        guard let bottle = bottle ?? steamBottle, let runner = runner(for: bottle),
              let pin = bottle.settings.pins.first(where: { $0.path.lowercased().hasSuffix("steam.exe") }) else { return nil }
        return Task.detached {
            do {
                let result = try await runner.startResumingKnownSteamCrash(pin: pin) { line in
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

    func stopSteam() {
        guard let bottle = steamBottle, let runner = runner(for: bottle) else { return }
        Task.detached {
            try? await runner.stopSteam()
            await self.refreshProcesses()
        }
    }

    func repairSteam() {
        stopSteam()
        showSetup = true
        installSteam()
    }

    var steamExe: URL? { steamRoot?.appending(path: "steam.exe") }

    func openStorePage(_ appid: Int) {
        if steamExe.map({ FileManager.default.fileExists(atPath: $0.path) }) == true, steamURL("steam://store/\(appid)") != nil { return }
        openInBrowser(URL(string: "https://store.steampowered.com/app/\(appid)")!)
    }

    @discardableResult
    func steamURL(_ url: String) -> Task<Void, Never>? {
        guard let bottle = steamBottle, let runner = runner(for: bottle), let exe = steamExe else { return nil }
        let page = page
        steamOpenWaitPage = nil
        return Task.detached {
            do {
                try await runner.start(exe, arguments: [url])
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
        macSteamOpen = !NSRunningApplication.runningApplications(withBundleIdentifier: MacSteam.bundleID).isEmpty
        guard let bottle = steamBottle else {
            steamRunning = false
            steamSignedIn = false
            friendsGames.removeAll()
            steamOpenWaitPage = nil
            runningGames = [:]
            writeRunningGames()
            return
        }
        let prefix = bottle.url
        let (running, signedIn, lines) = await Task.detached(priority: .utility) {
            (WineRunner.steamIsRunning(inPrefix: prefix), SteamAccounts.signedIn(bottleURL: prefix) != nil, Self.commandLines(ofPrefix: prefix))
        }.value
        guard steamBottle?.url == prefix else { return }
        steamRunning = running
        steamSignedIn = signedIn
        var now: [Int: Date] = [:]
        for game in games {
            guard let folder = game.installed?.installdir, !folder.isEmpty else { continue }
            if lines.contains(where: { $0.contains("common\\\(folder)\\") || $0.contains("common/\(folder)/") }) {
                now[game.appid] = runningGames[game.appid] ?? Date()
            }
        }
        if let starting = startingGame, now[starting] != nil { startingGame = nil }
        for appid in Set(runningGames.keys).subtracting(now.keys) { collectUpscaling(appid) }
        for appid in now.keys where MetalFXUpscaling.isCalibrating(PlayLink.Target.steam(appid: appid).libraryID, defaults: .standard) {
            collectUpscaling(appid, removeStatus: false)
        }
        let finishedFriendsGames = friendsGames.intersection(runningGames.keys).subtracting(now.keys)
        friendsGames.subtract(finishedFriendsGames)
        runningGames = now
        writeRunningGames()
        if steamOpenWaitPage != nil, runner(for: bottle)?.steamGameIsRunning() != true {
            steamOpenWaitPage = nil
        }
        if !finishedFriendsGames.isEmpty, now.isEmpty, startingGame == nil {
            restoreSteamWindow(in: bottle)
        }
    }

    func writeRunningGames(quitting: Bool = false) {
        let ids = quitting ? [] : runningGames.keys.sorted().map { PlayLink.Target.steam(appid: $0).libraryID } + otherGamesRunning.sorted()
        guard quitting || ids != lastWrittenRunning else { return }
        lastWrittenRunning = ids
        RunningGames.write(ids, paths: paths)
    }

    private func restoreSteamWindow(in bottle: Bottle) {
        guard let runner = runner(for: bottle),
              let pin = bottle.settings.pins.first(where: { $0.path.lowercased().hasSuffix("steam.exe") }) else { return }
        Task {
            guard !runner.steamGameIsRunning(), startingGame == nil else { return }
            do {
                let sync = runner.launcherSync(for: pin.launchURL(driveC: bottle.driveC))
                let environment = pin.environment.merging(sync?.environment ?? [:]) { $1 }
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
        guard let bottle = steamBottle else { games = []; return }
        let installed = Dictionary(SteamLibrary.games(in: bottle).map { ($0.appid, $0) }) { a, _ in a }
        var owned = SteamOwnedLibrary.games(in: bottle).map { ($0.appid, $0.name, $0.localCapsule) }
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
        let wanted = macAppEntries(defaults: .standard, steamExe: steam)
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
        NSApp.setActivationPolicy(.regular)
        if let openMainWindow {
            openMainWindow()
        } else {
            NSApp.windows.first { $0.identifier?.rawValue.hasPrefix("main") == true }?.makeKeyAndOrderFront(nil)
        }
        NSApp.activate()
    }

    func handle(_ url: URL) {
        switch linkAction(url) {
        case .play(let appid):
            if let game = game(appid) { play(game, withFriends: false) }
        case .showGame(let appid):
            page = .game(appid)
            showMainWindow()
        case .openSteam:
            openSteam()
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

    var showUnsupported: Bool { UserDefaults.standard.object(forKey: "showUnsupported") as? Bool ?? true }

    var listedGames: [LibraryGame] {
        games.filter { (showUnsupported || $0.compat != .notSupported) && (search.isEmpty || $0.name.localizedCaseInsensitiveContains(search)) }
    }

    var catalog: [GameDBEntry] { gameDB.byAppID.values.sorted { $0.title.lowercased() < $1.title.lowercased() } }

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

    @discardableResult
    func play(_ game: LibraryGame, withFriends: Bool) -> Task<Void, Never>? {
        guard let cached = steamBottle, steamExe != nil else { return nil }
        let bottle = (try? Bottle.load(cached.url)) ?? cached
        guard let engine = engine(for: bottle) else { return nil }
        startingGame = game.appid
        if withFriends {
            friendsGames.insert(game.appid)
            steamOpenWaitPage = nil
        }
        let entry = gameDB[game.appid]
        let recipe = Self.gameRecipe(for: entry, paths: paths)
        let paths = paths
        let upscaling = upscalingEnvironment(game, in: bottle, withFriends: withFriends)
        return Task.detached {
            do {
                let result = try await SteamPlay.launch(appid: game.appid, entry: entry, recipe: recipe, paths: paths, engine: engine,
                                           bottle: bottle, withFriends: withFriends, upscaling: upscaling,
                                           resolve: { id in try? AppModel.recipe(id, paths: paths) },
                                           log: { line in Task { @MainActor in self.appendLog(line) } })
                if result.exitStatus != 0 {
                    await self.clearFailedLaunch(game.appid)
                }
            } catch {
                await MainActor.run {
                    self.clearFailedLaunch(game.appid)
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

    private func clearFailedLaunch(_ appid: Int) {
        guard startingGame == appid else { return }
        startingGame = nil
        friendsGames.remove(appid)
    }

    func stop(_ game: LibraryGame) {
        guard let bottle = steamBottle, let folder = game.installed?.installdir else { return }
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

    func deleteBottle(_ bottle: Bottle) {
        _ = try? BottleStore(paths: paths).delete(bottle.name)
        reloadBottles()
        if page == .bottle(bottle.name) { page = .bottles }
    }

    func run(_ file: URL, in bottle: Bottle) {
        guard let runner = runner(for: bottle) else { return }
        Task.detached { _ = try? await runner.start(file) }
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

    func openLog(_ subject: String, title: String? = nil) {
        let logs = (try? FileManager.default.contentsOfDirectory(at: paths.logs, includingPropertiesForKeys: [.contentModificationDateKey])) ?? []
        if let newest = logs.filter({ $0.lastPathComponent.contains(subject) }).max(by: { $0.modificationDate < $1.modificationDate }),
           let text = try? String(contentsOf: newest, encoding: .utf8) {
            logText = String(text.suffix(300_000))
        }
        logTitle = title ?? subject
        logSubject = subject
    }

    func reportProblem() {
        let paths = paths
        Task.detached(priority: .userInitiated) {
            let url = BugReport.url(version: Self.appVersion, paths: paths)
            await MainActor.run { self.openInBrowser(url) }
        }
    }

    func problemReportURL(samplingLiveGames: Bool) -> URL? {
        BugReport.url(version: Self.appVersion, paths: paths, samplingLiveGames: samplingLiveGames)
    }

    nonisolated static var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "source build"
    }

    func reportResult(_ game: LibraryGame) {
        let settings = steamBottle?.settings
        let url = PlayReport.url(title: game.name, appid: game.appid, renderer: game.renderer ?? settings?.renderer.rawValue,
                                 chip: Machine.chip(), macos: Machine.macOSVersion(), engine: settings?.engineID ?? "",
                                 minutes: nil, version: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                                 settings: settings.map { PlayReport.settingsSummary($0) })
        NSWorkspace.shared.open(url)
    }
}

enum LinkAction: Equatable {
    case play(Int), showGame(Int), openSteam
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
        default:
            return nil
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

    func macAppShown(_ libraryID: String, defaults: UserDefaults = .standard) -> Bool {
        MacApps.shown(libraryID, defaultOn: AppSettings.macAppsShown(defaults), overrides: AppSettings.macAppOverrides(defaults))
    }

    func upscalingEnvironment(_ game: LibraryGame, in bottle: Bottle, withFriends: Bool, defaults: UserDefaults = .standard) -> [String: String] {
        collectUpscaling(game.appid, defaults: defaults)
        guard upscalingApplies(game.appid) else { return [:] }
        let env = MetalFXUpscaling.environment(libraryID: PlayLink.Target.steam(appid: game.appid).libraryID, appid: game.appid,
                                               defaults: defaults, supported: upscalingSupported, withFriends: withFriends,
                                               logicalMode: WineRunner.appliedScale(bottle.settings).retinaMode == "y")
        if env[MetalFXUpscaling.measureVariable] != nil {
            MetalFXUpscaling.clearStopped(PlayLink.Target.steam(appid: game.appid).libraryID, defaults: defaults)
            upscalingRevision += 1
            try? FileManager.default.createDirectory(at: MetalFXUpscaling.folder(bottle: bottle.url, appid: game.appid),
                                                     withIntermediateDirectories: true)
        }
        return env
    }

    func collectUpscaling(_ appid: Int, defaults: UserDefaults = .standard, removeStatus: Bool = true) {
        guard let bottle = steamBottle else { return }
        let screen = NSScreen.screens.first
        let scale = screen?.backingScaleFactor ?? 1
        let context = MetalFXUpscaling.GameContext(
            date: Date(), engine: bottle.settings.engineID, gpu: MTLCreateSystemDefaultDevice()?.name ?? "",
            screen: "\(Int((screen?.frame.width ?? 0) * scale))x\(Int((screen?.frame.height ?? 0) * scale))",
            refreshRate: screen?.maximumFramesPerSecond ?? 0)
        let id = PlayLink.Target.steam(appid: appid).libraryID
        let stopped = MetalFXUpscaling.calibrationStopped(id, defaults: defaults)
        if MetalFXUpscaling.collect(appid: appid, libraryID: id, bottle: bottle.url, defaults: defaults, context: context,
                                    removeStatus: removeStatus) != nil
            || MetalFXUpscaling.calibrationStopped(id, defaults: defaults) != stopped {
            upscalingRevision += 1
        }
    }

    func upscalingApplies(_ appid: Int) -> Bool {
        guard upscalingSupported, let bottle = steamBottle, let engine = engine(for: bottle),
              MetalFXUpscaling.engineSupports(engineDir: engine.engineDir) else { return false }
        return MetalFXUpscaling.applies(entry: gameDB[appid], settings: bottle.settings)
    }

    func upscalingOn(_ appid: Int, defaults: UserDefaults = .standard) -> Bool {
        MetalFXUpscaling.isOn(PlayLink.Target.steam(appid: appid).libraryID, defaults: defaults, supported: upscalingSupported)
    }

    func setUpscaling(_ appid: Int, on: Bool, defaults: UserDefaults = .standard) {
        MetalFXUpscaling.setOverride(PlayLink.Target.steam(appid: appid).libraryID, on: on, defaults: defaults)
        upscalingRevision += 1
    }

    func calibrateUpscaling(_ game: LibraryGame, defaults: UserDefaults = .standard) {
        MetalFXUpscaling.startCalibration(PlayLink.Target.steam(appid: game.appid).libraryID, defaults: defaults)
        upscalingRevision += 1
        _ = play(game, withFriends: false)
    }

    func stopCalibratingUpscaling(_ appid: Int, defaults: UserDefaults = .standard) {
        guard let bottle = steamBottle else {
            MetalFXUpscaling.stopCalibration(PlayLink.Target.steam(appid: appid).libraryID, defaults: defaults)
            upscalingRevision += 1
            return
        }
        MetalFXUpscaling.stopCalibrating(PlayLink.Target.steam(appid: appid).libraryID, appid: appid, bottle: bottle.url, defaults: defaults)
        upscalingRevision += 1
    }

    func setUpscalingDefault(_ on: Bool, defaults: UserDefaults = .standard) {
        defaults.set(on, forKey: MetalFXUpscaling.settingKey)
        upscalingRevision += 1
    }

    func measureMac(defaults: UserDefaults = .standard) {
        guard upscalingSupported, !measuringMac, let screen = NSScreen.screens.first else { return }
        let width = Int(screen.frame.width * screen.backingScaleFactor), height = Int(screen.frame.height * screen.backingScaleFactor)
        let refresh = screen.maximumFramesPerSecond
        measuringMac = true
        Task.detached(priority: .utility) {
            let measurement = MetalFXUpscaling.measure(width: width, height: height, refreshRate: refresh)
            await MainActor.run {
                if let measurement { MetalFXUpscaling.save(measurement, defaults: defaults) }
                self.measuringMac = false
                self.upscalingRevision += 1
            }
        }
    }

    func setMacApp(_ libraryID: String, shown: Bool, defaults: UserDefaults = .standard) {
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
