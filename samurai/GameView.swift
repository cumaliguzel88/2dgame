
import SwiftUI
import SpriteKit

struct GameView: View {
    @State private var inputState = GameInputState()
    @State private var scene: GameScene = {
        let s = GameScene()
        s.scaleMode = .resizeFill
        return s
    }()

    var body: some View {
        ZStack {
            // SpriteKit Scene
            SpriteView(scene: scene)
                .ignoresSafeArea()
                .onAppear {
                    scene.inputState = inputState
                }

            // Control Overlay
            VStack {
                Spacer()
                HStack(alignment: .bottom) {
                    // Left controls: Left, Jump, Right
                    leftControls
                    Spacer()
                    // Right controls: Attack
                    rightControls
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 30)
            }
        }
        .statusBarHidden(true)
    }

    // MARK: - Left Controls (D-Pad + Jump)

    private var leftControls: some View {
        HStack(spacing: 12) {
            // Left button (press & hold)
            GameButton(
                icon: "chevron.left",
                onPress: { inputState.moveDirection = .left },
                onRelease: { if inputState.moveDirection == .left { inputState.moveDirection = .none } }
            )

            // Jump button (tap)
            GameButton(
                icon: "arrow.up",
                onPress: { inputState.jumpPressed = true },
                onRelease: { }
            )

            // Right button (press & hold)
            GameButton(
                icon: "chevron.right",
                onPress: { inputState.moveDirection = .right },
                onRelease: { if inputState.moveDirection == .right { inputState.moveDirection = .none } }
            )
        }
    }

    // MARK: - Right Controls (Attack)

    private var rightControls: some View {
        AttackButton(
            onAttack: { inputState.attackPressed = true }
        )
    }
}

// MARK: - Game Button Component

struct GameButton: View {
    let icon: String
    var size: CGFloat = 56
    var color: Color = .white
    let onPress: () -> Void
    let onRelease: () -> Void

    @State private var isPressed = false

    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.38, weight: .bold))
            .foregroundColor(color)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(.black.opacity(isPressed ? 0.6 : 0.35))
                    .overlay(
                        Circle()
                            .stroke(color.opacity(0.6), lineWidth: 2)
                    )
            )
            .scaleEffect(isPressed ? 0.9 : 1.0)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed {
                            isPressed = true
                            onPress()
                        }
                    }
                    .onEnded { _ in
                        isPressed = false
                        onRelease()
                    }
            )
            .animation(.easeInOut(duration: 0.1), value: isPressed)
    }
}

// MARK: - Attack Button (fires repeatedly while held)

struct AttackButton: View {
    let onAttack: () -> Void

    @State private var isPressed = false
    @State private var attackTimer: Timer?

    private let size: CGFloat = 64

    var body: some View {
        Image(systemName: "flame.fill")
            .font(.system(size: size * 0.38, weight: .bold))
            .foregroundColor(.red)
            .frame(width: size, height: size)
            .background(
                Circle()
                    .fill(.black.opacity(isPressed ? 0.6 : 0.35))
                    .overlay(
                        Circle()
                            .stroke(Color.red.opacity(0.6), lineWidth: 2)
                    )
            )
            .scaleEffect(isPressed ? 0.9 : 1.0)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        if !isPressed {
                            isPressed = true
                            onAttack()
                            // Start repeating attacks while held
                            attackTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { _ in
                                onAttack()
                            }
                        }
                    }
                    .onEnded { _ in
                        isPressed = false
                        attackTimer?.invalidate()
                        attackTimer = nil
                    }
            )
            .animation(.easeInOut(duration: 0.1), value: isPressed)
    }
}

#Preview {
    GameView()
}
