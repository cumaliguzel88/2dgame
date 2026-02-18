
import SpriteKit

// MARK: - Player State

enum PlayerState {
    case idle
    case run
    case jump
    case attack
    case hurt
    case dead
}

// MARK: - Player Node

final class PlayerNode: SKSpriteNode {

    // State
    private(set) var currentState: PlayerState = .idle
    var isOnGround: Bool = false
    var hp: Int
    private var attackIndex: Int = 0
    private var isAttacking: Bool = false
    private var queuedAttack: Bool = false
    private var facingRight: Bool = true
    private(set) var isDead: Bool = false

    // Textures (cached)
    private let idleTextures:    [SKTexture]
    private let runTextures:     [SKTexture]
    private let jumpTextures:    [SKTexture]
    private let attack1Textures: [SKTexture]
    private let attack2Textures: [SKTexture]
    private let attack3Textures: [SKTexture]
    private let hurtTextures:    [SKTexture]
    private let deadTextures:    [SKTexture]

    // HP Bar
    private let hpBarBG: SKSpriteNode
    private let hpBarFill: SKSpriteNode
    private let hpBarWidth: CGFloat = 60
    private let hpBarHeight: CGFloat = 6

    // Action keys
    private let animActionKey = "playerAnimation"

    // Callback for attack hit check
    var onAttackHit: (() -> Void)?

    // MARK: Init

    init() {
        hp = AnimationConfig.playerMaxHP

        idleTextures    = TextureCache.shared.textures(for: "Idle",     frameCount: AnimationConfig.idleFrames)
        runTextures     = TextureCache.shared.textures(for: "Run",      frameCount: AnimationConfig.runFrames)
        jumpTextures    = TextureCache.shared.textures(for: "Jump",     frameCount: AnimationConfig.jumpFrames)
        attack1Textures = TextureCache.shared.textures(for: "Attack_1", frameCount: AnimationConfig.attack1Frames)
        attack2Textures = TextureCache.shared.textures(for: "Attack_2", frameCount: AnimationConfig.attack2Frames)
        attack3Textures = TextureCache.shared.textures(for: "Attack_3", frameCount: AnimationConfig.attack3Frames)
        hurtTextures    = TextureCache.shared.textures(for: "Hurt",     frameCount: AnimationConfig.hurtFrames)
        deadTextures    = TextureCache.shared.textures(for: "Dead",     frameCount: AnimationConfig.deadFrames)

        let firstFrame = idleTextures.first ?? SKTexture(imageNamed: "Idle")
        let size = CGSize(width: 128, height: 128)

        // HP Bar
        hpBarBG = SKSpriteNode(color: .darkGray, size: CGSize(width: hpBarWidth, height: hpBarHeight))
        hpBarFill = SKSpriteNode(color: .green, size: CGSize(width: hpBarWidth, height: hpBarHeight))

        super.init(texture: firstFrame, color: .clear, size: size)

        self.name = "player"
        self.zPosition = 10

        // Physics body
        let bodySize = CGSize(width: size.width * 0.35, height: size.height * 0.8)
        let body = SKPhysicsBody(rectangleOf: bodySize, center: CGPoint(x: 0, y: bodySize.height * 0.05))
        body.isDynamic = true
        body.allowsRotation = false
        body.friction = 0.3
        body.restitution = 0
        body.linearDamping = 0.1
        body.categoryBitMask = AnimationConfig.playerCategory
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

        playIdle()
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Public API

    func handleMovement(direction: MoveDirection) {
        guard currentState != .attack, currentState != .hurt, currentState != .dead else { return }

        switch direction {
        case .left:
            physicsBody?.velocity.dx = -AnimationConfig.moveSpeed
            setFacing(right: false)
            if currentState != .jump {
                switchState(.run)
            }
        case .right:
            physicsBody?.velocity.dx = AnimationConfig.moveSpeed
            setFacing(right: true)
            if currentState != .jump {
                switchState(.run)
            }
        case .none:
            physicsBody?.velocity.dx = 0
            if currentState == .run {
                switchState(.idle)
            }
        }
    }

    func jump() {
        guard isOnGround, currentState != .attack, currentState != .hurt, currentState != .dead else { return }
        isOnGround = false
        physicsBody?.velocity.dy = AnimationConfig.jumpImpulse
        switchState(.jump)
    }

    func attack() {
        guard currentState != .jump, currentState != .hurt, currentState != .dead else { return }

        if isAttacking {
            queuedAttack = true
            return
        }

        physicsBody?.velocity.dx = 0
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
            switchState(.hurt)
        }
    }

    func didLand() {
        isOnGround = true
        if currentState == .jump {
            if physicsBody?.velocity.dx != 0 {
                switchState(.run)
            } else {
                switchState(.idle)
            }
        }
    }

    // MARK: - State Machine

    private func switchState(_ newState: PlayerState) {
        if currentState == newState && newState != .attack { return }
        if isDead && newState != .dead { return }

        currentState = newState
        removeAction(forKey: animActionKey)

        switch newState {
        case .idle:
            isAttacking = false
            queuedAttack = false
            attackIndex = 0
            playIdle()
        case .run:
            isAttacking = false
            queuedAttack = false
            attackIndex = 0
            playRun()
        case .jump:
            isAttacking = false
            queuedAttack = false
            playJump()
        case .attack:
            playAttack()
        case .hurt:
            playHurt()
        case .dead:
            playDead()
        }
    }

    // MARK: - HP Bar

    private func updateHPBar() {
        let ratio = CGFloat(hp) / CGFloat(AnimationConfig.playerMaxHP)
        hpBarFill.size.width = hpBarWidth * ratio

        if ratio > 0.5 {
            hpBarFill.color = .green
        } else if ratio > 0.25 {
            hpBarFill.color = .yellow
        } else {
            hpBarFill.color = .red
        }
    }

    private func die() {
        isDead = true
        isAttacking = false
        physicsBody?.velocity = .zero
        switchState(.dead)
    }

    // MARK: - Animation Players

    private func playIdle() {
        let action = SKAction.animate(with: idleTextures, timePerFrame: AnimationConfig.idleTimePerFrame)
        run(SKAction.repeatForever(action), withKey: animActionKey)
    }

    private func playRun() {
        let action = SKAction.animate(with: runTextures, timePerFrame: AnimationConfig.runTimePerFrame)
        run(SKAction.repeatForever(action), withKey: animActionKey)
    }

    private func playJump() {
        let action = SKAction.animate(with: jumpTextures, timePerFrame: AnimationConfig.jumpTimePerFrame)
        run(action, withKey: animActionKey)
    }

    private func playAttack() {
        isAttacking = true
        let textures: [SKTexture]
        let timePerFrame: TimeInterval

        switch attackIndex {
        case 0:
            textures = attack1Textures
            timePerFrame = AnimationConfig.attack1TimePerFrame
        case 1:
            textures = attack2Textures
            timePerFrame = AnimationConfig.attack2TimePerFrame
        case 2:
            textures = attack3Textures
            timePerFrame = AnimationConfig.attack3TimePerFrame
        default:
            textures = attack1Textures
            timePerFrame = AnimationConfig.attack1TimePerFrame
        }

        attackIndex = (attackIndex + 1) % 3

        let animAction = SKAction.animate(with: textures, timePerFrame: timePerFrame)
        // Deal damage at animation midpoint
        let halfDuration = timePerFrame * Double(textures.count) / 2
        let waitHalf = SKAction.wait(forDuration: halfDuration)
        let hitAction = SKAction.run { [weak self] in
            self?.onAttackHit?()
        }
        let damageSequence = SKAction.sequence([waitHalf, hitAction])

        let animGroup = SKAction.group([animAction, damageSequence])
        let completion = SKAction.run { [weak self] in
            guard let self = self else { return }
            self.isAttacking = false

            if self.queuedAttack {
                self.queuedAttack = false
                self.physicsBody?.velocity.dx = 0
                self.playAttack()
            } else {
                self.attackIndex = 0
                self.currentState = .idle
                self.playIdle()
            }
        }
        run(SKAction.sequence([animGroup, completion]), withKey: animActionKey)
    }

    private func playHurt() {
        isAttacking = false
        queuedAttack = false
        physicsBody?.velocity.dx = 0

        let hurtAnim = SKAction.animate(with: hurtTextures, timePerFrame: AnimationConfig.hurtTimePerFrame)
        let resetState = SKAction.run { [weak self] in
            guard let self = self, !self.isDead else { return }
            self.currentState = .idle
            self.playIdle()
        }
        run(SKAction.sequence([hurtAnim, resetState]), withKey: animActionKey)
    }

    private func playDead() {
        physicsBody?.velocity = .zero
        let deathAnim = SKAction.animate(with: deadTextures, timePerFrame: AnimationConfig.deadTimePerFrame)
        let fadeOut = SKAction.fadeOut(withDuration: 1.5)
        run(SKAction.sequence([deathAnim, SKAction.wait(forDuration: 0.5), fadeOut]), withKey: animActionKey)
    }

    // MARK: - Facing Direction

    private func setFacing(right: Bool) {
        if right && !facingRight {
            facingRight = true
            xScale = abs(xScale)
        } else if !right && facingRight {
            facingRight = false
            xScale = -abs(xScale)
        }
    }
}
