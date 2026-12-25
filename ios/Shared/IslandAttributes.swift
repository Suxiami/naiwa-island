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
        /// 岛上姿势帧 0/1 交替，配合 update 过渡动画让奶娃动起来。
        var poseFrame: Int = 0

        init(skinID: Int, petName: String, message: String, startedAt: Date,
             mode: String, targetAt: Date?, colorHex: String, batteryLevel: Int,
             useCustomImage: Bool, imageVersion: Int, poseFrame: Int = 0) {
            self.skinID = skinID
            self.petName = petName
            self.message = message
            self.startedAt = startedAt
            self.mode = mode
            self.targetAt = targetAt
            self.colorHex = colorHex
            self.batteryLevel = batteryLevel
            self.useCustomImage = useCustomImage
            self.imageVersion = imageVersion
            self.poseFrame = poseFrame
        }

        enum CodingKeys: String, CodingKey {
            case skinID, petName, message, startedAt, mode, targetAt
            case colorHex, batteryLevel, useCustomImage, imageVersion, poseFrame
        }

        /// 旧版活动没有 poseFrame，解码要容错，升级后旧岛不能白屏。
        init(from decoder: Decoder) throws {
            let c = try decoder.container(keyedBy: CodingKeys.self)
            skinID = try c.decodeIfPresent(Int.self, forKey: .skinID) ?? 0
            petName = try c.decodeIfPresent(String.self, forKey: .petName) ?? "奶娃"
            message = try c.decodeIfPresent(String.self, forKey: .message) ?? "陪你一会儿"
            startedAt = try c.decodeIfPresent(Date.self, forKey: .startedAt) ?? Date()
            mode = try c.decodeIfPresent(String.self, forKey: .mode) ?? IslandMode.companion.rawValue
            targetAt = try c.decodeIfPresent(Date.self, forKey: .targetAt)
            colorHex = try c.decodeIfPresent(String.self, forKey: .colorHex) ?? "FFFFFF"
            batteryLevel = try c.decodeIfPresent(Int.self, forKey: .batteryLevel) ?? -1
            useCustomImage = try c.decodeIfPresent(Bool.self, forKey: .useCustomImage) ?? false
            imageVersion = try c.decodeIfPresent(Int.self, forKey: .imageVersion) ?? 0
            poseFrame = try c.decodeIfPresent(Int.self, forKey: .poseFrame) ?? 0
        }
    }
    var title: String
}
