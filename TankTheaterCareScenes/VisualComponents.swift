import SwiftUI

struct TankStageCard: View {
    let draft: CareSceneDraft
    let evaluation: Evaluation

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Miniature tank stage")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                    Text(draft.stage.rawValue)
                        .font(.title2.bold())
                }
                Spacer()
                CueBadge(cue: evaluation.cue)
            }

            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(LinearGradient(colors: [draft.stage.accent.opacity(0.35), evaluation.cue.tint.opacity(0.18)], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(height: 150)
                HStack(alignment: .bottom, spacing: 12) {
                    PebbleStack(color: draft.stage.accent)
                    PlantFronds(color: evaluation.cue.tint)
                    FishMark(color: evaluation.cue.tint)
                    Spacer()
                    WaterColumn(color: evaluation.cue.tint)
                }
                .padding(18)
            }
            .accessibilityLabel("Miniature tank stage with \(evaluation.cue.rawValue) water cue color")

            Text(evaluation.reason)
                .font(.callout)
        }
        .padding()
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }
}

struct CueBadge: View {
    let cue: CareCue

    var body: some View {
        Text(cue.rawValue)
            .font(.headline)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(cue.tint.opacity(0.18), in: Capsule())
            .foregroundStyle(cue.tint)
            .accessibilityLabel("Care Scene cue \(cue.rawValue)")
    }
}

struct ComparisonStrip: View {
    let text: String

    var body: some View {
        Label(text, systemImage: "arrow.left.arrow.right.circle.fill")
            .font(.subheadline.weight(.semibold))
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .accessibilityLabel("Saved Care Scene comparison: \(text)")
    }
}

private struct PebbleStack: View {
    let color: Color
    var body: some View {
        VStack(spacing: 3) {
            Circle().fill(color.opacity(0.65)).frame(width: 20, height: 20)
            Circle().fill(.white.opacity(0.75)).frame(width: 12, height: 12)
            Circle().fill(color.opacity(0.45)).frame(width: 28, height: 14)
        }
    }
}

private struct PlantFronds: View {
    let color: Color
    var body: some View {
        HStack(alignment: .bottom, spacing: -5) {
            Capsule().fill(color.opacity(0.75)).frame(width: 10, height: 74).rotationEffect(.degrees(-12))
            Capsule().fill(color.opacity(0.55)).frame(width: 9, height: 92)
            Capsule().fill(color.opacity(0.65)).frame(width: 10, height: 62).rotationEffect(.degrees(13))
        }
    }
}

private struct FishMark: View {
    let color: Color
    var body: some View {
        HStack(spacing: -4) {
            Capsule().fill(color).frame(width: 44, height: 24)
            Triangle().fill(color.opacity(0.85)).frame(width: 22, height: 24)
        }
        .padding(.bottom, 42)
    }
}

private struct WaterColumn: View {
    let color: Color
    var body: some View {
        VStack(spacing: 8) {
            ForEach(0..<4, id: \.self) { index in
                Circle().stroke(color.opacity(0.55), lineWidth: 2).frame(width: CGFloat(12 + index * 5), height: CGFloat(12 + index * 5))
            }
        }
    }
}

private struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
