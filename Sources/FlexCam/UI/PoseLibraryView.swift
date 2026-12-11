import SwiftUI

/// Every pose with an animated figure, the muscles it shows and how to hit it.
/// With a `selection`, rows get a checkbox and the chosen poses can be dragged into order.
struct PoseLibraryView: View {
    var selection: Binding<[BodybuildingPose]>?
    /// Freezes the figure for screenshots; nil animates it.
    var figureProgress: CGFloat?
    var onDone: (() -> Void)?
    @State private var focused: BodybuildingPose?
    @Environment(\.strings) private var s

    init(selection: Binding<[BodybuildingPose]>? = nil, focused: BodybuildingPose? = nil,
         figureProgress: CGFloat? = nil, onDone: (() -> Void)? = nil) {
        self.selection = selection
        self.figureProgress = figureProgress
        self.onDone = onDone
        _focused = State(initialValue: focused ?? selection?.wrappedValue.first ?? .frontDoubleBiceps)
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 0) {
                list.frame(width: 300)
                Rectangle().fill(Theme.hairline).frame(width: 1)
                PoseDetail(
                    pose: focused ?? .frontDoubleBiceps,
                    progress: figureProgress,
                    isSelected: selection.map { $0.wrappedValue.contains(focused ?? .frontDoubleBiceps) },
                    onToggle: { toggle(focused ?? .frontDoubleBiceps) }
                )
            }
            if let onDone {
                Rectangle().fill(Theme.hairline).frame(height: 1)
                HStack {
                    if let selection, selection.wrappedValue.isEmpty {
                        Text(s.pickAPose).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button(s.done, action: onDone)
                        .keyboardShortcut(.defaultAction)
                        .disabled(selection?.wrappedValue.isEmpty == true)
                }
                .padding(14)
            }
        }
        .background(Theme.stage)
    }

    private var list: some View {
        List(selection: $focused) {
            if let selection {
                Section {
                    ForEach(selection.wrappedValue) { pose in
                        row(pose, numbered: selection.wrappedValue.firstIndex(of: pose).map { $0 + 1 })
                    }
                    .onMove { selection.wrappedValue.move(fromOffsets: $0, toOffset: $1) }
                } header: {
                    Text(s.yourSelection(selection.wrappedValue.count))
                } footer: {
                    if selection.wrappedValue.count > 1 {
                        Text(s.dragToReorder).font(.caption).foregroundStyle(.tertiary)
                    }
                }
            }
            ForEach(PoseGroup.allCases) { group in
                Section(s.poseGroup(group)) {
                    ForEach(group.poses) { pose in row(pose, numbered: nil) }
                }
            }
        }
        .listStyle(.sidebar)
        .scrollContentBackground(.hidden)
        .background(Color(white: 0.115))
    }

    private func row(_ pose: BodybuildingPose, numbered: Int?) -> some View {
        HStack(spacing: 10) {
            if let numbered {
                Text("\(numbered)")
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
                    .frame(width: 18, alignment: .trailing)
            }
            PoseFigureView(pose: pose, progress: 1, color: Color(white: 0.75))
                .frame(width: 26, height: 40)
            VStack(alignment: .leading, spacing: 1) {
                Text(pose.title).lineLimit(1)
                Text(pose.muscles.prefix(3).map(s.muscle).joined(separator: " · "))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 4)
            if let selection {
                let chosen = selection.wrappedValue.contains(pose)
                Button { toggle(pose) } label: {
                    Image(systemName: chosen ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 15))
                        .foregroundStyle(chosen ? Theme.gold : Color.secondary)
                }
                .buttonStyle(.borderless)
                .help(chosen ? s.removePose : s.addPose)
            }
        }
        .tag(pose)
    }

    private func toggle(_ pose: BodybuildingPose) {
        guard let selection else { return }
        if let index = selection.wrappedValue.firstIndex(of: pose) {
            selection.wrappedValue.remove(at: index)
        } else {
            selection.wrappedValue.append(pose)
        }
    }
}

/// One pose explained: the animated figure with its muscles lit, then how to hit it.
struct PoseDetail: View {
    let pose: BodybuildingPose
    let progress: CGFloat?
    /// nil when the library isn't choosing poses.
    let isSelected: Bool?
    let onToggle: () -> Void
    @Environment(\.strings) private var s

    var body: some View {
        let guide = s.poseGuide(pose)
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ZStack {
                    LinearGradient(colors: [Color(white: 0.13), Color(white: 0.05)], startPoint: .top, endPoint: .bottom)
                    RadialGradient(colors: [Theme.gold.opacity(0.22), .clear], center: .top, startRadius: 0, endRadius: 320)
                    PoseFigureView(pose: pose, highlighted: Set(pose.muscles.map(\.part)), progress: progress)
                        .padding(.vertical, 22)
                        .id(pose)
                }
                .frame(height: 300)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.hairline))

                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(s.poseGroup(pose.group).uppercased())
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Theme.gold)
                        Text(pose.title.uppercased())
                            .font(Theme.display(34))
                    }
                    Spacer()
                    if let isSelected {
                        Button(action: onToggle) {
                            Label(isSelected ? s.removePose : s.addPose,
                                  systemImage: isSelected ? "minus.circle" : "plus.circle")
                        }
                        .controlSize(.large)
                    }
                }
                Text(guide.summary)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                heading(s.musclesHeading)
                FlowLayout(spacing: 6) {
                    ForEach(pose.muscles, id: \.self) { muscle in
                        Text(s.muscle(muscle))
                            .font(.callout.weight(.medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Theme.gold.opacity(0.16), in: Capsule())
                            .foregroundStyle(Theme.gold)
                    }
                }

                heading(s.howToHeading)
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(guide.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .firstTextBaseline, spacing: 10) {
                            Text("\(index + 1)")
                                .font(.callout.weight(.bold))
                                .monospacedDigit()
                                .foregroundStyle(Theme.gold)
                                .frame(width: 16, alignment: .trailing)
                            Text(step).fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }

                heading(s.tipHeading)
                Label(guide.tip, systemImage: "lightbulb")
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(24)
            .frame(maxWidth: 640, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.bottom, -10)
    }
}

/// Lays out views left to right and wraps to a new line when the row is full.
struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(subviews, width: proposal.width ?? .infinity)
        return CGSize(width: proposal.width ?? rows.map(\.width).max() ?? 0,
                      height: rows.last.map { $0.y + $0.height } ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for row in arrange(subviews, width: bounds.width) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: bounds.minY + row.y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
        }
    }

    private func arrange(_ subviews: Subviews, width: CGFloat) -> [(indices: [Int], y: CGFloat, width: CGFloat, height: CGFloat)] {
        var rows: [(indices: [Int], y: CGFloat, width: CGFloat, height: CGFloat)] = []
        var current: [Int] = []
        var x: CGFloat = 0
        var y: CGFloat = 0
        var height: CGFloat = 0
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            if !current.isEmpty, x + size.width > width {
                rows.append((current, y, x - spacing, height))
                y += height + spacing
                current = []
                x = 0
                height = 0
            }
            current.append(index)
            x += size.width + spacing
            height = max(height, size.height)
        }
        if !current.isEmpty { rows.append((current, y, x - spacing, height)) }
        return rows
    }
}
