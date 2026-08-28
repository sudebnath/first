import Foundation

/// Broad grouping of keys so different keys can sound different,
/// mirroring how real mechanical switches sound different per key size.
enum KeySoundCategory: CaseIterable {
    case normal
    case space
    case enter
    case backspace
    case modifier
}

extension KeySoundCategory {
    /// Maps a macOS virtual key code (CGKeyCode) to a sound category.
    static func from(keyCode: Int64) -> KeySoundCategory {
        switch keyCode {
        case 49: // Space
            return .space
        case 36, 76: // Return, Keypad Enter
            return .enter
        case 51, 117: // Delete (backspace), Forward Delete
            return .backspace
        case 56, 60, // Shift, Right Shift
             55, 54, // Command, Right Command
             58, 61, // Option, Right Option
             59, 62, // Control, Right Control
             57,     // Caps Lock
             63:     // Function
            return .modifier
        default:
            return .normal
        }
    }
}
