import Foundation
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

enum SharedStore {
    static let groupID = "group.com.suxiami.naiwaisland"
    static var defaults: UserDefaults {
        UserDefaults(suiteName: groupID) ?? .standard
    }
    static var imageURL: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: groupID)?
            .appendingPathComponent("custom-island-image.jpg")
    }
    static func saveSettings(skinID: Int, petName: String, message: String, useCustomImage: Bool) {
        let d = defaults
        d.set(skinID, forKey: "skinID")
        d.set(petName, forKey: "petName")
        d.set(message, forKey: "message")
        d.set(useCustomImage, forKey: "useCustomImage")
    }
    #if canImport(UIKit)
    static func saveImage(_ image: UIImage) -> Bool {
        guard let url = imageURL, let data = image.jpegData(compressionQuality: 0.85) else { return false }
        do { try data.write(to: url, options: .atomic); return true } catch { return false }
    }
    static func loadImage() -> UIImage? {
        guard let url = imageURL, let data = try? Data(contentsOf: url) else { return nil }
        return UIImage(data: data)
    }
    #endif
}

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: .whitespacesAndNewlines)
        if s.hasPrefix("#") { s.removeFirst() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        if s.count == 6 {
            self.init(red: Double((v >> 16) & 0xFF) / 255,
                      green: Double((v >> 8) & 0xFF) / 255,
                      blue: Double(v & 0xFF) / 255)
        } else {
            self = .white
        }
    }
    var hexString: String {
        #if canImport(UIKit)
        let c = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        c.getRed(&r, green: &g, blue: &b, alpha: &a)
        return String(format: "%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
        #else
        return "FFFFFF"
        #endif
    }
}
