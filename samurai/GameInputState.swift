
import Foundation

// MARK: - Move Direction

enum MoveDirection {
    case left
    case right
    case none
}

// MARK: - Game Input State (SwiftUI → SpriteKit bridge)

@Observable
final class GameInputState {
    var moveDirection: MoveDirection = .none
    var jumpPressed: Bool = false
    var attackPressed: Bool = false
}
