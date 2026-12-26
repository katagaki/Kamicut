import SwiftUI
import PencilKit

// MARK: - Squiggle Editor View

/// Full-screen drawing overlay using PencilKit.
/// Users can draw continuously with pencil or eraser, then confirm to add as a layer.
struct SquiggleEditorView: View {
    var editor: EditorState
    @Environment(\.dismiss) private var dismiss

    @State private var canvasView: PKCanvasView = SquiggleCanvasView()
    @State private var activeTool: SquiggleTool = .pencil
    @State private var strokeColor: Color = .black
    @State private var strokeWidth: CGFloat = 3.0
    @State private var hasStrokes: Bool = false
    @State private var canUndo: Bool = false
    @State private var canRedo: Bool = false
    @State private var backgroundSnapshot: UIImage?

    enum SquiggleTool {
        case pencil
        case eraser
    }

    var body: some View {
        NavigationStack {
            ZStack {
                // Background: snapshot of the current canvas
                if let snapshot = backgroundSnapshot {
                    Image(uiImage: snapshot)
                        .resizable()
                        .scaledToFit()
                        .opacity(0.3)
                        .allowsHitTesting(false)
                }

                SquiggleCanvasRepresentable(
                    canvasView: $canvasView,
                    activeTool: $activeTool,
                    strokeColor: $strokeColor,
                    strokeWidth: $strokeWidth,
                    onDrawingChange: updateUndoState,
                    canvasSize: editor.document.template.canvasSize
                )
            }
            .ignoresSafeArea(.container, edges: .bottom)
            .onAppear {
                let renderer = CircleCutRenderer()
                backgroundSnapshot = renderer.render(document: editor.document)
            }
            .navigationTitle(String(localized: "Squiggle.Title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarRole(.navigationStack)
            .toolbar {
                ToolbarItemGroup(placement: .topBarLeading) {
                    Button(role: .cancel) { dismiss() }

                    Button {
                        canvasView.undoManager?.undo()
                        updateUndoState()
                    } label: {
                        Image(systemName: "arrow.uturn.backward")
                    }
                    .disabled(!canUndo)

                    Button {
                        canvasView.undoManager?.redo()
                        updateUndoState()
                    } label: {
                        Image(systemName: "arrow.uturn.forward")
                    }
                    .disabled(!canRedo)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        confirmDrawing()
                    }
                    .disabled(!hasStrokes)
                }
                ToolbarItemGroup(placement: .bottomBar) {
                    toolSelector
                }
            }
        }
    }

    // MARK: - Tool Selector

    private var toolSelector: some View {
        HStack(spacing: 20) {
            Spacer(minLength: 0)
            Button {
                activeTool = .pencil
            } label: {
                Image(systemName: "pencil.tip")
                    .font(.title2)
                    .foregroundStyle(activeTool == .pencil ? Color.accentColor : .secondary)
            }

            Button {
                activeTool = .eraser
            } label: {
                Image(systemName: "eraser")
                    .font(.title2)
                    .foregroundStyle(activeTool == .eraser ? Color.accentColor : .secondary)
            }

            Divider().frame(height: 24)

            ColorPicker("", selection: $strokeColor, supportsOpacity: true)
                .labelsHidden()

            Divider().frame(height: 24)

            HStack(spacing: 8) {
                Image(systemName: "lineweight")
                    .foregroundStyle(.secondary)
                Slider(value: $strokeWidth, in: 1...20, step: 0.5)
                    .frame(width: 100)
            }

            Spacer(minLength: 0)
        }
    }

    // MARK: - Undo

    private func updateUndoState() {
        hasStrokes = !canvasView.drawing.strokes.isEmpty
        canUndo = canvasView.undoManager?.canUndo ?? false
        canRedo = canvasView.undoManager?.canRedo ?? false
    }

    // MARK: - Confirm

    private func confirmDrawing() {
        let drawing = canvasView.drawing
        guard !drawing.strokes.isEmpty else { return }

        let bounds = drawing.bounds
        let lightTraits = UITraitCollection(userInterfaceStyle: .light)
        var image: UIImage!
        lightTraits.performAsCurrent {
            let drawingScale = UITraitCollection.current.displayScale
            image = drawing.image(from: bounds, scale: drawingScale)
        }
        editor.addOverlayImage(image)
        dismiss()
    }
}

// MARK: - PencilKit Canvas Representable

/// Keeps stroke undo separate from the document's undo manager.
final class SquiggleCanvasView: PKCanvasView {
    private let strokeUndoManager = UndoManager()

    override var undoManager: UndoManager? { strokeUndoManager }
}

struct SquiggleCanvasRepresentable: UIViewRepresentable {
    @Binding var canvasView: PKCanvasView
    @Binding var activeTool: SquiggleEditorView.SquiggleTool
    @Binding var strokeColor: Color
    @Binding var strokeWidth: CGFloat
    let onDrawingChange: () -> Void
    let canvasSize: CGSize

    func makeCoordinator() -> Coordinator {
        Coordinator(onDrawingChange: onDrawingChange)
    }

    func makeUIView(context: Context) -> PKCanvasView {
        canvasView.overrideUserInterfaceStyle = .light
        canvasView.backgroundColor = .clear
        canvasView.isOpaque = false
        canvasView.drawingPolicy = .anyInput
        canvasView.contentSize = canvasSize
        canvasView.minimumZoomScale = 0.5
        canvasView.maximumZoomScale = 4.0
        canvasView.tool = makeTool()
        canvasView.delegate = context.coordinator
        return canvasView
    }

    func updateUIView(_ uiView: PKCanvasView, context: Context) {
        uiView.tool = makeTool()
    }

    private func makeTool() -> PKTool {
        switch activeTool {
        case .pencil:
            let lightTraits = UITraitCollection(userInterfaceStyle: .light)
            let resolvedColor = UIColor(strokeColor).resolvedColor(with: lightTraits)
            return PKInkingTool(.pen, color: resolvedColor, width: strokeWidth)
        case .eraser:
            return PKEraserTool(.bitmap)
        }
    }

    // MARK: - Coordinator

    class Coordinator: NSObject, PKCanvasViewDelegate {
        let onDrawingChange: () -> Void

        init(onDrawingChange: @escaping () -> Void) {
            self.onDrawingChange = onDrawingChange
        }

        func canvasViewDrawingDidChange(_ canvasView: PKCanvasView) {
            onDrawingChange()
        }
    }
}
