import SwiftUI

// MARK: - Project Settings View

/// Shows document-level settings: circle info, space number, canvas size, and layout.
struct ProjectSettingsView: View {
    @Bindable var editor: EditorState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isInspectorPresentation) private var isInspector

    var body: some View {
        if isInspector {
            settingsContent
        } else {
            NavigationStack {
                settingsContent
                    .toolbarRole(.navigationStack)
            }
        }
    }

    private var settingsContent: some View {
        Form {
                Section(String(localized: "Document.CircleInfo")) {
                    TextField(String(localized: "Document.CircleName"), text: $editor.document.circleName)
                        .autocorrectionDisabled()
                    TextField(String(localized: "SpaceNumber.Placeholder"), text: $editor.document.spaceNumber.text)
                        .autocorrectionDisabled()
                }

                Section(String(localized: "SpaceNumber.Style")) {
                    Picker(String(localized: "Common.Position"), selection: $editor.document.spaceNumber.position) {
                        ForEach(SpaceNumberPosition.allCases, id: \.self) { pos in
                            Text(pos.localizedName).tag(pos)
                        }
                    }
                    FontPickerRow(
                        selectedFontName: $editor.document.spaceNumber.fontName,
                        label: String(localized: "Common.Font")
                    )
                    HStack {
                        Text("Common.Size")
                        Spacer()
                        Stepper(
                            "\(Int(editor.document.spaceNumber.fontSize)) pt",
                            value: $editor.document.spaceNumber.fontSize,
                            in: 6...72, step: 1
                        )
                    }
                    ColorPickerRow(title: String(localized: "Common.Color"), color: $editor.document.spaceNumber.color)
                }

                Section(String(localized: "Project.CanvasSize")) {
                    PixelFieldRow(title: "Common.Width", value: $editor.document.template.canvasSize.width)
                    PixelFieldRow(title: "Common.Height", value: $editor.document.template.canvasSize.height)
                }

                Section(String(localized: "Layers.OuterOutline")) {
                    PixelFieldRow(title: "Layers.Thickness", value: $editor.document.template.outerBorderThickness)
                    ColorPickerRow(
                        title: String(localized: "Common.Color"),
                        color: $editor.document.template.outerBorderColor
                    )
                }

                Section(String(localized: "Layers.InnerOutline")) {
                    PixelFieldRow(title: "Layers.Thickness", value: $editor.document.template.innerBorderThickness)
                    ColorPickerRow(
                        title: String(localized: "Common.Color"),
                        color: $editor.document.template.innerBorderColor
                    )
                }

                Section(String(localized: "Layers.CheckboxArea")) {
                    Toggle(
                        String(localized: "Layers.CheckboxArea.Enabled"),
                        isOn: $editor.document.template.checkboxAreaEnabled
                    )
                    if editor.document.template.checkboxAreaEnabled {
                        PixelFieldRow(title: "Common.Width", value: $editor.document.template.checkboxAreaSize.width)
                        PixelFieldRow(title: "Common.Height", value: $editor.document.template.checkboxAreaSize.height)
                    }
                }

                Section(String(localized: "Layers.TextArea")) {
                    Toggle(
                        String(localized: "Layers.TextArea.Enabled"),
                        isOn: $editor.document.template.textAreaEnabled
                    )
                    if editor.document.template.textAreaEnabled {
                        Picker(
                        String(localized: "Common.Position"),
                        selection: $editor.document.template.textAreaPosition
                    ) {
                            ForEach(TextAreaPosition.allCases, id: \.self) { pos in
                                Text(pos.localizedName).tag(pos)
                            }
                        }
                        PixelFieldRow(title: "Common.Height", value: $editor.document.template.textAreaHeight)
                        Toggle(
                            String(localized: "Layers.TextArea.Transparent"),
                            isOn: $editor.document.template.textAreaTransparent
                        )
                    }
                }
            }
        .listSectionSpacing(.compact)
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(String(localized: "Document.Title"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .confirm) { dismiss() }
            }
        }
    }
}
