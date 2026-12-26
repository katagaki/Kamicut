import SwiftUI

// MARK: - Template Picker View

struct TemplatePickerView: View {
    var editor: EditorState
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isInspectorPresentation) private var isInspector

    @State private var editingTemplate: CircleCutTemplate

    init(editor: EditorState) {
        self.editor = editor
        _editingTemplate = State(initialValue: editor.document.template)
    }

    /// The inspector edits the document directly; the sheet edits a draft until it is confirmed.
    private var template: Binding<CircleCutTemplate> {
        isInspector
            ? Binding(get: { editor.document.template }, set: { editor.document.template = $0 })
            : $editingTemplate
    }

    var body: some View {
        if isInspector {
            templateContent
        } else {
            NavigationStack {
                templateContent
                    .toolbarRole(.navigationStack)
            }
        }
    }

    private var templateContent: some View {
        Form {
                Section("Template.PredefinedTemplates") {
                    ForEach(CircleCutTemplate.predefined) { tmpl in
                        templateRow(tmpl)
                    }
                    templateRow(.custom)
                }

                Section("Template.CanvasSize") {
                    PixelFieldRow(title: "Common.Width", value: template.canvasSize.width)
                    PixelFieldRow(title: "Common.Height", value: template.canvasSize.height)
                }

                Section("Template.Border") {
                    PixelFieldRow(title: "Template.Outer", value: template.outerBorderThickness)
                    ColorPickerRow(
                        title: String(localized: "Common.Color"),
                        color: template.outerBorderColor
                    )
                    PixelFieldRow(title: "Template.Inner", value: template.innerBorderThickness)
                    ColorPickerRow(
                        title: String(localized: "Common.Color"),
                        color: template.innerBorderColor
                    )
                }

                Section("Template.TextArea") {
                    Toggle("Template.EnableTextArea", isOn: template.textAreaEnabled)
                    if template.wrappedValue.textAreaEnabled {
                        Picker("Common.Position", selection: template.textAreaPosition) {
                            ForEach(TextAreaPosition.allCases, id: \.self) { pos in
                                Text(pos.localizedName).tag(pos)
                            }
                        }
                        PixelFieldRow(title: "Common.Height", value: template.textAreaHeight)
                        Toggle("Template.TransparentBackground", isOn: template.textAreaTransparent)
                    }
                }

                Section("Template.CheckboxArea") {
                    Toggle("Template.EnableCheckboxArea", isOn: template.checkboxAreaEnabled)
                    if template.wrappedValue.checkboxAreaEnabled {
                        PixelFieldRow(title: "Common.Width", value: template.checkboxAreaSize.width)
                        PixelFieldRow(title: "Common.Height", value: template.checkboxAreaSize.height)
                    }
                }

                // Header Font
                Section("Template.HeaderFont") {
                    FontPickerRow(
                        selectedFontName: template.headerFontName,
                        label: String(localized: "Common.Font")
                    )
                }
            }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle(String(localized: "Toolbar.Template"))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if !isInspector {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        editor.document.template = editingTemplate
                        dismiss()
                    }
                }
            }
        }
    }

    private func templateRow(_ tmpl: CircleCutTemplate) -> some View {
        Button {
            template.wrappedValue = tmpl
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(tmpl.localizedDisplayName)
                        .foregroundColor(.primary)
                    Text("\(Int(tmpl.canvasSize.width))×\(Int(tmpl.canvasSize.height))px")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                if template.wrappedValue.name == tmpl.name {
                    Image(systemName: "checkmark")
                        .foregroundColor(.accentColor)
                }
            }
        }
    }
}
