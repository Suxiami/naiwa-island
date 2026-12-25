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

    @State private var countdownTarget = Date().addingTimeInterval(3600)
    @State private var photoItem: PhotosPickerItem?
    @State private var showCamera = false
    @State private var textColor = Color.white
    @State private var appeared = false
    @State private var bob = false
    @Namespace private var selectionNS
    @FocusState private var editing: Bool

    private var mode: IslandMode { IslandMode(rawValue: modeRaw) ?? .companion }
    private var versionText: String {
        let v = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let b = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        return "版本 \(v) (\(b))"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 22) {
                    previewCard
                    modePicker
                    modeOptions
                    skinGrid
                    imageCard
                    customizeCard
                    actionButton
                    Text("奶娃已上岛！回到桌面或打开其他 App 就能看到它。系统限制灵动岛后台最多保持 8-12 小时，消失后请进入奶娃 App 重新开启。没有灵动岛的 iPhone 和 iPad 会显示在锁屏上。电量和日期在上岛/同步时更新一次，不会后台实时刷新。")
                        .font(.footnote).foregroundStyle(.secondary)
                    Text(versionText).font(.footnote).foregroundStyle(.tertiary)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 14)
            }
            .background(Color(.systemGroupedBackground))
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("奶娃登岛啦！")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                manager.refreshState()
                textColor = Color(hex: colorHex)
                withAnimation(.spring(response: 0.65, dampingFraction: 0.82)) { appeared = true }
                withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bob = true }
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
        }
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
            imageVersion: imageVersion
        )
    }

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

    // MARK: - 区块

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("开启后，奶娃会从灵动岛里探出头来陪着你。")
                .font(.subheadline).foregroundStyle(.secondary)
            ZStack {
                RoundedRectangle(cornerRadius: 28).fill(Color(red: 0.97, green: 0.94, blue: 0.88))
                HStack {
                    Text("9:41").font(.headline).foregroundStyle(.black.opacity(0.75))
                    Spacer()
                    HStack(spacing: 8) {
                        PetOrImageView(skinID: skinID, useCustomImage: useCustomImage, imageVersion: imageVersion)
                            .frame(width: 34, height: 34)
                            .offset(y: bob ? -2.5 : 2.5)
                            .scaleEffect(manager.isOnIsland ? 1.08 : 1.0)
                            .id("\(skinID)-\(useCustomImage)-\(imageVersion)")
                            .transition(.scale(scale: 0.6).combined(with: .opacity))
                        Spacer()
                        Text(previewRightText)
                            .font(.caption).foregroundStyle(Color(hex: colorHex)).lineLimit(1)
                    }
                    .padding(.horizontal, 12)
                    .frame(width: manager.isOnIsland ? 248 : 230, height: 44)
                    .background(Color.black, in: Capsule())
                    .shadow(color: .black.opacity(0.18), radius: 10, y: 4)
                    .animation(.spring(response: 0.5, dampingFraction: 0.72), value: manager.isOnIsland)
                    .animation(.spring(response: 0.45, dampingFraction: 0.75), value: skinID)
                    Spacer()
                    Image(systemName: "wifi").foregroundStyle(.black.opacity(0.75))
                }
                .padding(.horizontal, 18)
            }
            .frame(height: 92)
            HStack(spacing: 6) {
                Image(systemName: manager.isOnIsland ? "checkmark.circle.fill" : "moon.zzz.fill")
                    .foregroundStyle(manager.isOnIsland ? .green : .secondary)
                Text(manager.statusText).font(.subheadline)
            }
            if manager.isOnIsland, let start = manager.startedAt {
                HStack(spacing: 6) {
                    Image(systemName: "timer").foregroundStyle(.secondary)
                    Text("已陪伴 ").font(.subheadline).foregroundStyle(.secondary)
                    Text(start, style: .timer).font(.subheadline).monospacedDigit()
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.primary.opacity(0.05), lineWidth: 1))
    }

    private var previewRightText: String {
        switch mode {
        case .battery:
            let b = ActivityManager.currentBattery()
            return b >= 0 ? "\(b)%" : "电量"
        case .date:
            let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN"); f.dateFormat = "M月d日 EEE"
            return f.string(from: Date())
        case .countdown, .pomodoro:
            return mode.rawValue
        default:
            return message.isEmpty ? "陪你一会儿" : message
        }
    }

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
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(Color.primary)
                                    .matchedGeometryEffect(id: "modeSelection", in: selectionNS)
                            } else {
                                RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemGroupedBackground))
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
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.primary.opacity(0.05), lineWidth: 1))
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
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.primary.opacity(0.05), lineWidth: 1))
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
                    .background(Color(.secondarySystemGroupedBackground), in: Capsule())
                    .foregroundStyle(.primary)
            }
        }
    }

    private var skinGrid: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("选择灵动岛皮肤").font(.headline).tracking(0.2)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: 14)], spacing: 14) {
                ForEach(PetSkins.all) { skin in
                    Button {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.68)) {
                            skinID = skin.id
                            useCustomImage = false
                        }
                        pushUpdate()
                    } label: {
                        VStack(spacing: 6) {
                            ZStack(alignment: .topTrailing) {
                                RoundedRectangle(cornerRadius: 18).fill(Color.black)
                                    .frame(width: 84, height: 84)
                                PetView(skinID: skin.id).frame(width: 68, height: 68)
                                    .frame(width: 84, height: 84)
                                if skinID == skin.id && !useCustomImage {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                        .background(Circle().fill(.white))
                                        .padding(5)
                                        .transition(.scale.combined(with: .opacity))
                                }
                            }
                            .overlay {
                                if skinID == skin.id && !useCustomImage {
                                    RoundedRectangle(cornerRadius: 18)
                                        .stroke(Color.orange, lineWidth: 3)
                                        .matchedGeometryEffect(id: "skinSelection", in: selectionNS)
                                }
                            }
                            .scaleEffect(skinID == skin.id && !useCustomImage ? 1.05 : 1.0)
                            .shadow(color: .black.opacity(skinID == skin.id && !useCustomImage ? 0.16 : 0.05),
                                    radius: skinID == skin.id && !useCustomImage ? 10 : 4, y: 4)
                            Text(skin.name).font(.caption).foregroundStyle(.primary)
                        }
                    }
                    .buttonStyle(.plain)
                }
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
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.primary.opacity(0.05), lineWidth: 1))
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
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22))
        .overlay(RoundedRectangle(cornerRadius: 22).stroke(Color.primary.opacity(0.05), lineWidth: 1))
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
                }
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: manager.isOnIsland ? "moon.zzz.fill" : "arrow.up.circle.fill")
                Text(manager.isOnIsland ? "让奶娃下岛" : "奶娃登岛！")
                    .contentTransition(.opacity)
            }
            .font(.headline)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 17)
            .background(manager.isOnIsland ? Color(.systemGray5) : Color.primary, in: Capsule())
            .foregroundStyle(manager.isOnIsland ? Color.primary : Color(.systemBackground))
            .shadow(color: .black.opacity(manager.isOnIsland ? 0.04 : 0.20), radius: 14, y: 6)
            .animation(.spring(response: 0.45, dampingFraction: 0.75), value: manager.isOnIsland)
        }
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
