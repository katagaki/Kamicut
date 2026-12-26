import SwiftUI

// MARK: - Document Editor View

/// Bridges the CutDocument (ReferenceFileDocument) to the EditorView.
struct DocumentEditorView: View {
    @ObservedObject var document: CutDocument
    @Environment(\.undoManager) private var undoManager
    @State private var showsUnreadableLayersAlert = false

    var body: some View {
        EditorView(editor: document.editorState)
            .onChange(of: undoManager, initial: true) {
                document.editorState.undoManager = undoManager
            }
            .onAppear { showsUnreadableLayersAlert = document.hasUnreadableLayers }
            .alert("Document.UnreadableLayers", isPresented: $showsUnreadableLayersAlert) {
                Button(role: .close) {}
            } message: {
                Text("Document.UnreadableLayers.Message")
            }
    }
}
