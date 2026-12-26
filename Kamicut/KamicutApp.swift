import SwiftUI

@main
struct KamicutApp: App {

    var body: some Scene {
        DocumentGroup(
            newDocument: CutDocument.init,
            editor: { file in
                DocumentEditorView(document: file.document)
            }
        )
    }
}
