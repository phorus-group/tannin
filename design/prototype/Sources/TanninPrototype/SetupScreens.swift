import SwiftUI

struct SetupPage<Body: View, Footer: View>: View {
    let title: String
    var showIcon = true
    let content: Body
    let footer: Footer

    init(title: String, showIcon: Bool = true, @ViewBuilder content: () -> Body, @ViewBuilder footer: () -> Footer) {
        self.title = title; self.showIcon = showIcon; self.content = content(); self.footer = footer()
    }

    var body: some View {
        WindowFrame(title: T("setup.window.title")) {
            VStack(alignment: .leading, spacing: Space.l) {
                if showIcon { AppIcon(size: Size.iconLarge + Space.l) }
                Text(title).font(TypeStyle.largeTitle).foregroundStyle(Palette.textPrimary.color)
                    .accessibilityAddTraits(.isHeader)
                content
                Spacer(minLength: 0)
                HStack(spacing: Space.s) { footer }
            }
            .padding(.horizontal, Space.xxxl)
            .padding(.top, Space.xxl)
            .padding(.bottom, Space.xl)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }
}

struct BodyText: View {
    let text: String
    var secondary = false
    var body: some View {
        if !text.isEmpty {
            Text(text).font(TypeStyle.body)
                .foregroundStyle(secondary ? Palette.textSecondary.color : Palette.textPrimary.color)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct SetupWelcome: View {
    @Environment(Nav.self) private var nav
    var body: some View {
        SetupPage(title: T("setup.welcome.title")) {
            BodyText(text: T("setup.welcome.body"))
            BodyText(text: T("setup.welcome.time"), secondary: true)
            Spacer()
            Text(T("setup.welcome.footnote")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
        } footer: {
            Spacer()
            Button(T("setup.welcome.start")) { nav.go("setup.checks.ok") }.buttonStyle(PrimaryButtonStyle(large: true))
                .keyboardShortcut(.defaultAction)
        }
    }
}

struct SetupChecks: View {
    @Environment(Nav.self) private var nav
    let rosetta: Bool
    let diskOK: Bool

    var body: some View {
        SetupPage(title: T("setup.checks.title")) {
            Card {
                check(true, T("setup.checks.macos.ok", "27.0.1"))
                Divider()
                if rosetta {
                    check(true, T("setup.checks.rosetta.ok"))
                } else {
                    check(false, T("setup.checks.rosetta.missing"))
                    HStack {
                        Button(T("setup.checks.rosetta.button")) {}.buttonStyle(SecondaryButtonStyle())
                        Text(T("setup.checks.rosetta.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }.padding(.leading, Space.xl + Space.xs)
                }
                Divider()
                check(diskOK, diskOK ? T("setup.checks.disk.ok", "64 GB", "8 GB") : T("setup.checks.disk.low", "3.2 GB", "8 GB"))
            }
        } footer: {
            Button(T("setup.back")) { nav.go("setup.welcome") }.buttonStyle(SecondaryButtonStyle(large: true))
            Spacer()
            Button(T("setup.checks.continue")) { nav.go("setup.engine.downloading") }.buttonStyle(PrimaryButtonStyle(large: true))
                .disabled(!(rosetta && diskOK))
        }
    }

    private func check(_ ok: Bool, _ text: String) -> some View {
        HStack(alignment: .top, spacing: Space.m) {
            Image(systemName: ok ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(ok ? Palette.statusWorks.color : Palette.statusFails.color)
                .font(TypeStyle.rowSymbol)
            BodyText(text: text)
        }
        .accessibilityElement(children: .combine)
    }
}

enum EngineState { case downloading, paused, verifying, done, network, disk, checksum, blocked }

struct SetupEngine: View {
    @Environment(Nav.self) private var nav
    let state: EngineState

    var body: some View {
        SetupPage(title: titleText) {
            switch state {
            case .downloading, .paused:
                BodyText(text: T("setup.engine.body"), secondary: true)
                VStack(alignment: .leading, spacing: Space.s) {
                    ProgressBar(value: 0.42)
                    HStack {
                        Text(T("setup.engine.progress", "512 MB", "1.2 GB"))
                        Spacer(minLength: Space.m)
                        Text(T("setup.engine.remaining", "3 minutes"))
                    }
                    .font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    .monospacedDigit()
                }
                .padding(.top, Space.m)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(T("ax.progress", T("setup.engine.title"), 42))
            case .verifying:
                BodyText(text: T("setup.engine.body"), secondary: true)
                VStack(alignment: .leading, spacing: Space.s) {
                    ProgressBar(value: 1)
                    HStack(spacing: Space.s) {
                        ProgressView().controlSize(.small)
                        Text(T("setup.engine.verifying")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                    }
                }.padding(.top, Space.m)
            case .done:
                HStack(spacing: Space.m) {
                    Image(systemName: "checkmark.circle.fill").font(.system(size: Size.iconMedium)).foregroundStyle(Palette.statusWorks.color)
                    BodyText(text: T("setup.engine.done.next"))
                }
            case .network:
                Banner(.error, title: T("setup.engine.network.title"), message: T("setup.engine.network.body"))
                ProgressBar(value: 0.42, tint: Palette.statusUntested.color)
            case .disk:
                Banner(.error, title: T("setup.engine.disk.title"), message: T("setup.engine.disk.body", "2.4 GB")) {
                    Button(T("setup.engine.disk.button")) {}.buttonStyle(SecondaryButtonStyle())
                }
            case .checksum:
                Banner(.error, title: T("setup.engine.check.title"), message: T("setup.engine.check.body"))
            case .blocked:
                Banner(.warning, title: T("setup.engine.blocked.title"), message: T("setup.engine.blocked.body", "winemetal.so")) {
                    Button(T("setup.engine.blocked.button")) {}.buttonStyle(SecondaryButtonStyle())
                }
            }
        } footer: {
            switch state {
            case .downloading:
                Button(T("setup.engine.cancel")) { nav.go("setup.welcome") }.buttonStyle(SecondaryButtonStyle(large: true))
                Spacer()
                Button(T("setup.engine.pause")) { nav.go("setup.engine.paused") }.buttonStyle(SecondaryButtonStyle(large: true))
            case .paused:
                Button(T("setup.engine.cancel")) { nav.go("setup.welcome") }.buttonStyle(SecondaryButtonStyle(large: true))
                Spacer()
                Button(T("setup.engine.resume")) { nav.go("setup.engine.downloading") }.buttonStyle(PrimaryButtonStyle(large: true))
            case .verifying:
                Spacer()
            case .done:
                Spacer()
                Button(T("setup.engine.done.continue")) { nav.go("setup.steam.offer") }.buttonStyle(PrimaryButtonStyle(large: true))
            case .network, .disk:
                Button(T("setup.engine.cancel")) { nav.go("setup.welcome") }.buttonStyle(SecondaryButtonStyle(large: true))
                Spacer()
                Button(T("setup.engine.retry")) { nav.go("setup.engine.downloading") }.buttonStyle(PrimaryButtonStyle(large: true))
            case .checksum:
                Button(T("setup.engine.cancel")) { nav.go("setup.welcome") }.buttonStyle(SecondaryButtonStyle(large: true))
                Spacer()
                Button(T("setup.engine.check.button")) { nav.go("setup.engine.downloading") }.buttonStyle(PrimaryButtonStyle(large: true))
            case .blocked:
                Spacer()
                Button(T("setup.engine.blocked.retry")) { nav.go("setup.engine.done") }.buttonStyle(PrimaryButtonStyle(large: true))
            }
        }
    }

    private var titleText: String {
        switch state {
        case .done: T("setup.engine.done")
        case .verifying: T("setup.engine.verifying")
        default: T("setup.engine.title")
        }
    }
}

struct SetupSteamOffer: View {
    @Environment(Nav.self) private var nav
    var body: some View {
        SetupPage(title: T("setup.steam.offer.title")) {
            BodyText(text: T("setup.steam.offer.body"))
            BodyText(text: T("setup.steam.offer.note"), secondary: true)
        } footer: {
            Button(T("setup.steam.offer.skip")) { nav.go("setup.done") }.buttonStyle(SecondaryButtonStyle(large: true))
            Spacer()
            Button(T("setup.steam.offer.install")) { nav.go("setup.steam.installing") }.buttonStyle(PrimaryButtonStyle(large: true))
        }
    }
}

enum SteamInstallState { case installing, restarted, failed }

struct SetupSteamInstall: View {
    @Environment(Nav.self) private var nav
    let state: SteamInstallState

    var body: some View {
        SetupPage(title: state == .failed ? T("setup.steam.failed.title") : T("setup.steam.installing.title"), showIcon: false) {
            VStack(alignment: .leading, spacing: Space.m) {
                StepRow(title: T("setup.steam.step.bottle"), state: .done)
                StepRow(title: T("setup.steam.step.fonts"), state: .done)
                StepRow(title: T("setup.steam.step.download"), state: .done)
                StepRow(title: T("setup.steam.step.install"), state: .done)
                StepRow(title: T("setup.steam.step.firstStart"), state: state == .failed ? .failed : .now,
                        detail: state == .failed ? nil : T("setup.steam.firstStart.note") + " " + T("setup.steam.elapsed", "7 minutes"))
            }
            if state == .installing || state == .restarted {
                ProgressBar(value: state == .restarted ? 0.71 : 0.38).padding(.top, Space.s)
            }
            if state == .restarted {
                Banner(.info, title: T("setup.steam.restarted"))
            }
            if state == .failed {
                Banner(.error, title: T("setup.steam.failed.body", T("setup.steam.step.firstStart.doing")), message: T("setup.steam.failed.update")) {
                    Button(T("game.crashed.log")) { nav.go("log.sheet") }.buttonStyle(SecondaryButtonStyle())
                }
            }
        } footer: {
            if state == .failed {
                Button(T("setup.steam.failed.skip")) { nav.go("setup.done") }.buttonStyle(SecondaryButtonStyle(large: true))
                Spacer()
                Button(T("setup.steam.failed.retry")) { nav.go("setup.steam.installing") }.buttonStyle(PrimaryButtonStyle(large: true))
            } else {
                Button(T("setup.engine.cancel")) { nav.go("setup.steam.offer") }.buttonStyle(SecondaryButtonStyle(large: true))
                Spacer()
            }
        }
    }
}

struct SetupSteamSignIn: View {
    @Environment(Nav.self) private var nav
    let macSteamOpen: Bool
    var body: some View {
        SetupPage(title: T("setup.steam.signIn.title")) {
            BodyText(text: T("setup.steam.signIn.body"))
            HStack(spacing: Space.s) {
                ProgressView().controlSize(.small)
                Text(T("setup.steam.signIn.waiting")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            }
            if macSteamOpen {
                Banner(.warning, title: T("macSteam.warning")) {
                    Button(T("macSteam.quit")) { nav.go("setup.steam.signIn") }.buttonStyle(SecondaryButtonStyle())
                }
            }
        } footer: {
            Button(T("setup.steam.signIn.later")) { nav.go("setup.done") }.buttonStyle(SecondaryButtonStyle(large: true))
            Spacer()
            Button(T("setup.steam.signIn.show")) { nav.go("setup.done") }.buttonStyle(PrimaryButtonStyle(large: true))
        }
    }
}

struct SetupDone: View {
    @Environment(Nav.self) private var nav
    var body: some View {
        SetupPage(title: T("setup.done.title")) {
            BodyText(text: T("setup.done.body"))
        } footer: {
            Spacer()
            Button(T("setup.done.open")) { nav.go("library.loaded") }.buttonStyle(PrimaryButtonStyle(large: true))
        }
    }
}

struct DiskImageWindow: View {
    var body: some View {
        WindowFrame(title: "tannin") {
            VStack(spacing: Space.xl) {
                HStack(spacing: Space.xxxl) {
                    VStack(spacing: Space.s) { AppIcon(size: Size.appIconSetup); Text("tannin").font(TypeStyle.body) }
                    Image(systemName: "arrow.right").font(.system(size: Size.iconLarge * 0.6, weight: .semibold)).foregroundStyle(Palette.textSecondary.color)
                    VStack(spacing: Space.s) {
                        Image(systemName: "folder.fill").font(.system(size: Size.appIconSetup * 0.8)).foregroundStyle(Palette.statusInfo.color)
                            .frame(width: Size.appIconSetup, height: Size.appIconSetup)
                        Text("Applications").font(TypeStyle.body)
                    }
                }
                .padding(.top, Space.xl)
                VStack(alignment: .leading, spacing: Space.s) {
                    step(1, T("dmg.step1")); step(2, T("dmg.step2")); step(3, T("dmg.step3"))
                }
                .padding(Space.l)
                .background(RoundedRectangle(cornerRadius: Radius.l).fill(Palette.surfaceRaised.color))
            }
            .padding(Space.xl)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func step(_ n: Int, _ text: String) -> some View {
        HStack(alignment: .top, spacing: Space.s) {
            Text("\(n)").font(TypeStyle.headline).foregroundStyle(Palette.onAccent.color)
                .frame(width: Size.stepMarker, height: Size.stepMarker).background(Circle().fill(Palette.accentFill.color))
            BodyText(text: text)
        }
    }
}

struct OpenAnywayGuide: View {
    var body: some View {
        WindowFrame(title: T("openAnyway.title")) {
            VStack(alignment: .leading, spacing: Space.l) {
                Text(T("openAnyway.title")).font(TypeStyle.largeTitle)
                BodyText(text: T("openAnyway.why"), secondary: true)
                ForEach(Array(["openAnyway.s1", "openAnyway.s2", "openAnyway.s3", "openAnyway.s4"].enumerated()), id: \.offset) { i, key in
                    HStack(alignment: .top, spacing: Space.m) {
                        Text("\(i + 1)").font(TypeStyle.headline).foregroundStyle(Palette.onAccent.color)
                            .frame(width: Size.stepMarker, height: Size.stepMarker).background(Circle().fill(Palette.accentFill.color))
                        BodyText(text: T(key))
                    }
                }
                BodyText(text: T("openAnyway.after"))
                Banner(.warning, title: T("openAnyway.managed"))
                Spacer()
            }
            .padding(Space.xxl)
        }
    }
}
