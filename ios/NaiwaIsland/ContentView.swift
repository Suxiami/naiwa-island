import Network
import PhotosUI
import SwiftUI
import UIKit
import WidgetKit

struct ContentView: View {
    @StateObject private var manager = ActivityManager()
    @AppStorage("skinID") private var skinID = 0
    @AppStorage("petName") private var petName = "奶娃"
    @AppStorage("message") private var message = "陪你一会儿"
    @AppStorage("mode") private var modeRaw = IslandMode.companion.rawValue
    @AppStorage("colorHex") private var colorHex = "FFFFFF"
    @AppStorage("useCustomImage") private var useCustomImage = false
    @AppStorage("imageVersion") private var imageVersion = 0
    @AppStorage("pomodoroMinutes") private var pomodoroMinutes = 25

    @State private var tab: Tab = .island
    @State private var countdownTarget = Date().addingTimeInterval(3600)
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var textColor = Color.white
    @State private var appeared = false
    @State private var breathe = false
    @State private var poseFrame = 0
    @State private var batteryLevel = ActivityManager.currentBattery()
    @State private var batteryState: UIDevice.BatteryState = .unknown
    @State private var onWiFi = true
    private let poseTimer = Timer.publish(every: 2.4, on: .main, in: .common).autoconnect()
    private let pathMonitor = NWPathMonitor()
    @Namespace private var selectionNS
    @FocusState private var editing: Bool
    @Environment(\.scenePhase) private var scenePhase

    enum Tab { case widget, island }

    private var mode: IslandMode { IslandMode(rawValue: modeRaw) ?? .companion }
    private var versionText: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "版本 \(v) (\(b))"
    }

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 20) {
                    Text("小组件与灵动岛")
                        .font(.largeTitle.bold())
                        .foregroundStyle(Color.black)
                    segmented
                    if tab == .island {
                        islandTab
                    } else {
                        widgetTab
                    }
                    Text(versionText).font(.footnote).foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.top, 4)
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 24)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)
            }
            .background(Color(red: 0.975, green: 0.972, blue: 0.965))
            .scrollDismissesKeyboard(.interactively)
            .preferredColorScheme(.light)
            .onAppear {
                UIDevice.current.isBatteryMonitoringEnabled = true
                refreshBattery()
                pathMonitor.pathUpdateHandler = { path in
                    DispatchQueue.main.async { onWiFi = path.usesInterfaceType(.wifi) }
                }
                pathMonitor.start(queue: DispatchQueue(label: "naiwa.path"))
                manager.refreshState()
                textColor = Color(hex: colorHex)
                withAnimation(.spring(response: 0.65, dampingFraction: 0.82)) { appeared = true }
                withAnimation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true)) { breathe = true }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    manager.refreshState()
                    refreshBattery()
                    if manager.isOnIsland { pushUpdate() }
                }
            }
            .onTapGesture { editing = false }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let img = UIImage(data: data) {
                        applyCustomImage(img)
                    }
                }
            }
            .sheet(isPresented: $showCamera) {
                CameraPicker { img in applyCustomImage(img) }
                    .ignoresSafeArea()
            }
            .onReceive(poseTimer) { _ in
                // App 在前台且奶娃在岛上时，交替姿势帧推 update，岛上奶娃持续轻摇呼吸。
                guard manager.isOnIsland, scenePhase == .active else { return }
                poseFrame = poseFrame == 0 ? 1 : 0
                refreshBattery()
                pushUpdate()
            }
            .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryLevelDidChangeNotification)) { _ in
                refreshBattery()
                if manager.isOnIsland { pushUpdate() }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)) { _ in
                refreshBattery()
                if manager.isOnIsland { pushUpdate() }
            }
    }

    private func refreshBattery() {
        batteryLevel = ActivityManager.currentBattery()
        batteryState = UIDevice.current.batteryState
    }

    // MARK: - 状态构建

    private func makeState() -> IslandAttributes.ContentState {
        let name = petName.trimmingCharacters(in: .whitespacesAndNewlines)
        var msg = message.trimmingCharacters(in: .whitespacesAndNewlines)
        var target: Date?
        switch mode {
        case .countdown:
            target = countdownTarget
            if msg.isEmpty { msg = "倒计时" }
        case .pomodoro:
            target = Date().addingTimeInterval(Double(pomodoroMinutes) * 60)
            if msg.isEmpty { msg = "专注中" }
        case .water:
            if msg.isEmpty || msg == "陪你一会儿" { msg = "记得喝水 💧" }
        case .todo:
            if msg.isEmpty { msg = "待办事项" }
        default:
            if msg.isEmpty { msg = "陪你一会儿" }
        }
        return IslandAttributes.ContentState(
            skinID: skinID,
            petName: name.isEmpty ? "奶娃" : name,
            message: msg,
            startedAt: Date(),
            mode: mode.rawValue,
            targetAt: target,
            colorHex: colorHex,
            batteryLevel: ActivityManager.currentBattery(),
            useCustomImage: useCustomImage,
            imageVersion: imageVersion,
            poseFrame: poseFrame
        )
    }

    /// 切皮肤/模式只 update 进行中的活动，不重复启动。
    private func pushUpdate() {
        SharedStore.saveSettings(skinID: skinID, petName: petName, message: message, useCustomImage: useCustomImage)
        WidgetCenter.shared.reloadAllTimelines()
        guard manager.isOnIsland else { return }
        Task { await manager.update(state: makeState()) }
    }

    private func applyCustomImage(_ img: UIImage) {
        let square = centerSquare(img, maxSide: 512)
        if SharedStore.saveImage(square) {
            useCustomImage = true
            imageVersion += 1
            pushUpdate()
        }
    }

    private func centerSquare(_ img: UIImage, maxSide: CGFloat) -> UIImage {
        let side = min(img.size.width, img.size.height)
        let rect = CGRect(x: (img.size.width - side) / 2, y: (img.size.height - side) / 2, width: side, height: side)
        guard let cg = img.cgImage?.cropping(to: rect) else { return img }
        let cropped = UIImage(cgImage: cg, scale: img.scale, orientation: img.imageOrientation)
        let outSide = min(maxSide, side)
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: outSide, height: outSide))
        return renderer.image { _ in
            cropped.draw(in: CGRect(x: 0, y: 0, width: outSide, height: outSide))
        }
    }

    // MARK: - 分段选择

    private var segmented: some View {
        HStack(spacing: 4) {
            segmentButton(title: "小组件", value: .widget)
            segmentButton(title: "灵动岛", value: .island)
        }
        .padding(4)
        .background(Color(.systemGray6), in: Capsule())
    }

    private func segmentButton(title: String, value: Tab) -> some View {
        Button {
            withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { tab = value }
        } label: {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .foregroundStyle(tab == value ? Color.white : Color.secondary)
                .background {
                    if tab == value {
                        Capsule().fill(Color.black)
                            .matchedGeometryEffect(id: "tabSelection", in: selectionNS)
                    }
                }
        }
        .buttonStyle(.plain)
    }

    // MARK: - 灵动岛页（主布局，参照截图）

    @ViewBuilder
    private var islandTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("奶娃登岛啦！").font(.title2.bold())
            Text("开启后，奶娃会从灵动岛里探出头来陪着你；没有灵动岛的 iPhone 和 iPad 会显示在锁屏上。")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        previewBar
        skinGrid
        actionButton
        statusFootnote
        Divider().padding(.top, 6)
        Text("更多玩法").font(.headline).tracking(0.2)
        modePicker
        modeOptions
        imageCard
        customizeCard
    }

    private var previewBar: some View {
        HStack(spacing: 10) {
            TimelineView(.periodic(from: .now, by: 20)) { ctx in
                Text(ctx.date, format: .dateTime.hour().minute())
                    .font(.subheadline.weight(.semibold)).foregroundStyle(.black.opacity(0.8))
                    .monospacedDigit()
            }
            Spacer(minLength: 0)
            HStack(spacing: 0) {
                previewPet
                    .frame(width: 46, height: 42)
                    .offset(y: breathe ? -2 : 2)
                    .rotationEffect(.degrees(breathe ? -2.5 : 2.5))
                    .animation(.easeInOut(duration: 1.7).repeatForever(autoreverses: true), value: breathe)
                Spacer(minLength: 0)
                Circle().fill(Color.white.opacity(0.16)).frame(width: 10, height: 10)
                    .padding(.trailing, 16)
            }
            .frame(minWidth: 160, maxWidth: 215)
            .frame(height: 42)
            .background(Color.black, in: Capsule())
            .clipShape(Capsule())
            .shadow(color: .black.opacity(0.16), radius: 8, y: 3)
            .animation(.spring(response: 0.45, dampingFraction: 0.72), value: skinID)
            .animation(.spring(response: 0.45, dampingFraction: 0.72), value: useCustomImage)
            Spacer(minLength: 0)
            HStack(spacing: 6) {
                Image(systemName: onWiFi ? "wifi" : "antenna.radiowaves.left.and.right")
                if batteryState == .charging || batteryState == .full {
                    Image(systemName: "bolt.fill").font(.caption2)
                }
                Image(systemName: previewBatteryIcon)
                if batteryLevel >= 0 {
                    Text("\(batteryLevel)").font(.caption.weight(.semibold)).monospacedDigit()
                }
            }
            .font(.subheadline)
            .foregroundStyle(.black.opacity(0.8))
        }
        .padding(.horizontal, 18)
        .frame(height: 84)
        .background(Color(red: 0.97, green: 0.94, blue: 0.88), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
    }

    private var previewBatteryIcon: String {
        switch batteryLevel {
        case 88...100: return "battery.100percent"
        case 63...87: return "battery.75percent"
        case 38...62: return "battery.50percent"
        case 13...37: return "battery.25percent"
        default: return "battery.0percent"
        }
    }

    @ViewBuilder
    private var previewPet: some View {
        if useCustomImage, let img = SharedStore.loadImage() {
            Image(uiImage: img)
                .resizable().scaledToFill()
                .frame(width: 36, height: 36)
                .clipShape(Circle())
                .padding(.leading, 5)
                .id("custom-\(imageVersion)")
                .transition(.scale(scale: 0.6).combined(with: .opacity))
        } else {
            PetView(skinID: skinID, poseFrame: poseFrame)
                .id("skin-\(skinID)")
                .transition(.scale(scale: 0.6).combined(with: .opacity))
        }
    }

    private var skinGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选择灵动岛皮肤").font(.headline).tracking(0.2)
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 14),
                                GridItem(.flexible(), spacing: 14),
                                GridItem(.flexible(), spacing: 14)], spacing: 16) {
                ForEach(Array(PetSkins.displayOrder.enumerated()), id: \.element.id) { index, skin in
                    skinTile(skin: skin, index: index)
                }
            }
        }
    }

    private func skinTile(skin: PetSkin, index: Int) -> some View {
        let selected = skinID == skin.id && !useCustomImage
        return Button {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                skinID = skin.id
                useCustomImage = false
            }
            pushUpdate()
        } label: {
            VStack(spacing: 6) {
                ZStack(alignment: .topTrailing) {
                    Color.black
                    PetView(skinID: skin.id, poseFrame: selected ? poseFrame : (breathe ? 1 : 0))
                        .offset(y: breathe ? -2.5 : 2.5)
                        .animation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true)
                            .delay(Double(index % 5) * 0.22), value: breathe)
                    if selected {
                        Circle().fill(Color.green)
                            .frame(width: 14, height: 14)
                            .overlay(Circle().stroke(Color.white, lineWidth: 2))
                            .padding(8)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
                .aspectRatio(1, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .overlay {
                    if selected {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color(red: 1.0, green: 0.72, blue: 0.10), lineWidth: 3)
                            .matchedGeometryEffect(id: "skinSelection", in: selectionNS)
                    }
                }
                .scaleEffect(selected ? 1.045 : 1.0)
                .shadow(color: .black.opacity(selected ? 0.20 : 0.08),
                        radius: selected ? 10 : 4, y: 4)
                Text(skin.name).font(.caption).foregroundStyle(.primary)
            }
        }
        .buttonStyle(.plain)
    }

    private var actionButton: some View {
        Button {
            editing = false
            SharedStore.saveSettings(skinID: skinID, petName: petName, message: message, useCustomImage: useCustomImage)
            WidgetCenter.shared.reloadAllTimelines()
            Task {
                if manager.isOnIsland {
                    await manager.stop()
                } else {
                    await manager.start(state: makeState())
                    // 上岛后连摇几下，让岛上奶娃明显动起来。
                    for _ in 0..<5 {
                        try? await Task.sleep(nanoseconds: 650_000_000)
                        poseFrame = poseFrame == 0 ? 1 : 0
                        pushUpdate()
                    }
                }
            }
        } label: {
            Text(manager.isOnIsland ? "让奶娃下岛" : "让奶娃登岛")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 17)
                .background(manager.isOnIsland ? Color(.systemGray5) : Color.black, in: Capsule())
                .foregroundStyle(manager.isOnIsland ? Color.primary : Color.white)
                .shadow(color: .black.opacity(manager.isOnIsland ? 0.04 : 0.20), radius: 14, y: 6)
                .animation(.spring(response: 0.45, dampingFraction: 0.75), value: manager.isOnIsland)
        }
        .disabled(manager.isBusy)
        .opacity(manager.isBusy ? 0.6 : 1)
    }

    private var statusFootnote: some View {
        VStack(alignment: .leading, spacing: 4) {
            if manager.isOnIsland {
                Text("🎉 奶娃已上岛！回到桌面或打开其他 App 就能看到它。")
                if let start = manager.startedAt {
                    HStack(spacing: 4) {
                        Text("已陪伴").foregroundStyle(.secondary)
                        Text(start, style: .timer).monospacedDigit().foregroundStyle(.secondary)
                    }
                }
            } else {
                Text(manager.statusText == "还没上岛" ? "奶娃还没上岛，点上面的按钮让它登岛。" : manager.statusText)
            }
            Text("系统限制灵动岛后台最多保持 8-12 小时，消失后请进入奶娃 App 开启。电量在 App 打开和电量变化时同步到岛上。")
                .foregroundStyle(.secondary)
        }
        .font(.footnote)
    }

    // MARK: - 小组件页

    @ViewBuilder
    private var widgetTab: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("奶娃小组件").font(.title2.bold())
            Text("把奶娃放到桌面和锁屏上，点按小组件就能打开 App。皮肤、名字和文案跟灵动岛共用同一套设置。")
                .font(.subheadline).foregroundStyle(.secondary)
        }
        HStack(spacing: 16) {
            PetOrImageView(skinID: skinID, useCustomImage: useCustomImage, imageVersion: imageVersion)
                .frame(width: 84, height: 84)
                .offset(y: breathe ? -2.5 : 2.5)
                .rotationEffect(.degrees(breathe ? -1.5 : 1.5))
                .animation(.easeInOut(duration: 1.9).repeatForever(autoreverses: true), value: breathe)
            VStack(alignment: .leading, spacing: 4) {
                Text(petName.trimmingCharacters(in: .whitespaces).isEmpty ? "奶娃" : petName)
                    .font(.headline).lineLimit(1)
                Text(message.trimmingCharacters(in: .whitespaces).isEmpty ? "陪你一会儿" : message)
                    .font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                Text("当前皮肤：\(useCustomImage ? "自定义图片" : PetSkins.skin(skinID).name)")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(16)
        .background(Color(red: 0.99, green: 0.95, blue: 0.85), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

        VStack(alignment: .leading, spacing: 10) {
            Text("怎么添加").font(.headline)
            widgetStep(icon: "hand.tap.fill", text: "桌面：长按桌面空白处 → 左上角 + → 搜「奶娃上岛」→ 选小号或中号添加")
            widgetStep(icon: "lock.fill", text: "锁屏：长按锁屏 → 自定义 → 添加小组件 → 搜「奶娃上岛」")
            widgetStep(icon: "arrow.triangle.2.circlepath", text: "换了皮肤、名字或文案后，小组件会自动同步；没更新就点下面按钮")
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 22, style: .continuous))

        Button {
            pushUpdate()
        } label: {
            Text("同步到小组件")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(Color.black, in: Capsule())
                .foregroundStyle(Color.white)
        }
        Text("小组件显示的是上次同步的皮肤和文案，不会后台自己换装。")
            .font(.footnote).foregroundStyle(.secondary)
    }

    private func widgetStep(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon).foregroundStyle(.orange).frame(width: 22)
            Text(text).font(.subheadline)
        }
    }

    // MARK: - 次级功能（模式/自定义图片/自定义文案）

    private var modePicker: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("岛上显示什么").font(.headline).tracking(0.2)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 76), spacing: 10)], spacing: 10) {
                ForEach(IslandMode.allCases) { m in
                    Button {
                        withAnimation(.spring(response: 0.42, dampingFraction: 0.78)) { modeRaw = m.rawValue }
                        pushUpdate()
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: m.icon).font(.title3)
                            Text(m.rawValue).font(.caption)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background {
                            if mode == m {
                                RoundedRectangle(cornerRadius: 14).fill(Color.primary)
                                    .matchedGeometryEffect(id: "modeSelection", in: selectionNS)
                            } else {
                                RoundedRectangle(cornerRadius: 14).fill(Color(.systemGray6))
                            }
                        }
                        .foregroundStyle(mode == m ? Color(.systemBackground) : Color.primary)
                        .scaleEffect(mode == m ? 1.03 : 1.0)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private var modeOptions: some View {
        switch mode {
        case .countdown:
            HStack {
                Text("目标时间")
                Spacer()
                DatePicker("", selection: $countdownTarget, in: Date()...)
                    .labelsHidden()
                    .onChange(of: countdownTarget) { _, _ in pushUpdate() }
            }
            .padding(16)
            .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .pomodoro:
            HStack {
                Text("专注时长")
                Spacer()
                Picker("", selection: $pomodoroMinutes) {
                    ForEach([5, 15, 25, 45, 60], id: \.self) { Text("\($0) 分钟").tag($0) }
                }
                .onChange(of: pomodoroMinutes) { _, _ in pushUpdate() }
            }
            .padding(16)
            .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        case .water:
            presetRow(["记得喝水 💧", "喝口水休息一下", "今日饮水打卡"])
        case .todo:
            presetRow(["待办事项", "别忘了正事", "今日目标冲刺"])
        case .battery, .date, .companion:
            EmptyView()
        }
    }

    private func presetRow(_ presets: [String]) -> some View {
        HStack(spacing: 8) {
            ForEach(presets, id: \.self) { p in
                Button(p) { message = p; pushUpdate() }
                    .font(.caption)
                    .padding(.horizontal, 10).padding(.vertical, 7)
                    .background(Color(.systemGray6), in: Capsule())
                    .foregroundStyle(.primary)
            }
        }
    }

    private var imageCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("自定义图片上岛").font(.headline)
            HStack(spacing: 12) {
                PetOrImageView(skinID: skinID, useCustomImage: useCustomImage, imageVersion: imageVersion)
                    .frame(width: 56, height: 56)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        PhotosPicker(selection: $photoItem, matching: .images) {
                            Label("相册选图", systemImage: "photo.on.rectangle")
                        }
                        Button { showCamera = true } label: {
                            Label("拍照", systemImage: "camera.fill")
                        }
                    }
                    .font(.subheadline)
                    if useCustomImage {
                        Button("换回奶娃皮肤") { useCustomImage = false; pushUpdate() }
                            .font(.subheadline)
                    }
                }
                Spacer()
            }
            Text("图片会裁成圆形显示在灵动岛左侧，只存在你手机本地。")
                .font(.footnote).foregroundStyle(.secondary)
        }
        .padding(16)
        .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    private var customizeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("自定义").font(.headline)
            HStack {
                Text("奶娃名字").frame(width: 76, alignment: .leading)
                TextField("奶娃", text: $petName)
                    .textFieldStyle(.roundedBorder).focused($editing)
                    .onSubmit { pushUpdate() }
            }
            HStack {
                Text("岛上文案").frame(width: 76, alignment: .leading)
                TextField("陪你一会儿", text: $message)
                    .textFieldStyle(.roundedBorder).focused($editing)
                    .onSubmit { pushUpdate() }
            }
            HStack(spacing: 10) {
                ForEach(["😀", "❤️", "⭐️", "💧", "🔥", "🎉", "😴", "💪"], id: \.self) { e in
                    Button(e) { message += e; pushUpdate() }.font(.title3)
                }
            }
            HStack {
                Text("文字颜色").frame(width: 76, alignment: .leading)
                ColorPicker("", selection: $textColor, supportsOpacity: false)
                    .labelsHidden()
                    .onChange(of: textColor) { _, c in
                        colorHex = c.hexString
                        pushUpdate()
                    }
                Spacer()
                if manager.isOnIsland {
                    Button("同步到灵动岛") { pushUpdate() }.font(.subheadline)
                }
            }
        }
        .padding(16)
        .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

struct CameraPicker: UIViewControllerRepresentable {
    var onPick: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = UIImagePickerController.isSourceTypeAvailable(.camera) ? .camera : .photoLibrary
        picker.delegate = context.coordinator
        return picker
    }
    func updateUIViewController(_ vc: UIImagePickerController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(self) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: CameraPicker
        init(_ parent: CameraPicker) { self.parent = parent }
        func imagePickerController(_ picker: UIImagePickerController,
                                   didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let img = info[.originalImage] as? UIImage { parent.onPick(img) }
            parent.dismiss()
        }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
