import Foundation

public enum LibraryLaunch {
    public static func epic(_ app: String, bottle: Bottle, engine: InstalledEngine, paths: TanninPaths = TanninPaths(),
                            offline: Bool = false, renderer: Renderer? = nil) async throws -> LaunchResult {
        let store = EpicStore(paths: paths)
        _ = try await store.ensureInstalled()
        let info = try store.launchInfo(app, offline: offline)
        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        let result = try await runner.start(info.executable, arguments: info.arguments, renderer: renderer,
                                            extraEnvironment: info.environment, workingDirectory: info.workingDirectory)
        await waitWhileRunning(markers: markers(forFolderOf: info.executable, driveC: bottle.driveC), prefix: bottle.url)
        return result
    }

    public static func gog(_ id: String, bottle: Bottle, engine: InstalledEngine, paths: TanninPaths = TanninPaths(),
                           renderer: Renderer? = nil, comet useComet: Bool = true, saves useSaves: Bool = true,
                           report: @escaping @Sendable (String) -> Void = { _ in }) async throws -> LaunchResult {
        let store = GOGStore(paths: paths)
        let settings = GOGSettings.load(store)
        guard let game = GOGStore.installedGames(driveC: bottle.driveC).first(where: { $0.id == id }),
              let task = game.launchTask(choice: settings.launchChoice[id]),
              let launch = GOGStore.launch(task, in: game) else { throw TanninError.missing("GOG game \(id) in \(bottle.name)") }
        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        let saves = GOGSaves(store: store)
        var folders: [(GOGSaves.Location, URL)] = []
        if useSaves, !settings.cloudSavesOff.contains(id), store.isAuthenticated, let client = saves.clientID(for: game),
           let locations = try? saves.locations(clientID: client) {
            folders = locations.compactMap { l in GOGSaves.resolve(l.template, game: game, driveC: bottle.driveC).map { (l, $0) } }
            for (l, f) in folders { report(saveLine(l.name, saves.sync(game, location: l, folder: f, direction: .download), direction: .download)) }
        }
        var comet: Process?
        if useComet, settings.cometOff[id] == nil, store.isAuthenticated {
            if let tools = try? await store.ensureComet() { _ = try? await GOGComet.installService(from: tools.service, runner: runner) }
            let log = paths.logs.appending(path: "comet-\(id).log")
            comet = try? GOGComet(store: store).start(log: log)
            report(comet != nil ? "comet running (log \(log.path))" : "comet did not start; playing without achievements")
        }
        let result: LaunchResult
        do {
            result = try await runner.start(launch.executable, arguments: launch.arguments, renderer: renderer,
                                            workingDirectory: launch.workingDirectory)
        } catch {
            GOGComet(store: store).stop(comet)
            throw error
        }
        report("exit=\(result.exitStatus) — log: \(result.log.path)")
        let markers = game.sessionMarkers(launching: launch.executable)
        var handedOver = false
        for _ in 0..<5 {
            if !SessionWatch.pids(ofPrefix: bottle.url, markers: markers).isEmpty { handedOver = true; break }
            try await Task.sleep(for: .seconds(2))
        }
        if handedOver {
            report("The game is still running (handed over from \(launch.executable.lastPathComponent)); waiting for it to close")
            while !SessionWatch.pids(ofPrefix: bottle.url, markers: markers).isEmpty {
                try await Task.sleep(for: .seconds(2))
            }
        }
        GOGComet(store: store).stop(comet)
        for (l, f) in folders { report(saveLine(l.name, saves.sync(game, location: l, folder: f, direction: .upload), direction: .upload)) }
        return result
    }

    public static func saveLine(_ location: String, _ outcome: GOGSaves.Outcome, direction: GOGSaves.Direction) -> String {
        if case .conflict = outcome { return "Save conflict at \(location): " + describe(outcome, direction: direction) }
        return "Saves \(location) \(direction == .upload ? "up" : "down"): " + describe(outcome, direction: direction)
    }

    public static func describe(_ outcome: GOGSaves.Outcome, direction: GOGSaves.Direction) -> String {
        switch outcome {
        case .synced: return "synced"
        case .conflict: return "the saves changed on this Mac and in GOG's cloud. Tannin copied neither. This Mac's saves are in the game folder."
        case .refused:
            return direction == .upload
                ? "GOG's cloud has newer saves, nothing uploaded; they come down at the next play"
                : "this Mac's saves are newer, nothing downloaded; they go up after the game"
        case .failed(let why): return "failed (\(why))"
        }
    }

    public static func battleNet(_ product: String, bottle: Bottle, engine: InstalledEngine, paths: TanninPaths = TanninPaths()) async throws -> LaunchResult {
        guard let game = BattleNetLibrary.games(in: bottle).first(where: { $0.productCode == product }),
              let launch = BattleNetLibrary.launch(game, client: BattleNetLibrary.client(in: bottle)) else {
            throw TanninError.missing("Battle.net game \(product) in \(bottle.name)")
        }
        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        let result = try await runner.start(launch.executable, arguments: launch.arguments, workingDirectory: launch.executable.deletingLastPathComponent())
        await waitWhileRunning(markers: markers(forFolderOf: game.folder.appending(path: "game.exe"), driveC: bottle.driveC), prefix: bottle.url)
        return result
    }

    public static func pin(_ pin: Pin, runner: WineRunner, requiredSync: SyncMode? = nil,
                           onOutput: (@Sendable (String) -> Void)? = nil, report: @Sendable (String) -> Void = { _ in }) async throws -> LaunchResult {
        guard pin.path.lowercased().hasSuffix("steam/steam.exe") else {
            let result = try await runner.start(pin: pin, requiredSync: requiredSync, onOutput: onOutput)
            let driveC = runner.bottle.driveC
            await waitWhileRunning(markers: markers(forFolderOf: pin.executableURL(driveC: driveC), driveC: driveC), prefix: runner.bottle.url)
            return result
        }
        switch WineRunner.steamInvocation(clientRunning: runner.steamIsRunning(), arguments: pin.arguments) {
        case .forward:
            report("Steam is already running in this bottle; handed it: \(pin.arguments.joined(separator: " "))")
            if let forwarded = try await runner.forwardToRunningSteam(pin.arguments, requiredSync: requiredSync, onOutput: onOutput) { return forwarded }
            return try await runner.start(pin: pin, requiredSync: requiredSync, onOutput: onOutput)
        case .showWindow:
            report("Steam is already running in this bottle; asked it to show its window")
            if let shown = try await runner.showRunningSteam(onOutput: onOutput) { return shown }
            return try await runner.start(pin: pin, onOutput: onOutput)
        case .start:
            return try await runner.startResumingKnownSteamCrash(pin: pin, requiredSync: requiredSync, onOutput: onOutput ?? { _ in }).result
        }
    }

    public static func markers(forFolderOf executable: URL, driveC: URL) -> [String] {
        let folder = executable.deletingLastPathComponent().standardizedFileURL.path
        let base = driveC.standardizedFileURL.path
        var markers = [folder + "/"]
        if folder.hasPrefix(base + "/") {
            markers.append("C:\\" + folder.dropFirst(base.count + 1).replacingOccurrences(of: "/", with: "\\") + "\\")
        }
        return markers
    }

    public static func waitWhileRunning(markers: [String], prefix: URL, poll: Duration = .seconds(2), tries: Int = 5) async {
        var seen = false
        for _ in 0..<tries {
            if !SessionWatch.pids(ofPrefix: prefix, markers: markers).isEmpty { seen = true; break }
            try? await Task.sleep(for: poll)
        }
        guard seen else { return }
        while !SessionWatch.pids(ofPrefix: prefix, markers: markers).isEmpty {
            try? await Task.sleep(for: poll)
        }
    }

    public static func launcherPin(_ id: String, bottles: [Bottle], recipe: Recipe?) -> (Bottle, Pin)? {
        guard let path = recipe?.steps.compactMap({ step -> String? in
            if case let .pin(pin) = step { return pin.path }
            return nil
        }).first?.lowercased() else { return nil }
        for bottle in bottles {
            if let pin = bottle.settings.pins.first(where: { $0.path.lowercased() == path }) { return (bottle, pin) }
        }
        return nil
    }
}

public enum CompatDataFiles {
    public static func appResources(of executable: URL? = Bundle.main.executableURL) -> URL? {
        var url = executable?.resolvingSymlinksInPath()
        while let current = url, current.path != "/" {
            if current.pathExtension == "app" { return current.appending(path: "Contents/Resources") }
            url = current.deletingLastPathComponent()
        }
        return nil
    }

    public static func recipe(_ id: String, paths: TanninPaths = TanninPaths(), appResources: URL? = CompatDataFiles.appResources()) -> URL? {
        let kinds = ["launchers", "games", "tweaks"]
        let downloaded = GameListUpdate.directory(paths: paths).appending(path: "recipes")
        var candidates = kinds.map { downloaded.appending(path: "\($0)/\(id).json") }
        if let appResources { candidates.append(appResources.appending(path: "\(id).json")) }
        for root in ["../compat-data/recipes", "recipes"] {
            candidates += kinds.map { URL(fileURLWithPath: "\(root)/\($0)/\(id).json") }
        }
        return candidates.first { FileManager.default.fileExists(atPath: $0.path) }
    }
}
