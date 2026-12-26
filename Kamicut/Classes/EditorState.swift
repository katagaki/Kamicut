import SwiftUI
import Observation

// MARK: - Editor State

@Observable
@MainActor
final class EditorState {

    // MARK: Document State

    var document: EditorDocument = EditorDocument() {
        didSet { registerUndo(from: oldValue) }
    }

    // MARK: Selection State

    var selectedImageID: UUID?
    var selectedTextID: UUID?
    var selectedShapeID: UUID?

    // MARK: UI State

    var showTemplatePicker: Bool = false
    var showProjectSettings: Bool = false
    var showExportSheet: Bool = false
    var showLayerManager: Bool = false
    var showSquiggleEditor: Bool = false

    // MARK: Undo

    @ObservationIgnored weak var undoManager: UndoManager?
    @ObservationIgnored private var lastUndoStep: UndoStep?

    // MARK: - Bleed

    var bleedOption: BleedOption {
        get { document.bleedOption }
        set { document.bleedOption = newValue }
    }

    // MARK: - Background Color

    func setBackgroundColor(_ color: Color) {
        document.backgroundColor = CodableColor(color: color)
    }

    func removeBackgroundColor() {
        document.backgroundColor = nil
    }

    // MARK: - Background Image

    func setBackgroundImage(_ image: UIImage) {
        guard let data = image.pngData() else { return }
        document.backgroundImage = ImageElement(imageData: data, isBackground: true)
    }

    func removeBackgroundImage() {
        document.backgroundImage = nil
    }

    // MARK: - Overlay Images

    func addOverlayImage(_ image: UIImage) {
        guard let data = image.pngData() else { return }
        let element = ImageElement(imageData: data, isBackground: false)
        document.layers.append(.image(element))
        selectedImageID = element.id
        selectedTextID = nil
        selectedShapeID = nil
    }

    // MARK: - Text Elements

    func addTextElement() -> UUID {
        var element = TextElement()
        element.content = String(localized: "DefaultText.Content")
        element.position = CGPoint(x: 0.5, y: 0.5)
        document.layers.append(.text(element))
        selectedTextID = element.id
        selectedImageID = nil
        selectedShapeID = nil
        return element.id
    }

    // MARK: - Shape Elements

    func addShapeElement(_ kind: ShapeKind) -> UUID {
        // Default to a visually square shape on the canvas
        let canvas = document.template.canvasSize
        let sideInPoints: CGFloat = min(canvas.width, canvas.height) * 0.2
        let normalizedW = sideInPoints / canvas.width
        let normalizedH = sideInPoints / canvas.height
        var element = ShapeElement(shapeKind: kind)
        element.size = CGSize(width: normalizedW, height: normalizedH)
        document.layers.append(.shape(element))
        selectedShapeID = element.id
        selectedImageID = nil
        selectedTextID = nil
        return element.id
    }

    // MARK: - Layer Management

    func removeLayer(id: UUID) {
        document.layers.removeAll { $0.id == id }
        if selectedImageID == id { selectedImageID = nil }
        if selectedTextID == id { selectedTextID = nil }
        if selectedShapeID == id { selectedShapeID = nil }
    }

    func renameLayer(id: UUID, name: String) {
        guard let index = document.layers.firstIndex(where: { $0.id == id }) else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let newName: String? = trimmed.isEmpty ? nil : trimmed
        switch document.layers[index] {
        case .image(var img):
            img.customName = newName
            document.layers[index] = .image(img)
        case .text(var txt):
            txt.customName = newName
            document.layers[index] = .text(txt)
        case .shape(var shp):
            shp.customName = newName
            document.layers[index] = .shape(shp)
        }
    }

    var selectedLayerLabel: String {
        let id = selectedTextID ?? selectedShapeID ?? selectedImageID
        guard let id, let layer = document.layers.first(where: { $0.id == id }) else { return "" }
        return layer.label
    }

    func selectLayer(id: UUID) {
        guard let layer = document.layers.first(where: { $0.id == id }) else { return }
        selectedImageID = nil
        selectedTextID = nil
        selectedShapeID = nil
        switch layer {
        case .image:
            selectedImageID = id
        case .text:
            selectedTextID = id
        case .shape:
            selectedShapeID = id
        }
    }

    func moveLayers(from source: IndexSet, to destination: Int) {
        document.layers.move(fromOffsets: source, toOffset: destination)
    }

    // MARK: - Space Number

    var spaceNumber: SpaceNumberInfo {
        get { document.spaceNumber }
        set { document.spaceNumber = newValue }
    }

    // MARK: - Export Settings

    var exportSettings: ExportSettings {
        get { document.exportSettings }
        set { document.exportSettings = newValue }
    }

    // MARK: - Undo

    private final class UndoStep {
        let document: EditorDocument
        var layerIDs: [UUID] = []
        var lastChange: Date = .distantPast

        init(document: EditorDocument) {
            self.document = document
        }
    }

    private func registerUndo(from previous: EditorDocument) {
        guard let undoManager, document != previous else { return }
        let layerIDs = document.layers.map(\.id)
        let step: UndoStep
        // Re-registering a merged step on every change is what marks the document as edited for autosave.
        if !undoManager.isUndoing, !undoManager.isRedoing, let last = lastUndoStep,
           last.layerIDs == layerIDs, Date().timeIntervalSince(last.lastChange) < 0.5 {
            undoManager.removeAllActions(withTarget: last)
            step = last
        } else {
            step = UndoStep(document: previous)
        }
        step.layerIDs = layerIDs
        step.lastChange = Date()
        lastUndoStep = step
        undoManager.registerUndo(withTarget: step) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.restore(step)
            }
        }
    }

    private func restore(_ step: UndoStep) {
        document = step.document
        lastUndoStep = nil
        let layerIDs = Set(document.layers.map(\.id))
        if let id = selectedImageID, !layerIDs.contains(id) { selectedImageID = nil }
        if let id = selectedTextID, !layerIDs.contains(id) { selectedTextID = nil }
        if let id = selectedShapeID, !layerIDs.contains(id) { selectedShapeID = nil }
    }
}
