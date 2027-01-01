import SwiftUI

struct FilledInkButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CogFont.label(10))
            .tracking(1.4)
            .textCase(.uppercase)
            .foregroundStyle(Color.white.opacity(isEnabled ? 1 : 0.5))
            .padding(.horizontal, 10)
            .frame(height: 34)
            .background(CogColor.ink.opacity(configuration.isPressed ? 0.8 : 1))
    }
}

struct OutlinedInkButtonStyle: ButtonStyle {
    var active = false
    var signalWhenActive = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let stroke = (active && signalWhenActive) ? CogColor.signal : CogColor.ink
        let fill = active
            ? (signalWhenActive ? CogColor.signal.opacity(0.08) : CogColor.ink.opacity(0.06))
            : Color.clear
        let text = (active && signalWhenActive) ? CogColor.signal : CogColor.ink.opacity(isEnabled ? 1 : 0.35)
        return configuration.label
            .font(CogFont.label(9))
            .tracking(1.0)
            .textCase(.uppercase)
            .foregroundStyle(text)
            .padding(.horizontal, 8)
            .frame(height: 32)
            .background(fill)
            .overlay(Rectangle().stroke(stroke, lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

struct SignalBlockButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(CogColor.signal.opacity(!isEnabled ? 0.35 : configuration.isPressed ? 0.85 : 1))
    }
}

struct SignalButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CogFont.label(12))
            .tracking(2.4)
            .textCase(.uppercase)
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(CogColor.signal.opacity(!isEnabled ? 0.35 : configuration.isPressed ? 0.85 : 1))
    }
}

struct PanelButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(CogFont.label(12))
            .tracking(2.4)
            .textCase(.uppercase)
            .foregroundStyle(CogColor.ink.opacity(isEnabled ? 1 : 0.35))
            .frame(maxWidth: .infinity)
            .frame(height: 48)
            .background(CogColor.panel.opacity(configuration.isPressed ? 0.7 : 1))
            .overlay(Rectangle().stroke(CogColor.ink, lineWidth: 1.5))
    }
}
