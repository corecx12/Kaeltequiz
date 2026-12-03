import SwiftUI
import UniformTypeIdentifiers

struct SaveGameDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }

    var data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let contents = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        data = contents
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct SettingsView: View {
    @EnvironmentObject private var store: GameStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("darkMode") private var darkMode = false

    @State private var exportDocument: SaveGameDocument?
    @State private var showExporter = false
    @State private var showImporter = false
    @State private var pendingImport: SaveFile?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Darstellung") {
                    Toggle(isOn: $darkMode) {
                        Label("Dunkelmodus", systemImage: "moon.fill")
                    }
                }

                Section {
                    Button {
                        startExport()
                    } label: {
                        Label("Spielstand exportieren", systemImage: "square.and.arrow.up")
                    }
                    Button {
                        showImporter = true
                    } label: {
                        Label("Spielstand importieren", systemImage: "square.and.arrow.down")
                    }
                } header: {
                    Text("Spielstand")
                } footer: {
                    Text("Der Spielstand wird automatisch nach jeder Antwort gespeichert. Exportiere ihn zusätzlich in die Dateien-App (z. B. iCloud Drive), damit er auch eine Neuinstallation übersteht.")
                }

                Section {
                    LabeledContent("Fragen", value: "\(store.bank.totalCount)")
                    LabeledContent("Coins", value: "\(store.state.coins)")
                    LabeledContent("Version", value: appVersion)
                    LabeledContent("Releasedatum", value: releaseDate)
                } header: {
                    Text("Info")
                } footer: {
                    Text("by coreCX")
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.top, 8)
                }
            }
            .navigationTitle("Einstellungen")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Fertig") { dismiss() }
                }
            }
            .fileExporter(isPresented: $showExporter,
                          document: exportDocument,
                          contentType: .json,
                          defaultFilename: exportFilename) { result in
                switch result {
                case .success: message = "Spielstand wurde exportiert."
                case .failure(let error): message = "Export fehlgeschlagen: \(error.localizedDescription)"
                }
            }
            .fileImporter(isPresented: $showImporter, allowedContentTypes: [.json]) { result in
                handleImport(result)
            }
            .alert("Spielstand ersetzen?",
                   isPresented: Binding(get: { pendingImport != nil },
                                        set: { if !$0 { pendingImport = nil } }),
                   presenting: pendingImport) { file in
                Button("Ersetzen", role: .destructive) {
                    store.applyImport(file)
                    message = "Spielstand wurde importiert."
                }
                Button("Abbrechen", role: .cancel) { }
            } message: { file in
                Text("Der aktuelle Spielstand wird durch den importierten ersetzt (\(file.state.coins) Coins, exportiert am \(file.exportedAt.formatted(date: .abbreviated, time: .shortened))).")
            }
            .alert(message ?? "",
                   isPresented: Binding(get: { message != nil },
                                        set: { if !$0 { message = nil } })) {
                Button("OK", role: .cancel) { }
            }
        }
        .preferredColorScheme(darkMode ? .dark : .light)
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    /// Wird beim Bauen in die Info.plist geschrieben; sonst Datum der App-Datei.
    private var releaseDate: String {
        if let date = Bundle.main.infoDictionary?["KPReleaseDate"] as? String,
           !date.isEmpty, !date.hasPrefix("$(") {
            return date
        }
        if let url = Bundle.main.executableURL,
           let modified = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate {
            return modified.formatted(date: .numeric, time: .omitted)
        }
        return "–"
    }

    private var exportFilename: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return "Kaelteprofi-Spielstand-\(formatter.string(from: Date()))"
    }

    private func startExport() {
        do {
            exportDocument = SaveGameDocument(data: try store.exportData())
            showExporter = true
        } catch {
            message = "Export fehlgeschlagen: \(error.localizedDescription)"
        }
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            message = "Import fehlgeschlagen: \(error.localizedDescription)"
        case .success(let url):
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            do {
                let data = try Data(contentsOf: url)
                pendingImport = try store.decodeImport(data)
            } catch {
                message = error.localizedDescription
            }
        }
    }
}
