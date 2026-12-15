import Foundation

public enum SteamPlay {
    public struct Plan: Equatable, Sendable {
        public var stopsClient: Bool
        public var recipeToApply: String?
        public var arguments: [String]
        public var renderer: Renderer?
        public var environment: [String: String]
    }

    public static let steamPath = "Program Files (x86)/Steam/steam.exe"

    public static func plan(appid: Int, entry: GameDBEntry?, recipe: Recipe?, settings: BottleSettings,
                            engine: InstalledEngine, withFriends: Bool, upscaling: [String: String] = [:],
                            vulkan: [String: String] = [:], osMajor: Int = Renderer.hostMacOSMajor) -> Plan {
        let recipeToApply = recipe.flatMap { $0.isOptIn || settings.recipes.contains($0.id) ? nil : $0.id }
        var environment = settings.environment(forGame: entry?.id ?? recipe?.id)
        if withFriends { environment.merge(SyncMode.msync.environment) { $1 } }
        if settings.environment[MetalFXUpscaling.variable] == nil, environment[MetalFXUpscaling.variable] == nil {
            environment.merge(upscaling) { current, _ in current }
        }
        environment.merge(vulkan.filter { settings.environment[$0.key] == nil }) { current, _ in current }
        var renderer = settings.rendererExplicit ? nil : entry?.effectiveRenderer(osMajor: osMajor)
        if let wanted = renderer, wanted.unavailableReason(in: engine, macOSMajor: osMajor) != nil { renderer = nil }
        let arguments = (withFriends ? [] : ["-silent"]) + ["-applaunch", String(appid)]
            + (entry?.effectiveLaunchArgs(osMajor: osMajor) ?? [])
        return Plan(stopsClient: !withFriends, recipeToApply: recipeToApply, arguments: arguments,
                    renderer: renderer, environment: environment)
    }

    @discardableResult
    public static func launch(appid: Int, entry: GameDBEntry?, recipe: Recipe?, paths: TanninPaths, engine: InstalledEngine,
                              bottle: Bottle, withFriends: Bool, upscaling: [String: String] = [:],
                              vulkan: [String: String] = [:], resolve: (@Sendable (String) -> Recipe?)? = nil,
                              onLog: (@Sendable (URL) -> Void)? = nil,
                              log: (@Sendable (String) -> Void)? = nil) async throws -> LaunchResult {
        var bottle = bottle
        if let recipe {
            let initial = plan(appid: appid, entry: entry, recipe: recipe, settings: bottle.settings, engine: engine,
                               withFriends: withFriends)
            let pending: [Recipe]
            if initial.recipeToApply != nil {
                pending = [recipe]
            } else if !recipe.isOptIn, let resolve {
                pending = recipe.missingRequiredTweaks(applied: bottle.settings.recipes, resolve: resolve)
            } else {
                pending = []
            }
            var recipeRunner = RecipeRunner(paths: paths, engine: engine, bottle: bottle)
            for item in pending where !recipeRunner.bottle.settings.recipes.contains(item.id) {
                for note in try await recipeRunner.apply(item, resolve: resolve, log: log) { log?("note: \(note)") }
            }
            bottle = recipeRunner.bottle
        }
        let plan = plan(appid: appid, entry: entry, recipe: recipe, settings: bottle.settings, engine: engine, withFriends: withFriends,
                        upscaling: upscaling, vulkan: vulkan)
        let runner = WineRunner(paths: paths, engine: engine, bottle: bottle)
        if plan.stopsClient {
            try await runner.stopSteam()
        } else if case .restarted(let why) = try await runner.restartSteamIfMismatched(renderer: plan.renderer, extraEnvironment: plan.environment) {
            log?("Restarted Steam: \(why)")
        }
        if withFriends, let live = runner.runningSteamEnvironment(), SyncMode(environment: live) != .msync {
            throw TanninError.syncModeInUse("Close Steam and any running games in this bottle before starting a game with msync.")
        }
        await runner.prepareSteamInstallScripts(appids: [appid], log: log)
        return try await runner.start(bottle.driveC.appending(path: steamPath), arguments: plan.arguments,
                                      renderer: plan.renderer, extraEnvironment: plan.environment,
                                      requiredSync: withFriends ? .msync : bottle.settings.sync, onLog: onLog, onOutput: log)
    }
}
