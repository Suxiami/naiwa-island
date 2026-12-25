import SwiftUI

struct PetSkin: Identifiable {
    let id: Int
    let name: String
    let body: Color
    let belly: Color
    let accessory: String // crown / shades / nightcap / scarf / star / none
}

enum PetSkins {
    static let all: [PetSkin] = [
        PetSkin(id: 0, name: "皇冠奶娃", body: Color(red: 0.99, green: 0.72, blue: 0.16), belly: Color(red: 1.0, green: 0.94, blue: 0.82), accessory: "crown"),
        PetSkin(id: 1, name: "太极奶娃", body: Color(red: 0.99, green: 0.78, blue: 0.19), belly: Color(red: 1.0, green: 0.96, blue: 0.88), accessory: "taiji"),
        PetSkin(id: 2, name: "沉思奶娃", body: Color(red: 0.98, green: 0.80, blue: 0.34), belly: Color(red: 1.0, green: 0.96, blue: 0.89), accessory: "think"),
        PetSkin(id: 3, name: "惊鸿一瞥", body: Color(red: 0.96, green: 0.80, blue: 0.30), belly: Color(red: 1.0, green: 0.97, blue: 0.90), accessory: "shades"),
        PetSkin(id: 4, name: "降临奶娃", body: Color(red: 1.0, green: 0.84, blue: 0.36), belly: Color(red: 1.0, green: 0.98, blue: 0.93), accessory: "halo"),
        PetSkin(id: 5, name: "破壳奶娃", body: Color(red: 0.98, green: 0.82, blue: 0.42), belly: Color(red: 1.0, green: 0.97, blue: 0.92), accessory: "shell"),
        PetSkin(id: 6, name: "呼叫奶家人", body: Color(red: 0.99, green: 0.75, blue: 0.22), belly: Color(red: 1.0, green: 0.95, blue: 0.85), accessory: "phone"),
        PetSkin(id: 7, name: "神圣奶娃", body: Color(red: 1.0, green: 0.86, blue: 0.45), belly: Color(red: 1.0, green: 0.98, blue: 0.94), accessory: "wings"),
        PetSkin(id: 8, name: "经典奶娃", body: Color(red: 0.99, green: 0.78, blue: 0.19), belly: Color(red: 1.0, green: 0.96, blue: 0.88), accessory: "none"),
    ]
    static func skin(_ id: Int) -> PetSkin {
        all.first(where: { $0.id == id }) ?? all[0]
    }
}

/// 原创黄色梨形小怪物，纯 SwiftUI 矢量绘制。
struct PetView: View {
    var skinID: Int
    var body: some View {
        let skin = PetSkins.skin(skinID)
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let s = min(w, h)
            ZStack {
                // 梨形身体：上窄下宽
                PearShape()
                    .fill(skin.body)
                    .frame(width: s * 0.86, height: s * 0.96)
                // 肚皮
                Ellipse()
                    .fill(skin.belly)
                    .frame(width: s * 0.52, height: s * 0.44)
                    .offset(y: s * 0.20)
                // 凸眼
                HStack(spacing: s * 0.20) {
                    eye(s: s)
                    eye(s: s)
                }
                .offset(y: -s * 0.16)
                // 嘴
                SmileShape()
                    .stroke(Color(red: 0.45, green: 0.30, blue: 0.08), style: StrokeStyle(lineWidth: max(1.2, s * 0.035), lineCap: .round))
                    .frame(width: s * 0.26, height: s * 0.13)
                    .offset(y: s * 0.02)
                // 腮红
                HStack(spacing: s * 0.46) {
                    Ellipse().fill(Color.pink.opacity(0.45)).frame(width: s * 0.14, height: s * 0.08)
                    Ellipse().fill(Color.pink.opacity(0.45)).frame(width: s * 0.14, height: s * 0.08)
                }
                .offset(y: s * 0.03)
                accessory(skin: skin, s: s)
            }
            .frame(width: w, height: h)
        }
    }

    private func eye(s: CGFloat) -> some View {
        ZStack {
            Circle().fill(Color.white).frame(width: s * 0.20, height: s * 0.20)
            Circle().fill(Color(red: 0.10, green: 0.10, blue: 0.12)).frame(width: s * 0.11, height: s * 0.11)
            Circle().fill(Color.white).frame(width: s * 0.035, height: s * 0.035)
                .offset(x: s * 0.03, y: -s * 0.03)
        }
    }

    @ViewBuilder
    private func accessory(skin: PetSkin, s: CGFloat) -> some View {
        switch skin.accessory {
        case "crown":
            CrownShape()
                .fill(Color(red: 1.0, green: 0.78, blue: 0.10))
                .frame(width: s * 0.42, height: s * 0.26)
                .offset(y: -s * 0.46)
        case "shades":
            HStack(spacing: s * 0.04) {
                RoundedRectangle(cornerRadius: s * 0.05).fill(Color.black.opacity(0.88))
                    .frame(width: s * 0.26, height: s * 0.17)
                RoundedRectangle(cornerRadius: s * 0.05).fill(Color.black.opacity(0.88))
                    .frame(width: s * 0.26, height: s * 0.17)
            }
            .offset(y: -s * 0.16)
        case "nightcap":
            NightcapShape()
                .fill(Color(red: 0.35, green: 0.45, blue: 0.95))
                .frame(width: s * 0.52, height: s * 0.40)
                .offset(x: s * 0.08, y: -s * 0.44)
            Circle().fill(Color.white).frame(width: s * 0.13, height: s * 0.13)
                .offset(x: s * 0.34, y: -s * 0.52)
        case "scarf":
            RoundedRectangle(cornerRadius: s * 0.07)
                .fill(Color(red: 0.92, green: 0.30, blue: 0.28))
                .frame(width: s * 0.62, height: s * 0.15)
                .offset(y: s * 0.13)
            RoundedRectangle(cornerRadius: s * 0.04)
                .fill(Color(red: 0.85, green: 0.24, blue: 0.22))
                .frame(width: s * 0.16, height: s * 0.30)
                .offset(x: s * 0.20, y: s * 0.30)
        case "star":
            Image(systemName: "star.fill")
                .font(.system(size: s * 0.30))
                .foregroundStyle(Color(red: 1.0, green: 0.72, blue: 0.10))
                .offset(x: s * 0.26, y: -s * 0.42)
        case "taiji":
            // 太极抱球：肚皮上一个小太极
            ZStack {
                Circle().fill(Color.white).frame(width: s * 0.34, height: s * 0.34)
                TaijiHalf().fill(Color.black.opacity(0.85)).frame(width: s * 0.34, height: s * 0.34)
                Circle().fill(Color.black.opacity(0.85)).frame(width: s * 0.17, height: s * 0.17).offset(y: -s * 0.085)
                Circle().fill(Color.white).frame(width: s * 0.17, height: s * 0.17).offset(y: s * 0.085)
                Circle().fill(Color.white).frame(width: s * 0.055, height: s * 0.055).offset(y: -s * 0.085)
                Circle().fill(Color.black.opacity(0.85)).frame(width: s * 0.055, height: s * 0.055).offset(y: s * 0.085)
            }
            .offset(y: s * 0.20)
        case "think":
            Image(systemName: "questionmark")
                .font(.system(size: s * 0.34, weight: .heavy))
                .foregroundStyle(Color(red: 0.45, green: 0.30, blue: 0.08))
                .offset(x: s * 0.34, y: -s * 0.40)
        case "halo":
            Ellipse()
                .stroke(Color(red: 1.0, green: 0.78, blue: 0.10), lineWidth: max(2, s * 0.045))
                .frame(width: s * 0.48, height: s * 0.15)
                .offset(y: -s * 0.52)
        case "shell":
            ShellShape()
                .fill(Color.white)
                .frame(width: s * 0.72, height: s * 0.30)
                .offset(y: s * 0.36)
        case "phone":
            Image(systemName: "phone.fill")
                .font(.system(size: s * 0.30))
                .foregroundStyle(Color(red: 0.20, green: 0.65, blue: 0.35))
                .rotationEffect(.degrees(-18))
                .offset(x: s * 0.40, y: -s * 0.08)
        case "wings":
            HStack(spacing: s * 0.52) {
                Ellipse().fill(Color.white.opacity(0.95)).frame(width: s * 0.34, height: s * 0.16)
                    .rotationEffect(.degrees(-32))
                Ellipse().fill(Color.white.opacity(0.95)).frame(width: s * 0.34, height: s * 0.16)
                    .rotationEffect(.degrees(32))
            }
            .offset(y: s * 0.02)
            Ellipse()
                .stroke(Color(red: 1.0, green: 0.78, blue: 0.10), lineWidth: max(2, s * 0.04))
                .frame(width: s * 0.42, height: s * 0.13)
                .offset(y: -s * 0.52)
        default:
            EmptyView()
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

struct SmileShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: 0))
        p.addQuadCurve(to: CGPoint(x: rect.width, y: 0),
                       control: CGPoint(x: rect.width / 2, y: rect.height * 1.6))
        return p
    }
}

struct CrownShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: 0, y: h))
        p.addLine(to: CGPoint(x: 0, y: h * 0.25))
        p.addLine(to: CGPoint(x: w * 0.25, y: h * 0.62))
        p.addLine(to: CGPoint(x: w * 0.50, y: 0))
        p.addLine(to: CGPoint(x: w * 0.75, y: h * 0.62))
        p.addLine(to: CGPoint(x: w, y: h * 0.25))
        p.addLine(to: CGPoint(x: w, y: h))
        p.closeSubpath()
        return p
    }
}

struct NightcapShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: 0, y: h))
        p.addQuadCurve(to: CGPoint(x: w * 0.96, y: h * 0.10),
                       control: CGPoint(x: w * 0.30, y: -h * 0.25))
        p.addQuadCurve(to: CGPoint(x: w, y: h),
                       control: CGPoint(x: w * 0.80, y: h * 0.55))
        p.closeSubpath()
        return p
    }
}

struct TaijiHalf: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: rect.width / 2,
                 startAngle: .degrees(-90), endAngle: .degrees(90), clockwise: false)
        p.closeSubpath()
        return p
    }
}

struct ShellShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let w = rect.width, h = rect.height
        p.move(to: CGPoint(x: 0, y: h * 0.15))
        p.addLine(to: CGPoint(x: w * 0.16, y: h * 0.55))
        p.addLine(to: CGPoint(x: w * 0.32, y: h * 0.10))
        p.addLine(to: CGPoint(x: w * 0.50, y: h * 0.55))
        p.addLine(to: CGPoint(x: w * 0.68, y: h * 0.10))
        p.addLine(to: CGPoint(x: w * 0.84, y: h * 0.55))
        p.addLine(to: CGPoint(x: w, y: h * 0.15))
        p.addQuadCurve(to: CGPoint(x: 0, y: h * 0.15),
                       control: CGPoint(x: w / 2, y: h * 1.35))
        p.closeSubpath()
        return p
    }
}

/// 奶娃皮肤或用户自定义图片（圆形裁剪），灵动岛/锁屏/小组件共用。
struct PetOrImageView: View {
    var skinID: Int
    var useCustomImage: Bool
    var imageVersion: Int = 0
    var body: some View {
        if useCustomImage, let img = SharedStore.loadImage() {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .clipShape(Circle())
                .id(imageVersion)
        } else {
            PetView(skinID: skinID)
        }
    }
}
