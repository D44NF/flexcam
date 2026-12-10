import SwiftUI

struct ControlBar: View {
    @EnvironmentObject private var engine: TriggerEngine

    var body: some View {
        ControlBarLayout {
            ModePicker(selection: $engine.mode)
        } shutter: {
            ShutterButton()
        } shots: {
            Filmstrip()
        }
    }
}

/// Modes on the left, shutter centered, recent shots on the right.
struct ControlBarLayout<Modes: View, Shutter: View, Shots: View>: View {
    @ViewBuilder let modes: Modes
    @ViewBuilder let shutter: Shutter
    @ViewBuilder let shots: Shots

    var body: some View {
        HStack(spacing: 24) {
            modes.frame(maxWidth: .infinity, alignment: .leading)
            shutter
            shots.frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Theme.bar)
        .overlay(alignment: .top) {
            Rectangle().fill(Theme.hairline).frame(height: 1)
        }
    }
}

struct ModePicker: View {
    @Binding var selection: TriggerMode
    @Environment(\.strings) private var s
    private let columns = Array(repeating: GridItem(.fixed(84), spacing: 6), count: 3)

    var body: some View {
        LazyVGrid(columns: columns, alignment: .leading, spacing: 6) {
            ForEach(TriggerMode.allCases) { mode in
                let selected = selection == mode
                Button {
                    selection = mode
                } label: {
                    VStack(spacing: 3) {
                        Image(systemName: mode.symbol)
                            .font(.system(size: 14, weight: .semibold))
                            .frame(height: 17)
                        Text(s.modeTitle(mode))
                            .font(.system(size: 11, weight: .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.85)
                    }
                    .frame(width: 84, height: 44)
                    .foregroundStyle(selected ? Color.black : Color.secondary)
                    .background(
                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                            .fill(selected ? Theme.gold : Color.white.opacity(0.05))
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help(s.modeSummary(mode))
            }
        }
        .frame(width: 264)
    }
}

struct ShutterButton: View {
    @EnvironmentObject private var engine: TriggerEngine
    @EnvironmentObject private var cameras: CameraManager
    @Environment(\.strings) private var s

    var body: some View {
        ShutterControl(
            mode: engine.mode,
            active: engine.isBusy || engine.isWatching,
            progress: engine.progress,
            caption: s.shutter(engine.shutterAction),
            enabled: !cameras.activeFeeds.isEmpty,
            action: engine.shutter
        )
    }
}

struct ShutterControl: View {
    let mode: TriggerMode
    /// A countdown, routine or detection is running, so the shutter shows a stop square.
    let active: Bool
    let progress: Double
    let caption: String
    let enabled: Bool
    let action: () -> Void
    @Environment(\.strings) private var s

    var body: some View {
        VStack(spacing: 6) {
            Button(action: action) {
                ZStack {
                    Circle().strokeBorder(Color.white.opacity(0.9), lineWidth: 4)
                    Circle()
                        .inset(by: 2)
                        .trim(from: 0, to: progress)
                        .stroke(Theme.gold, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    core
                }
                .frame(width: 76, height: 76)
                .contentShape(Circle())
            }
            .buttonStyle(ShutterStyle())
            .keyboardShortcut(.space, modifiers: [])
            .disabled(!enabled)
            .animation(.linear(duration: 0.12), value: progress)
            .help(s.spaceKey)

            Text(caption)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var core: some View {
        if active {
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Theme.gold)
                .frame(width: 26, height: 26)
        } else {
            Circle()
                .fill(Color.white)
                .padding(9)
                .overlay {
                    if mode != .instant {
                        Image(systemName: mode.symbol)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(.black.opacity(0.7))
                    }
                }
        }
    }
}

private struct ShutterStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.93 : 1)
            .opacity(isEnabled ? 1 : 0.35)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

struct Filmstrip: View {
    @EnvironmentObject private var library: PhotoLibrary
    @Environment(\.strings) private var s
    @State private var selected: Moment?

    var body: some View {
        FilmstripContent(moments: library.moments, onSelect: { selected = $0 }, onOpenFolder: library.openFolder)
            .sheet(item: $selected) { moment in
                MomentDetail(moment: moment)
                    .environmentObject(library)
                    .environment(\.strings, s)
            }
    }
}

struct FilmstripContent: View {
    let moments: [Moment]
    let onSelect: (Moment) -> Void
    let onOpenFolder: () -> Void
    @Environment(\.strings) private var s

    var body: some View {
        HStack(spacing: 12) {
            if moments.isEmpty {
                Text(s.shotsLandHere)
                    .font(.callout)
                    .foregroundStyle(.tertiary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(moments) { moment in
                            MomentThumb(moment: moment)
                                .onTapGesture { onSelect(moment) }
                                .help(moment.label ?? moment.date.formatted(date: .omitted, time: .standard))
                        }
                    }
                }
                .frame(maxWidth: 380, maxHeight: 64)
            }
            Button(action: onOpenFolder) {
                Image(systemName: "folder").font(.system(size: 15))
            }
            .buttonStyle(.borderless)
            .help(s.openPhotoFolder)
        }
    }
}

struct MomentThumb: View {
    let moment: Moment

    var body: some View {
        ZStack(alignment: .bottomTrailing) {
            Group {
                if let image = moment.shots.first?.thumbnail {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                } else {
                    Theme.tile
                }
            }
            .frame(width: 64, height: 64)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            if moment.shots.count > 1 {
                Text("\(moment.shots.count)")
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(.black.opacity(0.65), in: Capsule())
                    .padding(4)
            }
        }
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(Color.white.opacity(0.12))
        }
        .contentShape(Rectangle())
    }
}
