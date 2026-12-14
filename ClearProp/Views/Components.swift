import SwiftUI
import SceneKit

struct AppTile: View {
    let app: HeldApp
    var size: CGFloat = 34
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
            .fill(app.tint)
            .frame(width: size, height: size)
            .overlay(Text(app.short).font(.system(size: size * 0.36, weight: .bold)).foregroundStyle(app.inkOnTint))
    }
}

struct AreaTag: View {
    let area: Area
    var body: some View {
        Text(area.title)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.cpYellowInk)
            .padding(.horizontal, 10).padding(.vertical, 4)
            .background(Color.cpYellow.opacity(0.25), in: Capsule())
    }
}

struct PrimaryButton: View {
    let title: String
    var color: Color = .cpYellow
    var ink: Color = .black
    let action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title).font(.headline).frame(maxWidth: .infinity, minHeight: 52)
        }
        .foregroundStyle(ink)
        .background(color, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

func mmss(_ seconds: TimeInterval) -> String {
    let t = max(0, Int(seconds.rounded(.up)))
    return "\(t / 60):" + String(format: "%02d", t % 60)
}

// MARK: Readiness gauge (cockpit instrument)
struct ReadinessGauge: View {
    let value: Int
    var body: some View {
        Canvas { ctx, size in
            let r = min(size.width, size.height * 1.1) * 0.40
            let c = CGPoint(x: size.width / 2, y: size.height * 0.56)
            func ang(_ f: Double) -> Angle { .degrees(150 + 240 * f) }
            func pt(_ f: Double, _ rad: CGFloat) -> CGPoint {
                let t = ang(f).radians
                return CGPoint(x: c.x + CGFloat(cos(t)) * rad, y: c.y + CGFloat(sin(t)) * rad)
            }
            let face = Path(ellipseIn: CGRect(x: c.x - r * 1.13, y: c.y - r * 1.13, width: r * 2.26, height: r * 2.26))
            ctx.fill(face, with: .color(Color(red: 0.055, green: 0.063, blue: 0.075)))
            ctx.stroke(face, with: .color(Color(white: 0.2)), lineWidth: 2)
            var track = Path()
            track.addArc(center: c, radius: r, startAngle: ang(0), endAngle: ang(1), clockwise: false)
            ctx.stroke(track, with: .color(Color(white: 0.17)), style: StrokeStyle(lineWidth: 10, lineCap: .round))
            let v = Double(min(max(value, 0), 100)) / 100
            if value > 0 {
                var fill = Path()
                fill.addArc(center: c, radius: r, startAngle: ang(0), endAngle: ang(v), clockwise: false)
                ctx.stroke(fill, with: .color(value >= 70 ? Color.cpGreen : Color.cpYellow), style: StrokeStyle(lineWidth: 10, lineCap: .round))
            }
            for i in 0...10 {
                var t = Path()
                t.move(to: pt(Double(i) / 10, r - 12))
                t.addLine(to: pt(Double(i) / 10, r - (i % 5 == 0 ? 24 : 18)))
                ctx.stroke(t, with: .color(Color(white: 0.5)), lineWidth: i % 5 == 0 ? 2.5 : 1.5)
            }
            var pass = Path()
            pass.move(to: pt(0.7, r + 6))
            pass.addLine(to: pt(0.7, r - 26))
            ctx.stroke(pass, with: .color(Color.cpYellow), lineWidth: 3)
            ctx.draw(Text("70").font(.system(size: 11, weight: .bold)).foregroundColor(Color.cpYellow), at: pt(0.7, r + 17))
            var needle = Path()
            needle.move(to: c)
            needle.addLine(to: pt(v, r - 30))
            ctx.stroke(needle, with: .color(.white), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            ctx.fill(Path(ellipseIn: CGRect(x: c.x - 7, y: c.y - 7, width: 14, height: 14)), with: .color(.white))
            ctx.draw(Text("\(value)%").font(.system(size: r * 0.42, weight: .bold, design: .rounded)).foregroundColor(.white),
                     at: CGPoint(x: c.x, y: c.y + r * 0.52))
            ctx.draw(Text("TEST READINESS").font(.system(size: 10, weight: .semibold)).foregroundColor(Color(white: 0.65)),
                     at: CGPoint(x: c.x, y: c.y + r * 0.86))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Test readiness \(value) percent. Pass line 70 percent.")
    }
}

// MARK: Sectional chart figures for airspace questions
struct ChartFigure: View {
    let kind: String
    var body: some View {
        Canvas { ctx, size in
            let land = Color(red: 0.937, green: 0.906, blue: 0.812)
            let blue = Color(red: 0.12, green: 0.33, blue: 0.72)
            let mag = Color(red: 0.64, green: 0.15, blue: 0.47)
            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(land))
            let c = CGPoint(x: size.width / 2, y: size.height / 2)
            let r = min(size.width, size.height) * 0.38
            let ring = Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: r * 2, height: r * 2))
            func airport(_ col: Color) {
                ctx.fill(Path(ellipseIn: CGRect(x: c.x - 10, y: c.y - 10, width: 20, height: 20)), with: .color(col))
                var rw = Path(); rw.move(to: CGPoint(x: c.x - 9, y: c.y + 12)); rw.addLine(to: CGPoint(x: c.x + 9, y: c.y - 12))
                ctx.stroke(rw, with: .color(.white), lineWidth: 3)
            }
            switch kind {
            case "B": ctx.stroke(ring, with: .color(blue), lineWidth: 5); airport(blue)
            case "C": ctx.stroke(ring, with: .color(mag), lineWidth: 5); airport(blue)
            case "D": ctx.stroke(ring, with: .color(blue), style: StrokeStyle(lineWidth: 2.5, dash: [9, 6])); airport(blue)
            case "E": ctx.stroke(ring, with: .color(mag), style: StrokeStyle(lineWidth: 2.5, dash: [9, 6])); airport(mag)
            case "V":
                for k in 0..<10 {
                    let rr = r + 6 - CGFloat(k) * 1.6
                    ctx.stroke(Path(ellipseIn: CGRect(x: c.x - rr, y: c.y - rr, width: rr * 2, height: rr * 2)),
                               with: .color(mag.opacity(0.55 - Double(k) * 0.05)), lineWidth: 1.8)
                }
                airport(mag)
            case "OB":
                var tw = Path()
                tw.move(to: CGPoint(x: c.x - 30, y: c.y + 22)); tw.addLine(to: CGPoint(x: c.x - 21, y: c.y - 6)); tw.addLine(to: CGPoint(x: c.x - 12, y: c.y + 22))
                ctx.stroke(tw, with: .color(Color(red: 0.1, green: 0.16, blue: 0.23)), lineWidth: 2.4)
                ctx.draw(Text("1549").font(.system(size: 17, weight: .heavy)).foregroundColor(Color(red: 0.1, green: 0.16, blue: 0.23)), at: CGPoint(x: c.x + 22, y: c.y - 8))
                ctx.draw(Text("(1249)").font(.system(size: 15)).foregroundColor(Color(red: 0.1, green: 0.16, blue: 0.23)), at: CGPoint(x: c.x + 26, y: c.y + 14))
            default: break
            }
        }
        .frame(height: 128)
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).stroke(Color.secondary.opacity(0.3)))
        .accessibilityLabel("Sectional chart excerpt")
    }
}

// MARK: 3D drone at the hold-short line (SceneKit)
struct DroneScene: View {
    enum Mode { case hold, lift }
    var mode: Mode = .hold
    @State private var scene = DroneSceneBuilder.make()
    var body: some View {
        SceneView(scene: scene.scene, pointOfView: scene.camera, options: [], antialiasingMode: .multisampling4X)
            .onAppear { scene.start(mode) }
            .background(Color.cpTar)
            .accessibilityLabel("A drone hovering at yellow runway hold-short lines")
    }
}

final class DroneSceneBuilder {
    let scene = SCNScene()
    let camera = SCNNode()
    let drone = SCNNode()
    var discs: [SCNNode] = []

    static func make() -> DroneSceneBuilder { DroneSceneBuilder() }

    init() {
        scene.background.contents = UIColor(red: 0.08, green: 0.09, blue: 0.105, alpha: 1)
        scene.fogStartDistance = 8; scene.fogEndDistance = 19
        scene.fogColor = UIColor(red: 0.08, green: 0.09, blue: 0.105, alpha: 1)

        let cam = SCNCamera(); cam.fieldOfView = 34; cam.wantsHDR = false
        camera.camera = cam
        camera.position = SCNVector3(2.3, 2.7, 5.4)
        camera.look(at: SCNVector3(-0.1, 0.6, 0.5))
        scene.rootNode.addChildNode(camera)

        let amb = SCNNode(); amb.light = SCNLight(); amb.light?.type = .ambient; amb.light?.intensity = 380
        amb.light?.color = UIColor(red: 0.85, green: 0.9, blue: 1, alpha: 1)
        scene.rootNode.addChildNode(amb)
        let sun = SCNNode(); sun.light = SCNLight(); sun.light?.type = .directional; sun.light?.intensity = 1300
        sun.light?.castsShadow = true; sun.light?.shadowMode = .deferred; sun.light?.shadowRadius = 6
        sun.light?.shadowColor = UIColor(white: 0, alpha: 0.55); sun.light?.shadowSampleCount = 8
        sun.eulerAngles = SCNVector3(-1.0, 0.5, 0)
        scene.rootNode.addChildNode(sun)

        let ground = SCNNode(geometry: SCNPlane(width: 16, height: 16))
        let gm = SCNMaterial(); gm.diffuse.contents = DroneSceneBuilder.groundTexture(); gm.roughness.contents = 0.95
        gm.lightingModel = .physicallyBased
        ground.geometry?.materials = [gm]
        ground.eulerAngles.x = -.pi / 2
        scene.rootNode.addChildNode(ground)

        scene.rootNode.addChildNode(DroneSceneBuilder.sign())
        buildDrone()
        scene.rootNode.addChildNode(drone)
    }

    func start(_ mode: DroneScene.Mode) {
        drone.removeAllActions()
        let bob = SCNAction.sequence([.moveBy(x: 0, y: 0.06, z: 0, duration: 1.6), .moveBy(x: 0, y: -0.06, z: 0, duration: 1.6)])
        bob.timingMode = .easeInEaseOut
        let sway = SCNAction.sequence([.rotateBy(x: 0, y: 0.12, z: 0.03, duration: 2.8), .rotateBy(x: 0, y: -0.12, z: -0.03, duration: 2.8)])
        if mode == .lift {
            drone.position = SCNVector3(0.1, 0.28, 1.55)
            let rise = SCNAction.moveBy(x: 0, y: 0.95, z: 0, duration: 2.4); rise.timingMode = .easeOut
            drone.runAction(.sequence([.wait(duration: 0.4), rise, .repeatForever(bob)]))
            camera.runAction(.move(to: SCNVector3(2.3, 3.0, 5.4), duration: 2.4))
        } else {
            drone.position = SCNVector3(0.1, 1.02, 1.55)
            drone.runAction(.repeatForever(bob))
        }
        drone.runAction(.repeatForever(sway), forKey: "sway")
    }

    private func buildDrone() {
        func mat(_ c: UIColor, rough: CGFloat = 0.4, metal: CGFloat = 0.05) -> SCNMaterial {
            let m = SCNMaterial(); m.lightingModel = .physicallyBased
            m.diffuse.contents = c; m.roughness.contents = rough; m.metalness.contents = metal; return m
        }
        let shell = mat(UIColor(red: 0.91, green: 0.92, blue: 0.94, alpha: 1), rough: 0.35)
        let dark = mat(UIColor(red: 0.11, green: 0.12, blue: 0.14, alpha: 1), rough: 0.45, metal: 0.5)
        let yellow = mat(UIColor(red: 1, green: 0.78, blue: 0.1, alpha: 1))

        let body = SCNNode(geometry: SCNBox(width: 0.66, height: 0.28, length: 1.0, chamferRadius: 0.13))
        body.geometry?.materials = [shell]; drone.addChildNode(body)
        let top = SCNNode(geometry: SCNBox(width: 0.44, height: 0.06, length: 0.6, chamferRadius: 0.03))
        top.geometry?.materials = [dark]; top.position = SCNVector3(0, 0.15, -0.1); drone.addChildNode(top)
        let stripe = SCNNode(geometry: SCNBox(width: 0.68, height: 0.03, length: 0.07, chamferRadius: 0.01))
        stripe.geometry?.materials = [yellow]; stripe.position = SCNVector3(0, 0.13, 0.2); drone.addChildNode(stripe)

        let blur = DroneSceneBuilder.blurTexture()
        for (i, p) in [(0.74, 0.6), (-0.74, 0.6), (0.74, -0.6), (-0.74, -0.6)].enumerated() {
            let ax = Float(p.0) * 0.32, az = Float(p.1) * 0.4
            let mx = Float(p.0), mz = Float(p.1)
            let len = CGFloat(hypot(mx - ax, mz - az))
            let arm = SCNNode(geometry: SCNBox(width: len, height: 0.06, length: 0.085, chamferRadius: 0.02))
            arm.geometry?.materials = [shell]
            arm.position = SCNVector3((mx + ax) / 2, 0.02, (mz + az) / 2)
            arm.eulerAngles.y = -atan2(mz - az, mx - ax)
            drone.addChildNode(arm)
            let motor = SCNNode(geometry: SCNCylinder(radius: 0.08, height: 0.13)); motor.geometry?.materials = [dark]
            motor.position = SCNVector3(mx, 0.06, mz); drone.addChildNode(motor)
            let disc = SCNNode(geometry: SCNCylinder(radius: 0.36, height: 0.004))
            let dm = SCNMaterial(); dm.diffuse.contents = blur; dm.lightingModel = .constant; dm.transparency = 0.55
            dm.writesToDepthBuffer = false; dm.isDoubleSided = true
            disc.geometry?.materials = [dm]
            disc.position = SCNVector3(mx, 0.14, mz)
            disc.runAction(.repeatForever(.rotateBy(x: 0, y: (i % 2 == 0 ? 1 : -1) * .pi * 2, z: 0, duration: 0.25)))
            drone.addChildNode(disc)
            discs.append(disc)
        }
        let gimbal = SCNNode(geometry: SCNSphere(radius: 0.1)); gimbal.geometry?.materials = [dark]
        gimbal.position = SCNVector3(0, -0.08, 0.5); drone.addChildNode(gimbal)
        let lensM = mat(UIColor(red: 0.04, green: 0.05, blue: 0.07, alpha: 1), rough: 0.05, metal: 0.95)
        let lens = SCNNode(geometry: SCNCylinder(radius: 0.052, height: 0.05)); lens.geometry?.materials = [lensM]
        lens.eulerAngles.x = .pi / 2; lens.position = SCNVector3(0, -0.08, 0.59); drone.addChildNode(lens)
        for x in [-0.2, 0.2] {
            let rail = SCNNode(geometry: SCNCylinder(radius: 0.018, height: 0.8)); rail.geometry?.materials = [dark]
            rail.eulerAngles.x = .pi / 2; rail.position = SCNVector3(Float(x), -0.2, 0); drone.addChildNode(rail)
        }
        func nav(_ c: UIColor, _ pos: SCNVector3) -> SCNNode {
            let n = SCNNode(geometry: SCNSphere(radius: 0.03))
            let m = SCNMaterial(); m.lightingModel = .constant; m.diffuse.contents = c; m.emission.contents = c
            n.geometry?.materials = [m]; n.position = pos; drone.addChildNode(n); return n
        }
        _ = nav(.systemRed, SCNVector3(-0.86, 0.06, 0.6))
        _ = nav(.systemGreen, SCNVector3(0.86, 0.06, 0.6))
        let strobe = nav(.white, SCNVector3(0, 0.12, -0.6))
        strobe.runAction(.repeatForever(.sequence([.fadeOut(duration: 0), .wait(duration: 1.2), .fadeIn(duration: 0), .wait(duration: 0.08)])))
        drone.enumerateChildNodes { n, _ in n.castsShadow = true }
        discs.forEach { $0.castsShadow = false }
        drone.eulerAngles.y = 0.62
    }

    private static func sign() -> SCNNode {
        let g = SCNNode()
        let img = UIGraphicsImageRenderer(size: CGSize(width: 256, height: 100)).image { ctx in
            UIColor(red: 0.78, green: 0.06, blue: 0.18, alpha: 1).setFill(); ctx.fill(CGRect(x: 0, y: 0, width: 256, height: 100))
            UIColor.white.setStroke(); let r = UIBezierPath(rect: CGRect(x: 6, y: 6, width: 244, height: 88)); r.lineWidth = 5; r.stroke()
            let p = NSMutableParagraphStyle(); p.alignment = .center
            ("9-27" as NSString).draw(in: CGRect(x: 0, y: 14, width: 256, height: 80),
                                      withAttributes: [.font: UIFont.systemFont(ofSize: 60, weight: .bold), .foregroundColor: UIColor.white, .paragraphStyle: p])
        }
        let face = SCNMaterial(); face.diffuse.contents = img
        let red = SCNMaterial(); red.diffuse.contents = UIColor(red: 0.54, green: 0.05, blue: 0.13, alpha: 1)
        let board = SCNNode(geometry: SCNBox(width: 1.0, height: 0.39, length: 0.09, chamferRadius: 0.01))
        board.geometry?.materials = [face, red, red, red, red, red]
        board.position = SCNVector3(0, 0.52, 0)
        g.addChildNode(board)
        for x in [-0.35, 0.35] {
            let post = SCNNode(geometry: SCNBox(width: 0.05, height: 0.34, length: 0.05, chamferRadius: 0))
            post.geometry?.firstMaterial?.diffuse.contents = UIColor(white: 0.32, alpha: 1)
            post.position = SCNVector3(Float(x), 0.17, 0); g.addChildNode(post)
        }
        g.position = SCNVector3(2.15, 0, 1.05)
        g.eulerAngles.y = -0.42
        g.enumerateChildNodes { n, _ in n.castsShadow = true }
        return g
    }

    private static func groundTexture() -> UIImage {
        let size: CGFloat = 1024, u: CGFloat = 64
        func pz(_ z: CGFloat) -> CGFloat { (z + 8) * u }
        func px(_ x: CGFloat) -> CGFloat { (x + 8) * u }
        return UIGraphicsImageRenderer(size: CGSize(width: size, height: size)).image { ctx in
            let g = ctx.cgContext
            UIColor(red: 0.17, green: 0.18, blue: 0.2, alpha: 1).setFill(); g.fill(CGRect(x: 0, y: 0, width: size, height: size))
            UIColor(red: 0.19, green: 0.2, blue: 0.23, alpha: 1).setFill(); g.fill(CGRect(x: 0, y: pz(-6.2), width: size, height: pz(-0.75) - pz(-6.2)))
            for _ in 0..<26000 {
                let v = CGFloat.random(in: 0.13...0.31)
                UIColor(red: v, green: v, blue: v + 0.02, alpha: CGFloat.random(in: 0...0.5)).setFill()
                g.fill(CGRect(x: .random(in: 0...size), y: .random(in: 0...size), width: .random(in: 1...3), height: .random(in: 1...3)))
            }
            UIColor(white: 0.93, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: pz(-0.86), width: size, height: 9)); g.fill(CGRect(x: 0, y: pz(-6.2), width: size, height: 9))
            var x: CGFloat = -8
            while x < 8 { g.fill(CGRect(x: px(x), y: pz(-3.5), width: 1.3 * u, height: 10)); x += 2.2 }
            UIColor(red: 0.94, green: 0.72, blue: 0.05, alpha: 1).setFill()
            g.fill(CGRect(x: 0, y: pz(0.42), width: size, height: 10)); g.fill(CGRect(x: 0, y: pz(0.66), width: size, height: 10))
            x = -8
            while x < 8 {
                g.fill(CGRect(x: px(x), y: pz(0.02), width: 0.75 * u, height: 10))
                g.fill(CGRect(x: px(x), y: pz(-0.22), width: 0.75 * u, height: 10))
                x += 1.3
            }
            g.fill(CGRect(x: px(-0.08), y: pz(0.78), width: 10, height: size))
        }
    }

    private static func blurTexture() -> UIImage {
        UIGraphicsImageRenderer(size: CGSize(width: 128, height: 128)).image { ctx in
            let colors = [UIColor(white: 1, alpha: 0).cgColor, UIColor(red: 0.9, green: 0.92, blue: 0.96, alpha: 0.25).cgColor,
                          UIColor(red: 0.9, green: 0.92, blue: 0.96, alpha: 0.6).cgColor, UIColor(white: 1, alpha: 0).cgColor] as CFArray
            if let grad = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0.08, 0.55, 0.92, 1]) {
                ctx.cgContext.drawRadialGradient(grad, startCenter: CGPoint(x: 64, y: 64), startRadius: 0,
                                                 endCenter: CGPoint(x: 64, y: 64), endRadius: 64, options: [])
            }
        }
    }
}
