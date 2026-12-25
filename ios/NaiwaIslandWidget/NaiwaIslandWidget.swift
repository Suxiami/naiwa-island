import ActivityKit
import SwiftUI
import WidgetKit

@main
struct NaiwaIslandWidgetBundle: WidgetBundle {
    var body: some Widget {
        NaiwaLiveActivity()
        NaiwaHomeWidget()
    }
}

// MARK: - 共用显示逻辑

enum IslandDisplay {
    static func dateText() -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 EEE"
        return f.string(from: Date())
    }
}

struct ModeRightView: View {
    var state: IslandAttributes.ContentState
    var compact: Bool
    var body: some View {
        let color = Color(hex: state.colorHex)
        switch state.mode {
        case IslandMode.countdown.rawValue, IslandMode.pomodoro.rawValue:
            if let target = state.targetAt, target > Date() {
                Text(timerInterval: Date()...target, countsDown: true)
                    .font(compact ? .caption2 : .headline)
                    .monospacedDigit()
                    .foregroundStyle(color)
                    .lineLimit(1)
                    .frame(maxWidth: compact ? 72 : 110)
            } else {
                Text("时间到").font(compact ? .caption2 : .headline).foregroundStyle(color)
            }
        case IslandMode.battery.rawValue:
            HStack(spacing: 3) {
                Image(systemName: batteryIcon)
                Text(state.batteryLevel >= 0 ? "\(state.batteryLevel)%" : "--%")
                    .monospacedDigit()
            }
            .font(compact ? .caption2 : .headline)
            .foregroundStyle(color)
        case IslandMode.date.rawValue:
            Text(IslandDisplay.dateText())
                .font(compact ? .caption2 : .headline)
                .foregroundStyle(color)
                .lineLimit(1)
                .frame(maxWidth: compact ? 76 : 130)
        default:
            Text(state.message)
                .font(compact ? .caption2 : .headline)
                .foregroundStyle(color)
                .lineLimit(1)
                .frame(maxWidth: compact ? 72 : 140)
        }
    }
    private var batteryIcon: String {
        switch state.batteryLevel {
        case 88...100: return "battery.100percent"
        case 63...87: return "battery.75percent"
        case 38...62: return "battery.50percent"
        case 13...37: return "battery.25percent"
        default: return "battery.0percent"
        }
    }
}

// MARK: - Live Activity / 灵动岛

struct NaiwaLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: IslandAttributes.self) { context in
            HStack(spacing: 14) {
                PetOrImageView(skinID: context.state.skinID,
                               useCustomImage: context.state.useCustomImage,
                               imageVersion: context.state.imageVersion,
                               poseFrame: context.state.poseFrame)
                    .frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 3) {
                    Text(context.state.petName.isEmpty ? "奶娃" : context.state.petName).font(.headline).foregroundStyle(.white)
                    Text(context.state.message.isEmpty ? "陪你一会儿" : context.state.message)
                        .font(.subheadline).foregroundStyle(.white.opacity(0.75)).lineLimit(1)
                }
                Spacer()
                Image(systemName: "heart.fill")
                    .foregroundStyle(.pink)
                    .symbolEffect(.bounce, value: context.state.poseFrame)
                VStack(alignment: .trailing, spacing: 3) {
                    ModeRightView(state: context.state, compact: false)
                    Text(context.state.mode).font(.caption).foregroundStyle(.white.opacity(0.6))
                }
            }
            .padding(16)
            .activityBackgroundTint(Color(red: 0.10, green: 0.09, blue: 0.06))
            .activitySystemActionForegroundColor(Color.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    PetOrImageView(skinID: context.state.skinID,
                                   useCustomImage: context.state.useCustomImage,
                                   imageVersion: context.state.imageVersion,
                               poseFrame: context.state.poseFrame)
                        .frame(width: 52, height: 52)
                        .padding(.leading, 6)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        ModeRightView(state: context.state, compact: false)
                        Text(context.state.mode).font(.caption2).foregroundStyle(.secondary)
                    }
                    .padding(.trailing, 6)
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(context.state.petName).font(.headline)
                        Text(context.state.message)
                            .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        Image(systemName: "heart.fill")
                            .foregroundStyle(.pink)
                            .symbolEffect(.bounce, value: context.state.poseFrame)
                        Text("已陪伴").font(.caption).foregroundStyle(.secondary)
                        Text(context.state.startedAt, style: .timer)
                            .font(.caption).monospacedDigit()
                        ProgressView(timerInterval: context.state.startedAt...context.state.startedAt.addingTimeInterval(3600),
                                     countsDown: false)
                            .progressViewStyle(.linear)
                            .tint(.orange)
                            .frame(maxWidth: 90)
                    }
                }
            } compactLeading: {
                PetOrImageView(skinID: context.state.skinID,
                               useCustomImage: context.state.useCustomImage,
                               imageVersion: context.state.imageVersion,
                               poseFrame: context.state.poseFrame)
                    .frame(width: 26, height: 26)
                    .id("compact-\(context.state.skinID)-\(context.state.poseFrame)")
                    .transition(.scale(scale: 0.75).combined(with: .opacity))
            } compactTrailing: {
                ModeRightView(state: context.state, compact: true)
            } minimal: {
                PetOrImageView(skinID: context.state.skinID,
                               useCustomImage: context.state.useCustomImage,
                               imageVersion: context.state.imageVersion,
                               poseFrame: context.state.poseFrame)
                    .frame(width: 24, height: 24)
            }
            .keylineTint(Color.orange)
        }
    }
}

// MARK: - 桌面小组件

struct HomeEntry: TimelineEntry {
    var date: Date
    var skinID: Int
    var petName: String
    var message: String
    var useCustomImage: Bool
}

struct HomeProvider: TimelineProvider {
    func placeholder(in context: Context) -> HomeEntry {
        HomeEntry(date: Date(), skinID: 0, petName: "奶娃", message: "陪你一会儿", useCustomImage: false)
    }
    func getSnapshot(in context: Context, completion: @escaping (HomeEntry) -> Void) {
        completion(load())
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<HomeEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [load()], policy: .after(next)))
    }
    private func load() -> HomeEntry {
        let d = SharedStore.defaults
        let name = (d.string(forKey: "petName") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let msg = (d.string(forKey: "message") ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        return HomeEntry(
            date: Date(),
            skinID: d.integer(forKey: "skinID"),
            petName: name.isEmpty ? "奶娃" : name,
            message: msg.isEmpty ? "陪你一会儿" : msg,
            useCustomImage: d.bool(forKey: "useCustomImage")
        )
    }
}

struct HomeWidgetView: View {
    var entry: HomeEntry
    @Environment(\.widgetFamily) private var family
    var body: some View {
        Group {
            if family == .accessoryCircular {
                PetOrImageView(skinID: entry.skinID, useCustomImage: entry.useCustomImage)
                    .clipShape(Circle())
            } else if family == .accessoryRectangular {
                HStack(spacing: 8) {
                    PetOrImageView(skinID: entry.skinID, useCustomImage: entry.useCustomImage)
                        .frame(width: 36, height: 36)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.petName).font(.headline).lineLimit(1)
                        Text(entry.message).font(.caption).lineLimit(1)
                    }
                }
            } else {
                VStack(spacing: 6) {
                    PetOrImageView(skinID: entry.skinID, useCustomImage: entry.useCustomImage)
                        .frame(width: family == .systemSmall ? 64 : 72,
                               height: family == .systemSmall ? 64 : 72)
                    Text(entry.petName).font(.headline).lineLimit(1)
                    Text(entry.message).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                    Text(IslandDisplay.dateText()).font(.caption2).foregroundStyle(.secondary)
                    if family != .systemSmall {
                        Text("点我打开奶娃上岛").font(.caption2).foregroundStyle(.orange)
                    }
                }
            }
        }
        .widgetURL(URL(string: "naiwaisland://open"))
        .containerBackground(Color(red: 0.99, green: 0.95, blue: 0.85), for: .widget)
    }
}

struct NaiwaHomeWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NaiwaHomeWidget", provider: HomeProvider()) { entry in
            HomeWidgetView(entry: entry)
        }
        .configurationDisplayName("奶娃上岛")
        .description("奶娃陪你，点按打开 App 上岛")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular])
    }
}
