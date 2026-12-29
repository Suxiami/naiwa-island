import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

struct PetSkin: Identifiable {
    let id: Int
    let name: String
}

enum PetSkins {

    static let all: [PetSkin] = [
        PetSkin(id: 0, name: "皇冠奶娃"),
        PetSkin(id: 1, name: "太极"),
        PetSkin(id: 2, name: "沉思"),
        PetSkin(id: 3, name: "惊鸿一瞥"),
        PetSkin(id: 4, name: "降临"),
        PetSkin(id: 5, name: "破壳"),
        PetSkin(id: 6, name: "呼叫奶家人"),
        PetSkin(id: 7, name: "神圣"),
        PetSkin(id: 8, name: "相视一笑"),
        PetSkin(id: 9, name: "万有引力"),
    ]

    static let displayOrder: [PetSkin] = [0, 1, 8, 3, 6, 5, 9, 4, 2, 7].map { skin($0) }
    static func skin(_ id: Int) -> PetSkin {
        all.first(where: { $0.id == id }) ?? all[0]
    }
}

struct PetView: View {
    var skinID: Int
    var poseFrame: Int = 0
    var body: some View {
        Group {
            #if canImport(UIKit)
            if let img = SkinImages.image(skinID: skinID) {
                Image(uiImage: img)
                    .resizable()
                    .scaledToFill()
            } else {
                PetFallbackView().background(Color.black)
            }
            #else
            PetFallbackView().background(Color.black)
            #endif
        }
        .rotationEffect(.degrees(poseFrame == 0 ? -3.5 : 3.5), anchor: .bottom)
        .scaleEffect(poseFrame == 0 ? 1.0 : 1.07, anchor: .bottom)
        .offset(y: poseFrame == 0 ? 0 : -1.5)
        .animation(.spring(response: 0.55, dampingFraction: 0.55), value: poseFrame)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: skinID)
    }
}

struct PetFallbackView: View {
    var body: some View {
        GeometryReader { geo in
            let s = min(geo.size.width, geo.size.height)
            ZStack {
                PearShape()
                    .fill(Color(red: 0.99, green: 0.78, blue: 0.19))
                    .frame(width: s * 0.72, height: s * 0.96)
                Ellipse()
                    .fill(Color(red: 1.0, green: 0.97, blue: 0.90))
                    .frame(width: s * 0.44, height: s * 0.42)
                    .offset(y: s * 0.22)
                HStack(spacing: s * 0.16) {
                    eye(s: s)
                    eye(s: s)
                }
                .offset(y: -s * 0.24)

                Capsule()
                    .fill(Color(red: 0.45, green: 0.30, blue: 0.08))
                    .frame(width: s * 0.16, height: max(1.2, s * 0.018))
                    .offset(y: -s * 0.06)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
    }

    private func eye(s: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color(red: 0.55, green: 0.85, blue: 0.45)).frame(width: s * 0.17, height: s * 0.17)
            Circle().fill(Color(red: 0.08, green: 0.08, blue: 0.10)).frame(width: s * 0.09, height: s * 0.09)
        }
    }
}

struct PearShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: w * 0.50, y: 0))
        p.addCurve(to: CGPoint(x: w * 0.98, y: h * 0.72),
                   control1: CGPoint(x: w * 0.78, y: h * 0.02),
                   control2: CGPoint(x: w * 1.02, y: h * 0.42))
        p.addCurve(to: CGPoint(x: w * 0.50, y: h),
                   control1: CGPoint(x: w * 0.94, y: h * 0.94),
                   control2: CGPoint(x: w * 0.74, y: h))
        p.addCurve(to: CGPoint(x: w * 0.02, y: h * 0.72),
                   control1: CGPoint(x: w * 0.26, y: h),
                   control2: CGPoint(x: w * 0.06, y: h * 0.94))
        p.addCurve(to: CGPoint(x: w * 0.50, y: 0),
                   control1: CGPoint(x: -w * 0.02, y: h * 0.42),
                   control2: CGPoint(x: w * 0.22, y: h * 0.02))
        p.closeSubpath()
        return p
    }
}

struct PetOrImageView: View {
    var skinID: Int
    var useCustomImage: Bool
    var imageVersion: Int = 0
    var poseFrame: Int = 0
    var body: some View {
        if useCustomImage, let img = SharedStore.loadImage() {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .rotationEffect(.degrees(poseFrame == 0 ? -3.5 : 3.5), anchor: .bottom)
                .scaleEffect(poseFrame == 0 ? 1.0 : 1.07, anchor: .bottom)
                .animation(.spring(response: 0.55, dampingFraction: 0.55), value: poseFrame)
                .clipShape(Circle())
                .id(imageVersion)
        } else {
            PetView(skinID: skinID, poseFrame: poseFrame)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }
}
