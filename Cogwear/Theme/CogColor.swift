import SwiftUI

enum CogColor {
    static let paper = Color(red: 0xF1 / 255, green: 0xF2 / 255, blue: 0xEE / 255)
    static let panel = Color(red: 0xFA / 255, green: 0xFA / 255, blue: 0xF7 / 255)
    static let ink = Color(red: 0x10 / 255, green: 0x11 / 255, blue: 0x13 / 255)
    static let secondary = Color(red: 0x56 / 255, green: 0x58 / 255, blue: 0x5D / 255)
    static let muted = Color(red: 0xA3 / 255, green: 0xA5 / 255, blue: 0xA6 / 255)
    static let signal = Color(red: 0xD3 / 255, green: 0x26 / 255, blue: 0x1D / 255)
    static let hairline = Color(red: 0x10 / 255, green: 0x11 / 255, blue: 0x13 / 255).opacity(0.14)
    static let gear = Color(red: 0x10 / 255, green: 0x11 / 255, blue: 0x13 / 255).opacity(0.20)
}
