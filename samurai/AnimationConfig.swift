
import SpriteKit

// MARK: - Animation Configuration

struct AnimationConfig {
    // Player frame counts
    static let idleFrames    = 6
    static let runFrames     = 8
    static let jumpFrames    = 9
    static let walkFrames    = 9
    static let attack1Frames = 4
    static let attack2Frames = 5
    static let attack3Frames = 4
    static let hurtFrames    = 3
    static let deadFrames    = 6

    // Player animation timing
    static let idleTimePerFrame: TimeInterval    = 0.12
    static let runTimePerFrame: TimeInterval     = 0.06   // faster run animation
    static let jumpTimePerFrame: TimeInterval    = 0.1
    static let walkTimePerFrame: TimeInterval    = 0.1
    static let attack1TimePerFrame: TimeInterval = 0.08
    static let attack2TimePerFrame: TimeInterval = 0.08
    static let attack3TimePerFrame: TimeInterval = 0.08
    static let hurtTimePerFrame: TimeInterval    = 0.12
    static let deadTimePerFrame: TimeInterval    = 0.15

    // Enemy frame counts
    static let enemyIdleFrames       = 8
    static let enemyRunFrames        = 9
    static let enemyWalkFrames       = 11
    static let enemyJumpFrames       = 11
    static let enemyAttack1Frames    = 6
    static let enemyAttack2Frames    = 4
    static let enemyAttack3Frames    = 5
    static let enemyHurtFrames       = 2
    static let enemyDeadFrames       = 2
    static let enemyRunAttackFrames  = 7

    // Enemy animation timing
    static let enemyIdleTimePerFrame: TimeInterval      = 0.12
    static let enemyRunTimePerFrame: TimeInterval       = 0.08
    static let enemyWalkTimePerFrame: TimeInterval      = 0.1
    static let enemyAttack1TimePerFrame: TimeInterval   = 0.1
    static let enemyAttack2TimePerFrame: TimeInterval   = 0.1
    static let enemyAttack3TimePerFrame: TimeInterval   = 0.1
    static let enemyHurtTimePerFrame: TimeInterval      = 0.15
    static let enemyDeadTimePerFrame: TimeInterval      = 0.3
    static let enemyRunAttackTimePerFrame: TimeInterval = 0.08

    // Physics
    static let moveSpeed: CGFloat       = 280   // faster player movement
    static let jumpImpulse: CGFloat     = 420
    static let gravity: CGFloat         = -15.0
    static let enemyMoveSpeed: CGFloat  = 150   // slightly faster enemy

    // Combat
    static let playerMaxHP: Int   = 100
    static let enemyMaxHP: Int    = 80
    static let playerAttackDmg: Int = 15
    static let enemyAttackDmg: Int  = 10
    static let attackRange: CGFloat = 180
    static let chaseRange: CGFloat  = 800  // wider chase range

    // Physics categories
    static let playerCategory: UInt32 = 0x1 << 0
    static let groundCategory: UInt32 = 0x1 << 1
    static let wallCategory: UInt32   = 0x1 << 2
    static let enemyCategory: UInt32  = 0x1 << 3
}

// MARK: - Texture Cache

final class TextureCache {
    static let shared = TextureCache()
    private var cache: [String: [SKTexture]] = [:]
    private init() {}

    func textures(for name: String, frameCount: Int) -> [SKTexture] {
        if let cached = cache[name] {
            return cached
        }
        let sheet = SKTexture(imageNamed: name)
        sheet.filteringMode = .nearest
        let frameWidth = 1.0 / CGFloat(frameCount)
        var frames: [SKTexture] = []
        for i in 0..<frameCount {
            let rect = CGRect(
                x: CGFloat(i) * frameWidth,
                y: 0,
                width: frameWidth,
                height: 1.0
            )
            let frame = SKTexture(rect: rect, in: sheet)
            frame.filteringMode = .nearest
            frames.append(frame)
        }
        cache[name] = frames
        return frames
    }
}
