import SwiftUI
import Vision

/// Draws a `PoseFigure` as a chunky silhouette: round-capped limbs, a V-shaped torso and a head.
enum FigureRenderer {
    struct Style {
        var body: Color
        var highlight: Color = Theme.gold
        var highlighted: Set<PoseFigure.Part> = []
        /// Applied to the whole figure at once, so overlapping limbs don't stack up.
        var opacity: Double = 1
    }

    /// `unit` is one torso length in points; `place` turns figure coordinates into view points.
    static func draw(_ figure: PoseFigure, in context: GraphicsContext, unit: CGFloat, style: Style, place: (CGPoint) -> CGPoint) {
        let j = figure.joints
        func color(_ part: PoseFigure.Part?) -> GraphicsContext.Shading {
            .color(part.map(style.highlighted.contains) == true ? style.highlight : style.body)
        }
        var layer = context
        layer.opacity = style.opacity
        layer.drawLayer { g in
            func limb(_ a: VNHumanBodyPoseObservation.JointName, _ b: VNHumanBodyPoseObservation.JointName, width: CGFloat, part: PoseFigure.Part) {
                guard let pa = j[a], let pb = j[b] else { return }
                var path = Path()
                path.move(to: place(pa))
                path.addLine(to: place(pb))
                g.stroke(path, with: color(part), style: StrokeStyle(lineWidth: width * unit, lineCap: .round))
            }
            func disc(_ center: CGPoint, radius: CGFloat, part: PoseFigure.Part?) {
                let c = place(center)
                g.fill(Path(ellipseIn: CGRect(x: c.x - radius * unit, y: c.y - radius * unit, width: radius * unit * 2, height: radius * unit * 2)), with: color(part))
            }

            limb(.rightHip, .rightKnee, width: 0.32, part: .thighs)
            limb(.leftHip, .leftKnee, width: 0.32, part: .thighs)
            limb(.rightKnee, .rightAnkle, width: 0.22, part: .shins)
            limb(.leftKnee, .leftAnkle, width: 0.22, part: .shins)

            if let rs = j[.rightShoulder], let ls = j[.leftShoulder], let rh = j[.rightHip], let lh = j[.leftHip] {
                var torso = Path()
                torso.addLines([place(rs), place(ls), place(lh), place(rh)])
                torso.closeSubpath()
                g.fill(torso, with: color(.torso))
                // The stroke gives side views some depth instead of a paper-thin torso.
                g.stroke(torso, with: color(.torso), style: StrokeStyle(lineWidth: 0.3 * unit, lineJoin: .round))
            }
            if let neck = j[.neck] {
                var path = Path()
                path.move(to: place(neck))
                path.addLine(to: place(figure.head))
                g.stroke(path, with: color(nil), style: StrokeStyle(lineWidth: 0.16 * unit, lineCap: .round))
            }
            disc(figure.head, radius: 0.18, part: nil)

            for side in [(VNHumanBodyPoseObservation.JointName.rightShoulder, VNHumanBodyPoseObservation.JointName.rightElbow, VNHumanBodyPoseObservation.JointName.rightWrist),
                         (.leftShoulder, .leftElbow, .leftWrist)] {
                limb(side.0, side.1, width: 0.26, part: .upperArms)
                limb(side.1, side.2, width: 0.2, part: .forearms)
                if let wrist = j[side.2] { disc(wrist, radius: 0.12, part: .forearms) }
                if let shoulder = j[side.0] { disc(shoulder, radius: 0.17, part: .shoulders) }
            }
        }
    }
}

/// A pose's figure, either playing the pose on a loop or frozen at one moment.
struct PoseFigureView: View {
    let pose: BodybuildingPose
    var highlighted: Set<PoseFigure.Part> = []
    /// nil plays the animation; 0 to 1 draws one frame, from relaxed to the full pose.
    var progress: CGFloat?
    var color = Color(white: 0.86)

    var body: some View {
        if let progress {
            figure(at: progress)
        } else {
            TimelineView(.animation) { timeline in
                figure(at: PoseAnimation.progress(at: timeline.date))
            }
        }
    }

    private func figure(at t: CGFloat) -> some View {
        Canvas { context, size in
            let target = PoseFigure.figure(for: pose)
            let figure = PoseFigure.relaxed(target.facing).blended(to: target, t: t)
            // A fixed box in figure units, so every pose and frame draws at the same scale.
            let box = CGRect(x: -1.25, y: -2.85, width: 2.5, height: 4.05)
            let unit = min(size.width / box.width, size.height / box.height)
            let top = (size.height - box.height * unit) / 2
            let style = FigureRenderer.Style(body: color, highlighted: highlighted)
            FigureRenderer.draw(figure, in: context, unit: unit, style: style) { p in
                CGPoint(x: size.width / 2 + p.x * unit, y: top + (box.maxY - p.y) * unit)
            }
        }
    }
}
