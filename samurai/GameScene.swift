
import SpriteKit

final class GameScene: SKScene, SKPhysicsContactDelegate {

    // Input reference (set externally)
    var inputState: GameInputState?

    // Nodes
    private var player: PlayerNode!
    private var enemy: EnemyNode!
    private var backgroundNode: SKSpriteNode!
    private var cameraNode: SKCameraNode!

    // MARK: - Scene Lifecycle

    override func didMove(to view: SKView) {
        self.scaleMode = .resizeFill

        // Physics world
        physicsWorld.gravity = CGVector(dx: 0, dy: AnimationConfig.gravity)
        physicsWorld.contactDelegate = self

        // Camera — MUST be set up first
        cameraNode = SKCameraNode()
        cameraNode.position = CGPoint(x: frame.midX, y: frame.midY)
        cameraNode.setScale(2.1)
        addChild(cameraNode)
        self.camera = cameraNode

        setupBackground()
        setupGround()
        setupWalls()
        setupPlayer()
        setupEnemy()

        // Listen for enemy attack damage
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleEnemyAttack(_:)),
            name: .enemyDidAttack,
            object: nil
        )
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        guard frame.width > 0, frame.height > 0 else { return }
        layoutCamera()
        layoutBackground()
        layoutGround()
        layoutWalls()
    }

    // MARK: - Camera

    private func layoutCamera() {
        guard let cam = cameraNode else { return }
        cam.position = CGPoint(x: frame.midX, y: frame.midY)
        cam.setScale(2.1)
    }

    // MARK: - Setup Background

    private func setupBackground() {
        let texture = SKTexture(imageNamed: "bacground")
        texture.filteringMode = .linear
        backgroundNode = SKSpriteNode(texture: texture)
        backgroundNode.name = "background"
        backgroundNode.zPosition = -10
        addChild(backgroundNode)
        layoutBackground()
    }

    private func layoutBackground() {
        guard let bg = backgroundNode, let tex = bg.texture else { return }
        bg.position = CGPoint(x: frame.midX, y: frame.midY)

        let camScale: CGFloat = cameraNode?.xScale ?? 1.6
        let visibleWidth = frame.width * camScale
        let visibleHeight = frame.height * camScale

        let texSize = tex.size()
        let scaleX = visibleWidth / texSize.width
        let scaleY = visibleHeight / texSize.height
        let scale = max(scaleX, scaleY)
        bg.setScale(scale)
    }

    // MARK: - Setup Ground

    private func setupGround() {
        let ground = SKNode()
        ground.name = "ground"
        addChild(ground)
        layoutGround()
    }

    private func layoutGround() {
        if let ground = childNode(withName: "ground") {
            let camScale: CGFloat = cameraNode?.xScale ?? 1.6
            let visibleWidth = frame.width * camScale
            ground.position = CGPoint(x: frame.midX, y: frame.height * 0.08)

            let body = SKPhysicsBody(rectangleOf: CGSize(width: visibleWidth * 2, height: 4))
            body.isDynamic = false
            body.friction = 0.6
            body.restitution = 0
            body.categoryBitMask = AnimationConfig.groundCategory
            body.contactTestBitMask = AnimationConfig.playerCategory | AnimationConfig.enemyCategory
            body.collisionBitMask = AnimationConfig.playerCategory | AnimationConfig.enemyCategory
            ground.physicsBody = body
        }
    }

    // MARK: - Setup Walls

    private func setupWalls() {
        let leftWall = SKNode()
        leftWall.name = "leftWall"
        addChild(leftWall)

        let rightWall = SKNode()
        rightWall.name = "rightWall"
        addChild(rightWall)

        layoutWalls()
    }

    private func layoutWalls() {
        let camScale: CGFloat = cameraNode?.xScale ?? 1.6
        let visibleWidth = frame.width * camScale
        let wallHeight = frame.height * camScale * 2
        let wallThickness: CGFloat = 10

        let centerX = frame.midX
        let leftEdge = centerX - visibleWidth / 2
        let rightEdge = centerX + visibleWidth / 2

        if let left = childNode(withName: "leftWall") {
            left.position = CGPoint(x: leftEdge - wallThickness / 2, y: frame.midY)
            let body = SKPhysicsBody(rectangleOf: CGSize(width: wallThickness, height: wallHeight))
            body.isDynamic = false
            body.categoryBitMask = AnimationConfig.wallCategory
            body.collisionBitMask = AnimationConfig.playerCategory | AnimationConfig.enemyCategory
            left.physicsBody = body
        }
        if let right = childNode(withName: "rightWall") {
            right.position = CGPoint(x: rightEdge + wallThickness / 2, y: frame.midY)
            let body = SKPhysicsBody(rectangleOf: CGSize(width: wallThickness, height: wallHeight))
            body.isDynamic = false
            body.categoryBitMask = AnimationConfig.wallCategory
            body.collisionBitMask = AnimationConfig.playerCategory | AnimationConfig.enemyCategory
            right.physicsBody = body
        }
    }

    // MARK: - Setup Player

    private func setupPlayer() {
        player = PlayerNode()
        let playerScale: CGFloat = 2.0
        player.setScale(playerScale)
        // Spawn player on the left side
        let camScale: CGFloat = cameraNode?.xScale ?? 1.6
        let visibleWidth = frame.width * camScale
        let leftEdge = frame.midX - visibleWidth / 2
        player.position = CGPoint(
            x: leftEdge + visibleWidth * 0.2,
            y: frame.height * 0.08 + 4 + player.size.height * playerScale / 2
        )
        player.isOnGround = true
        addChild(player)

        // Set player attack hit callback
        player.onAttackHit = { [weak self] in
            self?.checkPlayerAttackHit()
        }
    }

    // MARK: - Setup Enemy

    private func setupEnemy() {
        enemy = EnemyNode()
        let enemyScale: CGFloat = 2.0
        enemy.nodeScale = enemyScale  // store for facing logic
        enemy.setScale(enemyScale)
        // Spawn enemy on the right side
        let camScale: CGFloat = cameraNode?.xScale ?? 1.6
        let visibleWidth = frame.width * camScale
        let rightEdge = frame.midX + visibleWidth / 2
        enemy.position = CGPoint(
            x: rightEdge - visibleWidth * 0.15,
            y: frame.height * 0.08 + 4 + enemy.size.height * enemyScale / 2
        )
        enemy.isOnGround = true
        addChild(enemy)
    }

    // MARK: - Update Loop

    override func update(_ currentTime: TimeInterval) {
        guard let input = inputState else { return }

        // Handle player input
        player.handleMovement(direction: input.moveDirection)

        if input.jumpPressed {
            input.jumpPressed = false
            player.jump()
        }

        if input.attackPressed {
            input.attackPressed = false
            player.attack()
        }

        // Update enemy AI
        if let enemy = enemy, enemy.parent != nil {
            enemy.updateAI(playerPosition: player.position, currentTime: currentTime)
        }

        // Safety net: player
        if player.position.y < -200 {
            player.position = CGPoint(x: frame.midX, y: frame.height * 0.08 + 150)
            player.physicsBody?.velocity = .zero
            player.isOnGround = true
        }

        // Safety net: enemy
        if let enemy = enemy, enemy.parent != nil, enemy.position.y < -200 {
            enemy.position = CGPoint(x: frame.midX + 100, y: frame.height * 0.08 + 150)
            enemy.physicsBody?.velocity = .zero
            enemy.isOnGround = true
        }
    }

    // MARK: - Combat

    private func checkPlayerAttackHit() {
        guard let enemy = enemy, enemy.parent != nil else { return }
        let distance = abs(player.position.x - enemy.position.x)
        if distance <= AnimationConfig.attackRange * 1.5 {
            enemy.takeDamage(AnimationConfig.playerAttackDmg)

            // Knockback
            let knockDir: CGFloat = enemy.position.x > player.position.x ? 1 : -1
            enemy.physicsBody?.applyImpulse(CGVector(dx: knockDir * 30, dy: 10))
        }
    }

    @objc private func handleEnemyAttack(_ notification: Notification) {
        guard let attackingEnemy = notification.object as? EnemyNode else { return }
        let distance = abs(player.position.x - attackingEnemy.position.x)
        if distance <= AnimationConfig.attackRange * 1.5 {
            player.takeDamage(AnimationConfig.enemyAttackDmg)

            // Knockback player
            let knockDir: CGFloat = player.position.x > attackingEnemy.position.x ? 1 : -1
            player.physicsBody?.applyImpulse(CGVector(dx: knockDir * 25, dy: 8))
        }
    }

    // MARK: - Contact Delegate

    func didBegin(_ contact: SKPhysicsContact) {
        let (bodyA, bodyB) = sortBodies(contact)

        // Player lands on ground
        if bodyA.categoryBitMask == AnimationConfig.playerCategory &&
           bodyB.categoryBitMask == AnimationConfig.groundCategory {
            player.didLand()
        }

        // Enemy lands on ground
        if bodyA.categoryBitMask == AnimationConfig.groundCategory &&
           bodyB.categoryBitMask == AnimationConfig.enemyCategory {
            enemy?.didLand()
        }
        if bodyA.categoryBitMask == AnimationConfig.enemyCategory &&
           bodyB.categoryBitMask == AnimationConfig.groundCategory {
            enemy?.didLand()
        }
    }

    private func sortBodies(_ contact: SKPhysicsContact) -> (SKPhysicsBody, SKPhysicsBody) {
        if contact.bodyA.categoryBitMask < contact.bodyB.categoryBitMask {
            return (contact.bodyA, contact.bodyB)
        }
        return (contact.bodyB, contact.bodyA)
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
