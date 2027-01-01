import RealityKit
import SwiftUI

struct Outfit3DView: View {
    let top: Piece?
    let bottom: Piece?
    @Environment(\.dismiss) private var dismiss
    @State private var yaw: Float = 0.35
    @State private var pitch: Float = 0.15

    var body: some View {
        ZStack(alignment: .top) {
            CogColor.paper.ignoresSafeArea()

            SoftVolumeScene(top: top, bottom: bottom, yaw: yaw, pitch: pitch)
                .ignoresSafeArea()
                .gesture(
                    DragGesture()
                        .onChanged { value in
                            yaw += Float(value.translation.width) * 0.003
                            pitch = max(-0.6, min(0.6, pitch + Float(value.translation.height) * 0.002))
                        }
                )

            VStack(spacing: 10) {
                HStack {
                    Button("Close") { dismiss() }
                        .buttonStyle(PanelButtonStyle())
                        .frame(width: 120)
                    Spacer()
                }
                .padding()

                Text("Soft volumes. The back is not real.")
                    .font(CogFont.mono(13))
                    .foregroundStyle(CogColor.secondary)
                    .padding(8)
                    .background(CogColor.panel.opacity(0.92))
                    .overlay(Rectangle().stroke(CogColor.hairline, lineWidth: 1))

                Spacer()
            }
        }
    }
}

private struct SoftVolumeScene: UIViewRepresentable {
    let top: Piece?
    let bottom: Piece?
    var yaw: Float
    var pitch: Float

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero)
        view.cameraMode = .nonAR
        view.environment.background = .color(.init(red: 0xF1 / 255, green: 0xF2 / 255, blue: 0xEE / 255, alpha: 1))

        let anchor = AnchorEntity(world: .zero)
        view.scene.addAnchor(anchor)
        context.coordinator.anchor = anchor

        let camera = PerspectiveCamera()
        camera.look(at: [0, 0.05, 0], from: [0, 0.1, 1.35], relativeTo: nil)
        anchor.addChild(camera)

        let light = DirectionalLight()
        light.light.intensity = 1200
        light.look(at: [0, 0, 0], from: [0.4, 1.0, 0.8], relativeTo: nil)
        anchor.addChild(light)

        rebuild(on: anchor)
        return view
    }

    func updateUIView(_ uiView: ARView, context: Context) {
        guard let root = context.coordinator.outfitRoot else { return }
        root.orientation = simd_quatf(angle: yaw, axis: [0, 1, 0]) * simd_quatf(angle: pitch, axis: [1, 0, 0])
    }

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    private func rebuild(on anchor: AnchorEntity) {
        let root = Entity()
        root.name = "outfit"
        anchor.addChild(root)

        if let top, let image = ImageStore.loadUIImage(fileName: top.cutOutFileName) {
            let entity = SoftCard.make(image: image, size: [0.42, 0.52], inflate: 0.035)
            entity.position = [0, 0.22, 0]
            root.addChild(entity)
        }
        if let bottom, let image = ImageStore.loadUIImage(fileName: bottom.cutOutFileName) {
            let entity = SoftCard.make(image: image, size: [0.40, 0.56], inflate: 0.04)
            entity.position = [0, -0.18, 0.01]
            root.addChild(entity)
        }
    }

    final class Coordinator {
        var anchor: AnchorEntity?
        var outfitRoot: Entity? {
            anchor?.children.first { $0.name == "outfit" }
        }
    }
}

private enum SoftCard {
    static func make(image: UIImage, size: SIMD2<Float>, inflate: Float) -> ModelEntity {
        let mesh = MeshResource.generateBox(size: [size.x, size.y, inflate], cornerRadius: inflate * 0.8)
        var material = SimpleMaterial()
        if let cg = image.cgImage {
            let texture = try? TextureResource.generate(from: cg, options: .init(semantic: .color))
            if let texture {
                material.color = .init(tint: .white, texture: .init(texture))
            } else {
                material.color = .init(tint: .white)
            }
        }
        material.roughness = 0.75
        material.metallic = 0.0
        let entity = ModelEntity(mesh: mesh, materials: [material])
        return entity
    }
}
