import Foundation

/// Separates English text the keyboard already inserted from Spanish text typed after it,
/// so a committed translation is never sent back through the ES -> EN engine.
public enum CommittedTextTracker {
    /// Returns the text typed after the most recent whole-word occurrence of `committed`,
    /// or `nil` when `committed` is not present in `beforeInput`.
    public static func pendingText(in beforeInput: String, after committed: String) -> String? {
        guard !committed.isEmpty else { return nil }

        var searchRange = beforeInput.startIndex..<beforeInput.endIndex
        while let match = beforeInput.range(of: committed, options: .backwards, range: searchRange) {
            let startsAtBoundary = match.lowerBound == beforeInput.startIndex
                || !isWordCharacter(beforeInput[beforeInput.index(before: match.lowerBound)])
            let endsAtBoundary = match.upperBound == beforeInput.endIndex
                || !isWordCharacter(beforeInput[match.upperBound])
            if startsAtBoundary && endsAtBoundary {
                return String(beforeInput[match.upperBound...])
            }
            searchRange = beforeInput.startIndex..<match.lowerBound
        }
        return nil
    }

    private static func isWordCharacter(_ character: Character) -> Bool {
        character.isLetter || character.isNumber
    }
}
