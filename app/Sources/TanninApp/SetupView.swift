import SwiftUI
import TanninKit

struct SetupView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismissWindow) private var dismissWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            AppIcon(size: Size.iconLarge + Space.l).padding(.top, Space.xxl)
            Text(title).font(TypeStyle.largeTitle).foregroundStyle(Palette.textPrimary.color)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, Space.l)
            ScrollView {
                content.frame(maxWidth: .infinity, alignment: .leading).padding(.top, Space.l)
            }
            Spacer(minLength: Space.l)
            buttons
        }
        .padding(.horizontal, Space.xxxl)
        .padding(.bottom, Space.xl)
        .frame(width: Size.setupWindow.width, height: Size.setupWindow.height)
        .background(Palette.surface.color)
        .animation(Motion.animation(Motion.standard, reduceMotion: reduceMotion), value: model.setupPage)
        .navigationTitle(T("setup.window.title"))
    }

    private var title: String {
        switch model.setupPage {
        case .welcome: T("setup.welcome.title")
        case .checks: T("setup.checks.title")
        case .engine: model.enginePhase == .done ? T("setup.engine.done") : T("setup.engine.title")
        case .steamOffer: T("setup.steam.offer.title")
        case .steamInstalling: T("setup.steam.installing.title")
        case .steamFailed: T("setup.steam.failed.title")
        case .signIn: T("setup.steam.signIn.title")
        case .done: T("setup.done.title")
        }
    }

    @ViewBuilder private var content: some View {
        switch model.setupPage {
        case .welcome:
            VStack(alignment: .leading, spacing: Space.m) {
                Text(T("setup.welcome.body")).font(TypeStyle.body)
                if !T("setup.welcome.time").isEmpty {
                    Text(T("setup.welcome.time")).font(TypeStyle.body).foregroundStyle(Palette.textSecondary.color)
                }
                Text(T("setup.welcome.footnote")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).padding(.top, Space.l)
            }
            .fixedSize(horizontal: false, vertical: true)
        case .checks:
            ChecksCard()
        case .engine:
            EngineProgress()
        case .steamOffer:
            VStack(alignment: .leading, spacing: Space.m) {
                Text(T("setup.steam.offer.body")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                Text(T("setup.steam.offer.note")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            }
        case .steamInstalling, .steamFailed:
            SteamSteps()
        case .signIn:
            VStack(alignment: .leading, spacing: Space.l) {
                if !T("setup.steam.signIn.body").isEmpty {
                    Text(T("setup.steam.signIn.body")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                }
                HStack(spacing: Space.s) {
                    ProgressView().controlSize(.small)
                    Text(T("setup.steam.signIn.waiting")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
                if model.macSteamOpen {
                    Banner(.warning, title: T("macSteam.warning")) {
                        Button(T("macSteam.quit")) { model.quitMacSteam() }.buttonStyle(SecondaryButtonStyle())
                    }
                }
            }
        case .done:
            VStack(alignment: .leading, spacing: Space.l) {
                Image(systemName: "checkmark.circle.fill").font(.system(size: Size.iconLarge)).foregroundStyle(Palette.statusWorks.color)
                    .help(T("step.done"))
                    .accessibilityLabel(T("step.done"))
                Text(T("setup.done.body")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    @ViewBuilder private var buttons: some View {
        HStack(spacing: Space.s) {
            switch model.setupPage {
            case .welcome:
                Spacer()
                Button(T("setup.welcome.start")) { model.setupPage = .checks }
                    .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
            case .checks:
                Button(T("setup.back")) { model.setupPage = .welcome }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                Spacer()
                Button(T("setup.checks.continue")) { model.startEngineInstall() }
                    .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
                    .disabled(!model.checks().ok)
            case .engine:
                engineButtons
            case .steamOffer:
                Button(T("setup.steam.offer.skip")) { model.skipSteam() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                Spacer()
                Button(T("setup.steam.offer.install")) { model.installSteam() }
                    .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
            case .steamInstalling:
                Button(T("setup.engine.cancel")) { model.cancelSetup() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                Spacer()
            case .steamFailed:
                Button(T("setup.steam.failed.skip")) { model.skipSteam() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                Spacer()
                Button(T("setup.steam.failed.retry")) { model.installSteam() }
                    .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
            case .signIn:
                Button(T("setup.steam.signIn.later")) { model.setupPage = .done }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                Spacer()
                Button(T("setup.steam.signIn.show")) { model.openSteam() }
                    .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
            case .done:
                Spacer()
                Button(T("setup.done.open")) {
                    model.showSetup = false
                    model.reloadLibrary()
                    model.page = .games
                    dismissWindow(id: "setup")
                }
                .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
            }
        }
    }

    @ViewBuilder private var engineButtons: some View {
        switch model.enginePhase {
        case .downloading:
            Button(T("setup.engine.cancel")) { model.cancelSetup() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
            Spacer()
            Button(T("setup.engine.pause")) { model.pauseEngineInstall() }.buttonStyle(SecondaryButtonStyle(large: true))
        case .paused:
            Button(T("setup.engine.cancel")) { model.cancelSetup() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
            Spacer()
            Button(T("setup.engine.resume")) { model.startEngineInstall() }.buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
        case .verifying, .unpacking:
            Spacer()
        case .done:
            Spacer()
            Button(T("setup.engine.done.continue")) { model.continueAfterEngine() }
                .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
        case .network, .disk:
            Button(T("setup.engine.cancel")) { model.cancelSetup() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
            Spacer()
            Button(T("setup.engine.retry")) { model.startEngineInstall() }.buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
        case .checksum:
            Button(T("setup.engine.cancel")) { model.cancelSetup() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
            Spacer()
            Button(T("setup.engine.check.button")) { model.startEngineInstall() }.buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
        case .blocked:
            Spacer()
            Button(T("setup.engine.blocked.retry")) { if let engine = model.engine { model.checkEngineBlocked(engine) } }
                .buttonStyle(PrimaryButtonStyle(large: true)).keyboardShortcut(.defaultAction)
        }
    }
}

private struct ChecksCard: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let c = model.checks()
        VStack(alignment: .leading, spacing: Space.l) {
            Card {
                row(c.macOSSupported, T("setup.checks.macos.ok", c.macOS))
                Divider().overlay(Palette.separator.color)
                if c.needsRosetta {
                    row(c.rosetta, c.rosetta ? T("setup.checks.rosetta.ok") : T("setup.checks.rosetta.missing"))
                    Divider().overlay(Palette.separator.color)
                }
                let free = AppModel.bytes(c.freeBytes), need = AppModel.bytes(c.neededBytes)
                row(c.freeBytes >= c.neededBytes, c.freeBytes >= c.neededBytes ? T("setup.checks.disk.ok", free, need) : T("setup.checks.disk.low", free, need))
            }
            if c.needsRosetta && !c.rosetta {
                Button(T("setup.checks.rosetta.button")) { model.installRosetta() }.buttonStyle(SecondaryButtonStyle())
                Text(T("setup.checks.rosetta.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            }
        }
    }

    private func row(_ ok: Bool, _ text: String) -> some View {
        HStack(spacing: Space.m) {
            Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(TypeStyle.rowSymbol).foregroundStyle(ok ? Palette.statusWorks.color : Palette.statusFails.color)
                .help(ok ? T("setup.checks.ok") : T("setup.checks.missing"))
                .accessibilityLabel(ok ? T("setup.checks.ok") : T("setup.checks.missing"))
            Text(text).font(TypeStyle.body).foregroundStyle(Palette.textPrimary.color).fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

private struct EngineProgress: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            if !T("setup.engine.body").isEmpty {
                Text(T("setup.engine.body")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
            }
            switch model.enginePhase {
            case .downloading, .paused:
                ProgressBar(value: fraction)
                HStack {
                    Text(T("setup.engine.progress", AppModel.bytes(model.engineBytes.done), AppModel.bytes(model.engineBytes.total)))
                    Spacer(minLength: Space.m)
                    if model.engineBytes.done > 0 { Text(T("setup.engine.remaining", remaining)) }
                }
                .font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            case .verifying, .unpacking:
                ProgressBar(value: 1)
                HStack(spacing: Space.s) {
                    ProgressView().controlSize(.small)
                    Text(model.enginePhase == .verifying ? T("setup.engine.verifying") : T("setup.engine.unpacking"))
                        .font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            case .done:
                HStack(spacing: Space.m) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: Size.iconMedium)).foregroundStyle(Palette.statusWorks.color)
                        .help(T("step.done"))
                        .accessibilityLabel(T("step.done"))
                    if !T("setup.engine.done.next").isEmpty {
                        Text(T("setup.engine.done.next")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                    }
                }
            case .network:
                ProgressBar(value: fraction, tint: Palette.statusUntested.color)
                Banner(.error, title: T("setup.engine.network.title"), message: T("setup.engine.network.body"))
            case .disk:
                Banner(.error, title: T("setup.engine.disk.title"),
                       message: T("setup.engine.disk.body", AppModel.bytes(model.engineBytes.total))) {
                    Button(T("setup.engine.disk.button")) {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.settings.Storage")!)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            case .checksum:
                Banner(.error, title: T("setup.engine.check.title"), message: T("setup.engine.check.body"))
            case .blocked(let file):
                Banner(.warning, title: T("setup.engine.blocked.title"), message: T("setup.engine.blocked.body", file)) {
                    Button(T("setup.engine.blocked.button")) {
                        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension")!)
                    }
                    .buttonStyle(SecondaryButtonStyle())
                }
            }
        }
    }

    private var fraction: Double {
        model.engineBytes.total > 0 ? Double(model.engineBytes.done) / Double(model.engineBytes.total) : 0
    }

    private var remaining: String {
        let done = model.engineBytes.done, total = model.engineBytes.total
        let elapsed = Date().timeIntervalSince(model.engineStarted)
        let left = done > 0 ? elapsed * Double(total - done) / Double(done) : 0
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .abbreviated
        formatter.allowedUnits = [.hour, .minute, .second]
        return formatter.string(from: left) ?? ""
    }
}

struct SteamSteps: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: .leading, spacing: Space.m) {
                if model.steamRestarted {
                    Banner(.info, title: T("setup.steam.restarted"))
                }
                if model.setupPage == .steamFailed, let failed = model.steamFailedStep {
                    Banner(.error, title: T("setup.steam.failed.title"), message: failedMessage(failed)) {
                        Button(T("game.crashed.log")) { model.logTitle = nil; model.logSubject = AppModel.steamBottleName }.buttonStyle(SecondaryButtonStyle())
                    }
                }
                ForEach(SteamStep.allCases, id: \.self) { step in
                    StepRow(title: step.title, state: state(step), detail: detail(step, now: context.date))
                }
                if model.steamStep == .firstStart && model.setupPage == .steamInstalling {
                    ProgressView().progressViewStyle(.linear).tint(Palette.accentFill.color)
                }
            }
        }
    }

    private func failedMessage(_ step: SteamStep) -> String {
        let reason = step == .firstStart ? T("setup.steam.failed.update")
            : model.steamDownloadDamaged ? T("setup.engine.check.body") : T("setup.steam.failed.other")
        return [T("setup.steam.failed.body", step.doing), reason].filter { !$0.isEmpty }.joined(separator: " ")
    }

    private func state(_ step: SteamStep) -> StepState {
        if model.setupPage == .steamFailed, step == model.steamFailedStep { return .failed }
        if step.rawValue < model.steamStep.rawValue { return .done }
        return step == model.steamStep ? .now : .next
    }

    private func detail(_ step: SteamStep, now: Date) -> String? {
        guard step == .firstStart, model.steamStep == .firstStart, let start = model.steamStarted else { return nil }
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        formatter.allowedUnits = [.minute, .second]
        return T("setup.steam.firstStart.note") + " " + T("setup.steam.elapsed", formatter.string(from: now.timeIntervalSince(start)) ?? "")
    }
}
