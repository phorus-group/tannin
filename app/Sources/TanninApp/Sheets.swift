import SwiftUI
import TanninKit
import UniformTypeIdentifiers

struct AddGameSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var file: URL?
    @State private var bottleName = ""
    @State private var choosing = false
    @State private var problem: String?
    @State private var adding = false

    var body: some View {
        @Bindable var model = model
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("addGame.title")).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            Picker("", selection: $model.addGameTab) {
                Text(T("addGame.tab.list")).tag(0)
                Text(T("addGame.tab.program")).tag(1)
            }
            .pickerStyle(.segmented).labelsHidden()
            if model.addGameTab == 0 { list } else { program }
            HStack {
                Spacer()
                Button(T("addGame.cancel")) { dismiss() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                if model.addGameTab == 1 {
                    Button(T("addGame.program.add")) { add() }.buttonStyle(PrimaryButtonStyle()).disabled(file == nil || adding).keyboardShortcut(.defaultAction)
                }
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidthWide, height: 560)
        .background(Palette.surfaceRaised.color)
        .onAppear(perform: takePendingFile)
        .onChange(of: model.pendingProgramFile) { _, _ in takePendingFile() }
    }

    private func takePendingFile() {
        guard let pending = model.pendingProgramFile else { return }
        file = pending
        model.pendingProgramFile = nil
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: Space.s) {
            HStack(spacing: Space.s) {
                Image(systemName: "magnifyingglass").foregroundStyle(Palette.textSecondary.color).accessibilityHidden(true)
                TextField(T("addGame.search"), text: $query).textFieldStyle(.plain)
            }
            .padding(.horizontal, Space.m)
            .frame(minHeight: Size.buttonHeight)
            .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.surface.color))
            .overlay(RoundedRectangle(cornerRadius: Radius.m).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
            Text(T("addGame.search.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            List(model.catalog.filter { query.isEmpty || $0.title.localizedCaseInsensitiveContains(query) }, id: \.id) { entry in
                row(entry)
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .background(Palette.surface.color)
            .clipShape(RoundedRectangle(cornerRadius: Radius.l))
            .overlay(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(Palette.separator.color, lineWidth: Stroke.hairline))
            .padding(.top, Space.xs)
        }
    }

    private func row(_ entry: GameDBEntry) -> some View {
        let compat = AppModel.compat(entry)
        let owned = entry.steam_appid.flatMap { model.game($0) } != nil
        let kernel = entry.status == "blocked-anticheat"
        return HStack(spacing: Space.m) {
            Cover(name: entry.title, hue: Double((entry.steam_appid ?? 0) % 997) / 997, appid: entry.steam_appid, width: Size.listCover.width, height: Size.listCover.height, dimmed: kernel)
            VStack(alignment: .leading, spacing: Space.xs) {
                Text(entry.title).font(TypeStyle.headline)
                StatusBadge(compat: compat, opensOnClick: false)
                if !antiCheat(entry, kernel: kernel).isEmpty {
                    Text(antiCheat(entry, kernel: kernel)).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            }
            Spacer()
            if owned {
                Text(T("addGame.row.owned")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            } else if !kernel, let appid = entry.steam_appid {
                Button(T("addGame.row.store")) { model.openStorePage(appid) }.buttonStyle(SecondaryButtonStyle())
            }
            if entry.steam_appid != nil {
                Image(systemName: "chevron.right").foregroundStyle(Palette.textSecondary.color).accessibilityHidden(true)
            }
        }
        .padding(.vertical, Space.xs)
        .contentShape(Rectangle())
        .onTapGesture { if let appid = entry.steam_appid { model.openFromAddGame(appid) } }
        .accessibilityAction { if let appid = entry.steam_appid { model.openFromAddGame(appid) } }
    }

    private func antiCheat(_ entry: GameDBEntry, kernel: Bool) -> String {
        guard let name = entry.anticheat?.names.first else { return T("addGame.row.anticheat.none") }
        return kernel ? T("addGame.row.anticheat.kernel", name) : T("addGame.row.anticheat.user", name)
    }

    private var program: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("addGame.program.body")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
            VStack(spacing: Space.s) {
                Button(T("addGame.program.choose")) { choosing = true }.buttonStyle(SecondaryButtonStyle())
                Text(file?.lastPathComponent ?? T("addGame.program.drop")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(RoundedRectangle(cornerRadius: Radius.l).strokeBorder(Palette.separator.color, style: StrokeStyle(lineWidth: Stroke.hairline, dash: [Space.xs])))
            .onDrop(of: [.fileURL], isTargeted: nil) { providers in
                _ = providers.first?.loadObject(ofClass: URL.self) { url, _ in
                    if let url { Task { @MainActor in file = url } }
                }
                return true
            }
            Picker(T("addGame.program.bottle"), selection: $bottleName) {
                Text(T("addGame.program.newBottle")).tag("")
                ForEach(model.bottles, id: \.name) { Text($0.name).tag($0.name) }
            }
            if adding {
                HStack(spacing: Space.s) {
                    ProgressView().controlSize(.small)
                    Text(T("bottle.new.creating")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            }
            if let problem {
                Banner(.error, title: T("bottle.new.failed"), message: problem)
            }
            Spacer()
        }
        .fileImporter(isPresented: $choosing, allowedContentTypes: BottlePage.programTypes) { result in
            if case .success(let url) = result { file = url }
        }
    }

    private func add() {
        guard let file else { return }
        let name = bottleName.isEmpty ? BottleStore.freeName(BottleStore.safeName(fromTitle: file.deletingPathExtension().lastPathComponent),
                                                             taken: Set(model.bottles.map(\.name))) : bottleName
        problem = nil
        Task {
            if bottleName.isEmpty {
                adding = true
                problem = await model.createBottleProblem(name: name, windows: .win10)
                adding = false
                guard problem == nil else { return }
            }
            if let bottle = model.bottles.first(where: { $0.name == name }) { model.addProgram(file, to: bottle) }
            dismiss()
        }
    }
}

struct NewBottleSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var windows: WindowsVersion = .win10
    @State private var creating = false
    @State private var problem: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("bottle.new.title")).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            Form {
                TextField(T("bottle.new.name"), text: $name)
                Picker(T("bottle.new.windows"), selection: $windows) {
                    ForEach([WindowsVersion.win10, .win11, .win7], id: \.self) { Text(windowsName($0)).tag($0) }
                }
            }
            if creating {
                HStack(spacing: Space.s) {
                    ProgressView().controlSize(.small)
                    Text(T("bottle.new.creating")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color)
                }
            }
            if let problem {
                Banner(.error, title: T("bottle.new.failed"), message: problem)
            }
            HStack {
                Spacer()
                Button(T("addGame.cancel")) { dismiss() }.buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                Button(T("bottle.new.create")) {
                    creating = true
                    problem = nil
                    Task {
                        problem = await model.createBottleProblem(name: name, windows: windows)
                        creating = false
                        if problem == nil { dismiss() }
                    }
                }
                .buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
                .disabled(creating || BottleStore.nameProblem(name) != nil)
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidthSmall)
        .background(Palette.surfaceRaised.color)
    }
}

struct FriendsSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("friends.title")).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            ForEach(Array(["friends.s1", "friends.s2", "friends.s3", "friends.s4", "friends.s5"].enumerated()), id: \.offset) { index, key in
                HStack(alignment: .top, spacing: Space.m) {
                    Text("\(index + 1)").font(TypeStyle.callout.weight(.semibold)).foregroundStyle(Palette.onAccent.color)
                        .frame(width: Size.stepMarker, height: Size.stepMarker)
                        .background(Circle().fill(Palette.accentFill.color))
                    Text(T(key)).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                }
            }
            HStack {
                Spacer()
                Button(T("friends.done")) { dismiss() }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidth)
        .background(Palette.surfaceRaised.color)
    }
}

struct LogSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("log.title", model.logTitle ?? model.logSubject ?? "")).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            ScrollViewReader { proxy in
                ScrollView {
                    Text(model.logText.isEmpty ? T("log.empty") : model.logText).font(TypeStyle.mono).textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(Space.m)
                    Color.clear.frame(height: 1).id("end")
                }
                .frame(height: Size.logHeight)
                .background(RoundedRectangle(cornerRadius: Radius.m).fill(Palette.surface.color))
                .onAppear { proxy.scrollTo("end") }
            }
            Text(T("log.report.hint")).font(TypeStyle.callout).foregroundStyle(Palette.textSecondary.color).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: Space.s) {
                Button(T("log.copy")) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(model.logText, forType: .string)
                }
                .buttonStyle(SecondaryButtonStyle())
                Button(T("log.save")) { save() }.buttonStyle(SecondaryButtonStyle())
                Button(T("log.report")) { model.reportProblem() }.buttonStyle(SecondaryButtonStyle())
                Spacer()
                Button(T("log.close")) { dismiss() }.buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction)
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidthLog)
        .background(Palette.surfaceRaised.color)
    }

    private func save() {
        let panel = NSSavePanel()
        panel.nameFieldStringValue = "\(model.logSubject ?? "tannin").log"
        if panel.runModal() == .OK, let url = panel.url { try? model.logText.write(to: url, atomically: true, encoding: .utf8) }
    }
}

struct ProgramChoiceSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var chosen = ""
    @State private var choosing = false

    var body: some View {
        let choice = model.programChoice
        let bottle = choice.flatMap { c in model.bottles.first { $0.name == c.bottle } }
        VStack(alignment: .leading, spacing: Space.l) {
            Text(T("addGame.program.pick.title")).font(TypeStyle.title).accessibilityAddTraits(.isHeader)
            if choice?.files.isEmpty == true {
                Text(T("addGame.program.pick.none")).font(TypeStyle.body).fixedSize(horizontal: false, vertical: true)
                Button(T("addGame.program.choose")) { choosing = true }.buttonStyle(SecondaryButtonStyle())
            } else {
                Picker("", selection: $chosen) {
                    ForEach(choice?.files ?? [], id: \.self) { Text($0).tag($0) }
                }
                .pickerStyle(.radioGroup).labelsHidden()
            }
            HStack {
                Spacer()
                Button(T("addGame.program.pick.skip")) { model.programChoice = nil; dismiss() }
                    .buttonStyle(SecondaryButtonStyle()).keyboardShortcut(.cancelAction)
                if choice?.files.isEmpty == false {
                    Button(T("addGame.program.pick.add")) {
                        if let bottle { model.pinProgram(bottle.driveC.appending(path: chosen), in: bottle) }
                        model.programChoice = nil
                        dismiss()
                    }
                    .buttonStyle(PrimaryButtonStyle()).keyboardShortcut(.defaultAction).disabled(chosen.isEmpty)
                }
            }
        }
        .padding(Space.xl)
        .frame(width: Size.sheetWidth)
        .background(Palette.surfaceRaised.color)
        .onAppear { chosen = choice?.files.first ?? "" }
        .fileImporter(isPresented: $choosing, allowedContentTypes: BottlePage.programTypes) { result in
            if case .success(let url) = result, let bottle { model.pinProgram(url, in: bottle) }
            model.programChoice = nil
            dismiss()
        }
    }
}
