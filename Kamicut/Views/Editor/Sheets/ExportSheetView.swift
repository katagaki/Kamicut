import SwiftUI

// MARK: - Export Sheet View

struct ExportSheetView: View {
    @Bindable var editor: EditorState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isInspectorPresentation) private var isInspector

    @State private var exportFailed = false

    private let renderer = CircleCutRenderer()

    var body: some View {
        NavigationStack {
            exportContent
                .toolbarRole(.navigationStack)
                .navigationBarBackButtonHidden(isInspector)
        }
    }

    private var exportContent: some View {
        Form {
                Section {
                    HStack {
                        Spacer()
                        if let preview = renderer.render(document: editor.document) {
                            Image(uiImage: preview)
                                .resizable()
                                .scaledToFit()
                                .frame(maxHeight: 200)
                                .cornerRadius(4)
                        }
                        Spacer()
                    }
                    .listRowBackground(Color.clear)
                }

                Section {
                    Button {
                        export()
                    } label: {
                        HStack {
                            Spacer()
                            Label("Export.Export", systemImage: "square.and.arrow.up")
                                .fontWeight(.semibold)
                            Spacer()
                        }
                    }
                }

                Section("Export.Format") {
                    Picker("Export.FileFormat", selection: $editor.document.exportSettings.format) {
                        ForEach(ExportFormat.allCases) { format in
                            Text(format.localizedName).tag(format)
                        }
                    }
                    .pickerStyle(.segmented)

                    if editor.document.exportSettings.format == .jpg {
                        HStack {
                            Text("Export.JpegQuality")
                            Spacer()
                            Text("\(Int(editor.document.exportSettings.jpegQuality * 100))%")
                                .foregroundColor(.secondary)
                        }
                        Slider(value: $editor.document.exportSettings.jpegQuality, in: 0.1...1.0, step: 0.05)
                    }
                }

                Section("Export.ColorMode") {
                    Picker("Export.ColorMode", selection: $editor.document.exportSettings.colorMode) {
                        ForEach(ExportColorMode.allCases) { mode in
                            Text(mode.localizedName).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Export.Resolution") {
                    Picker("Export.Resolution", selection: $editor.document.exportSettings.resolution) {
                        ForEach(ExportResolution.allCases) { res in
                            Text(res.label).tag(res)
                        }
                    }
                    .pickerStyle(.inline)
                    .labelsHidden()
                }
            }
        .listSectionSpacing(.compact)
        .environment(\.defaultMinListRowHeight, 0)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(String(localized: "Toolbar.Export"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .close) { dismiss() }
            }
        }
        .alert("Export.Failed", isPresented: $exportFailed) {
            Button(role: .close) {}
        }
    }

    private func export() {
        guard let image = renderer.render(document: editor.document) else { return }
        let settings = editor.exportSettings
        let circleName = editor.document.circleName
            .components(separatedBy: CharacterSet(charactersIn: "/:")).joined(separator: "-")
        let name = circleName.isEmpty ? String(localized: "Projects.Untitled") : circleName
        let url = URL.temporaryDirectory.appending(path: "\(name).\(settings.format.fileExtension)")
        do {
            try renderer.encodedData(for: image, settings: settings).write(to: url)
        } catch {
            exportFailed = true
            return
        }

        let activityController = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = windowScene.windows.first?.rootViewController {
            var presenter = root
            while let presented = presenter.presentedViewController {
                presenter = presented
            }
            activityController.popoverPresentationController?.sourceView = presenter.view
            presenter.present(activityController, animated: true)
        }
    }
}
