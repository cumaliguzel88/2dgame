
import SpriteKit

// MARK: - Enemy State

enum EnemyState {
    case idle
    case run
    case attack
    case hurt
    case dead
}

// MARK: - Enemy Node

final class EnemyNode: SKSpriteNode {

    // State
    private(set) var currentState: EnemyState = .idle
    var isOnGround: Bool = false
    var hp: Int
    private var isAnimating: Bool = false
    private var attackIndex: Int = 0
    private(set) var isDead: Bool = false
    private var canAttack: Bool = true
    private var lastAttackTime: TimeInterval = 0

    // The absolute scale applied by GameScene (e.g. 2.0)
    // We need this to flip correctly after setScale is called externally
    var nodeScale: CGFloat = 1.0

    // Textures
    private let idleTextures:      [SKTexture]
    private let runTextures:       [SKTexture]
    private let attack1Textures:   [SKTexture]
    private let attack2Textures:   [SKTexture]
    private let attack3Textures:   [SKTexture]
    private let hurtTextures:      [SKTexture]
    private let deadTextures:      [SKTexture]
    private let runAttackTextures: [SKTexture]

    // HP Bar
    private let hpBarBG: SKSpriteNode
    private let hpBarFill: SKSpriteNode
    private let hpBarWidth: CGFloat = 60
    private let hpBarHeight: CGFloat = 6

    // Action keys
    private let animActionKey = "enemyAnimation"

    // MARK: Init

    init() {
        hp = AnimationConfig.enemyMaxHP

        // Pre-load textures
        idleTextures      = TextureCache.shared.textures(for: "enemyIdle",       frameCount: AnimationConfig.enemyIdleFrames)
        runTextures       = TextureCache.shared.textures(for: "enemyRun",        frameCount: AnimationConfig.enemyRunFrames)
        attack1Textures   = TextureCache.shared.textures(for: "enemyAttack_1",   frameCount: AnimationConfig.enemyAttack1Frames)
        attack2Textures   = TextureCache.shared.textures(for: "enemyAttack_2",   frameCount: AnimationConfig.enemyAttack2Frames)
        attack3Textures   = TextureCache.shared.textures(for: "enemyAttack_3",   frameCount: AnimationConfig.enemyAttack3Frames)
        hurtTextures      = TextureCache.shared.textures(for: "enemyHurt",       frameCount: AnimationConfig.enemyHurtFrames)
        deadTextures      = TextureCache.shared.textures(for: "enemyDead",       frameCount: AnimationConfig.enemyDeadFrames)
        runAttackTextures = TextureCache.shared.textures(for: "enemyRun+Attack", frameCount: AnimationConfig.enemyRunAttackFrames)

        let firstFrame = idleTextures.first ?? SKTexture(imageNamed: "enemyIdle")
        let size = CGSize(width: 128, height: 128)
        
        // HP Bar
        hpBarBG = SKSpriteNode(color: .darkGray, size: CGSize(width: hpBarWidth, height: hpBarHeight))
        hpBarFill = SKSpriteNode(color: .green, size: CGSize(width: hpBarWidth, height: hpBarHeight))

        super.init(texture: firstFrame, color: .clear, size: size)

        self.name = "enemy"
        self.zPosition = 10

        // Physics body
        let bodySize = CGSize(width: size.width * 0.35, height: size.height * 0.8)
        let body = SKPhysicsBody(rectangleOf: bodySize, center: CGPoint(x: 0, y: bodySize.height * 0.05))
        body.isDynamic = true
        body.allowsRotation = false
        body.friction = 0.3
        body.restitution = 0
        body.linearDamping = 0.1
        body.categoryBitMask = AnimationConfig.enemyCategory
        body.contactTestBitMask = AnimationConfig.groundCategory
        body.collisionBitMask = AnimationConfig.groundCategory | AnimationConfig.wallCategory
        self.physicsBody = body

        // Setup HP bar (closer to head)
        hpBarBG.position = CGPoint(x: 0, y: size.height / 2 - 20)
        hpBarBG.zPosition = 20
        addChild(hpBarBG)

        hpBarFill.anchorPoint = CGPoint(x: 0, y: 0.5)
        hpBarFill.position = CGPoint(x: -hpBarWidth / 2, y: size.height / 2 - 20)
        hpBarFill.zPosition = 21
        addChild(hpBarFill)
        
        // Make HP bar face camera
        updateHPBarOrientation()

        playIdle()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - AI Update (called by GameScene.update)

    func updateAI(playerPosition: CGPoint, currentTime: TimeInterval) {
        guard !isDead else { return }
        guard currentState != .hurt else { return }

        let dx = playerPosition.x - position.x
        let distance = abs(dx)

        // Face toward player — set xScale directly every frame
        // Enemy sprite faces RIGHT by default (positive xScale = face right)
        // To face LEFT: use negative xScale
        if dx > 0 {
            // Player is to the right → keep default (face right)
            xScale = nodeScale
        } else {
            // Player is to the left → flip to face left
            xScale = -nodeScale
        }
        updateHPBarOrientation()

        if distance <= AnimationConfig.attackRange {
            // Close enough → attack
            if currentState != .attack {
                physicsBody?.velocity.dx = 0
                performAttack(currentTime: currentTime)
            }
        } else if distance <= AnimationConfig.chaseRange {
            // In chase range → run toward player
            if currentState != .attack {
                let dir: CGFloat = dx > 0 ? 1 : -1
                physicsBody?.velocity.dx = AnimationConfig.enemyMoveSpeed * dir
                if currentState != .run {
                    switchState(.run)
                }
            }
        } else {
            // Too far → idle
            if currentState != .attack {
                physicsBody?.velocity.dx = 0
                if currentState != .idle {
                    switchState(.idle)
                }
            }
        }
    }

    // MARK: - Combat

    private func performAttack(currentTime: TimeInterval) {
        guard canAttack else { return }
        switchState(.attack)
    }

    func takeDamage(_ amount: Int) {
        guard !isDead else { return }
        hp -= amount
        updateHPBar()

        if hp <= 0 {
            hp = 0
            die()
        } else {
            // Play hurt animation briefly
            switchState(.hurt)
        }
    }

    private func die() {
        isDead = true
        physicsBody?.velocity = .zero
        physicsBody?.isDynamic = false
        switchState(.dead)
    }

    func didLand() {
        isOnGround = true
    }

    // MARK: - HP Bar

    private func updateHPBar() {
        let ratio = CGFloat(hp) / CGFloat(AnimationConfig.enemyMaxHP)
        hpBarFill.size.width = hpBarWidth * ratio
        
        if ratio > 0.5 {
            hpBarFill.color = .green
        } else if ratio > 0.25 {
            hpBarFill.color = .yellow
        } else {
            hpBarFill.color = .red
        }
    }
    
    private func updateHPBarOrientation() {
        // Counter the parent xScale so HP bar isn't mirrored
        let sign: CGFloat = xScale < 0 ? -1 : 1
        hpBarBG.xScale = sign / nodeScale
        hpBarFill.xScale = sign / nodeScale
        hpBarFill.anchorPoint = CGPoint(x: sign < 0 ? 1 : 0, y: 0.5)
        hpBarFill.position = CGPoint(x: sign < 0 ? hpBarWidth / 2 : -hpBarWidth / 2, y: size.height / 2 - 20)
    }

    // MARK: - State Machine

    private func switchState(_ newState: EnemyState) {
        if currentState == newState && newState != .attack { return }
        currentState = newState
        removeAction(forKey: animActionKey)

        switch newState {
        case .idle:   playIdle()
        case .run:    playRun()
        case .attack: playAttackAnim()
        case .hurt:   playHurt()
        case .dead:   playDead()
        }
    }

    // MARK: - Animations

    private func playIdle() {
        let action = SKAction.animate(with: idleTextures, timePerFrame: AnimationConfig.enemyIdleTimePerFrame)
        run(SKAction.repeatForever(action), withKey: animActionKey)
    }

    private func playRun() {
        let action = SKAction.animate(with: runTextures, timePerFrame: AnimationConfig.enemyRunTimePerFrame)
        run(SKAction.repeatForever(action), withKey: animActionKey)
    }

    private func playAttackAnim() {
        canAttack = false
        let textures: [SKTexture]
        let timePerFrame: TimeInterval

        switch attackIndex {
        case 0:
            textures = attack1Textures
            timePerFrame = AnimationConfig.enemyAttack1TimePerFrame
        case 1:
            textures = attack2Textures
            timePerFrame = AnimationConfig.enemyAttack2TimePerFrame
        case 2:
            textures = attack3Textures
            timePerFrame = AnimationConfig.enemyAttack3TimePerFrame
        default:
            textures = attack1Textures
            timePerFrame = AnimationConfig.enemyAttack1TimePerFrame
        }

        attackIndex = (attackIndex + 1) % 3

        let animAction = SKAction.animate(with: textures, timePerFrame: timePerFrame)
        // Notify scene to deal damage at mid-animation
        let damageAction = SKAction.run { [weak self] in
            guard let self = self else { return }
            // Post notification for damage check
            NotificationCenter.default.post(name: .enemyDidAttack, object: self)
        }
        let waitHalf = SKAction.wait(forDuration: timePerFrame * Double(textures.count) / 2)
        let remainHalf = SKAction.wait(forDuration: timePerFrame * Double(textures.count) / 2)
        let cooldown = SKAction.wait(forDuration: 0.5)
        let resetAction = SKAction.run { [weak self] in
            guard let self = self else { return }
            self.canAttack = true
            self.currentState = .idle
            self.playIdle()
        }
        // Sequence: play anim (with damage in middle), cooldown, then reset
        let damageSequence = SKAction.sequence([waitHalf, damageAction, remainHalf])
        let fullSequence = SKAction.sequence([
            SKAction.group([animAction, damageSequence]),
            cooldown,
            resetAction
        ])
        run(fullSequence, withKey: animActionKey)
    }

    private func playHurt() {
        physicsBody?.velocity.dx = 0
        let action = SKAction.animate(with: hurtTextures, timePerFrame: AnimationConfig.enemyHurtTimePerFrame)
        let completion = SKAction.run { [weak self] in
            guard let self = self, !self.isDead else { return }
            self.currentState = .idle
            self.playIdle()
        }
        run(SKAction.sequence([action, completion]), withKey: animActionKey)
    }

    private func playDead() {
        let action = SKAction.animate(with: deadTextures, timePerFrame: AnimationConfig.enemyDeadTimePerFrame)
        let fadeOut = SKAction.fadeOut(withDuration: 1.0)
        let remove = SKAction.removeFromParent()
        run(SKAction.sequence([action, SKAction.wait(forDuration: 0.5), fadeOut, remove]), withKey: animActionKey)
    }

    // MARK: - Facing Direction

}

// MARK: - Notification Name

extension Notification.Name {
    static let enemyDidAttack = Notification.Name("enemyDidAttack")
}
