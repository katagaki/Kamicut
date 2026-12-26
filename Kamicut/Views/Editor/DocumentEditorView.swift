import SwiftUI

// MARK: - Document Editor View

/// Bridges the CutDocument (ReferenceFileDocument) to the EditorView.
struct DocumentEditorView: View {
    @ObservedObject var document: CutDocument
    @Environment(\.undoManager) private var undoManager

    var body: some View {
        EditorView(editor: document.editorState)
            .onChange(of: undoManager, initial: true) {
                document.editorState.undoManager = undoManager
            }
    }
}
