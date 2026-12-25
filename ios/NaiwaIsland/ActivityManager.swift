import ActivityKit
import Foundation
import UIKit

@MainActor
final class ActivityManager: ObservableObject {
    @Published var isOnIsland = false
    @Published var statusText = "还没上岛"
    @Published var startedAt: Date?
    @Published var isBusy = false

    private var activity: Activity<IslandAttributes>? {
        Activity<IslandAttributes>.activities.first
    }

    static func currentBattery() -> Int {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let level = UIDevice.current.batteryLevel
        return level < 0 ? -1 : Int((level * 100).rounded())
    }

    func refreshState() {
        if let current = activity {
            isOnIsland = true
            startedAt = current.content.state.startedAt
            statusText = "奶娃已上岛，回到桌面或打开其他 App 就能看到它"
        } else {
            isOnIsland = false
            startedAt = nil
            statusText = "还没上岛"
        }
    }

    func start(state: IslandAttributes.ContentState) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            statusText = "实时活动被关了：去 设置 → 奶娃上岛 → 实时活动 打开"
            return
        }
        for old in Activity<IslandAttributes>.activities {
            await old.end(nil, dismissalPolicy: .immediate)
        }
        do {
            let content = ActivityContent(state: state, staleDate: Date().addingTimeInterval(12 * 3600))
            _ = try Activity<IslandAttributes>.request(
                attributes: IslandAttributes(title: "奶娃上岛"),
                content: content,
                pushType: nil
            )
        } catch {
            statusText = "上岛失败：\(error.localizedDescription)"
        }
        refreshState()
    }

    func update(state: IslandAttributes.ContentState) async {
        guard let current = activity else { return }
        var next = state
        next.startedAt = current.content.state.startedAt
        await current.update(ActivityContent(state: next, staleDate: Date().addingTimeInterval(12 * 3600)))
        refreshState()
    }

    func stop() async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }
        for current in Activity<IslandAttributes>.activities {
            await current.end(nil, dismissalPolicy: .immediate)
        }
        refreshState()
    }
}
