import CoreText
import SwiftUI
import UIKit

enum FontRegistration {
    static func register() {
        let names = [
            "BigShouldersDisplay.ttf",
            "IBMPlexMono-Regular.ttf",
            "IBMPlexMono-Medium.ttf"
        ]
        for name in names {
            let base = (name as NSString).deletingPathExtension
            let ext = (name as NSString).pathExtension
            let url =
                Bundle.main.url(forResource: base, withExtension: ext, subdirectory: "Fonts")
                ?? Bundle.main.url(forResource: base, withExtension: ext)
            guard let url else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}

enum CogFont {
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .largeTitle) -> Font {
        .custom(resolvedDisplayName(), size: size, relativeTo: style)
    }

    static func label(_ size: CGFloat, relativeTo style: Font.TextStyle = .caption) -> Font {
        .custom("IBMPlexMono-Medium", size: size, relativeTo: style)
    }

    static func mono(_ size: CGFloat, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("IBMPlexMono", size: size, relativeTo: style)
    }

    private static func resolvedDisplayName() -> String {
        if UIFont(name: "BigShouldersDisplay", size: 12) != nil {
            return "BigShouldersDisplay"
        }
        if UIFont(name: "BigShouldersDisplayRoman-Regular", size: 12) != nil {
            return "BigShouldersDisplayRoman-Regular"
        }
        return "BigShouldersDisplay"
    }
}

extension View {
    func cogLabelStyle() -> some View {
        self
            .font(CogFont.label(11))
            .tracking(2.2)
            .textCase(.uppercase)
            .foregroundStyle(CogColor.secondary)
    }
}
