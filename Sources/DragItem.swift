import AppKit

// A window move or a selection drag doesn't publish a new drag item. Inspect
// only the generation and type names of the dedicated drag pasteboard.
struct DragItem {
    private let board = NSPasteboard(name:.drag)
    private var generation:Int?
    private var kind:DragKind?

    mutating func begin() {
        generation = board.changeCount
        kind = nil
    }
    mutating func update(held:Bool) -> DragKind? {
        guard held, let start = generation else {
            generation = nil
            kind = nil
            return nil
        }
        if kind == nil, start != board.changeCount {
            kind = Self.classify(board.types ?? [])
        }
        return kind
    }
    static func classify(_ types:[NSPasteboard.PasteboardType]) -> DragKind? {
        if types.contains(.fileURL) || types.contains(NSPasteboard.PasteboardType("com.apple.filepromise")) { return .file }
        let textTypes:[NSPasteboard.PasteboardType] = [.string,.rtf,.html,.URL]
        if types.contains(where:textTypes.contains) { return .text }
        return nil
    }
}
