import ActivityKit
import Foundation

enum IslandMode: String, CaseIterable, Identifiable {
    case companion = "陪伴"
    case countdown = "倒计时"
    case pomodoro = "番茄钟"
    case battery = "电量"
    case date = "日期"
    case todo = "待办"
    case water = "喝水"
    var id: String { rawValue }
    var icon: String {
        switch self {
        case .companion: return "heart.fill"
        case .countdown: return "hourglass"
        case .pomodoro: return "timer"
        case .battery: return "battery.75percent"
        case .date: return "calendar"
        case .todo: return "checklist"
        case .water: return "drop.fill"
        }
    }
}

struct IslandAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var skinID: Int
        var petName: String
        var message: String
        var startedAt: Date
        var mode: String
        var targetAt: Date?
        var colorHex: String
        var batteryLevel: Int
        var useCustomImage: Bool
        var imageVersion: Int
    }
    var title: String
}
