//  PressableStyle.swift
//  Lumen
//
//  Generic ButtonStyle that gives ANY button a 0.96 pressed-scale + haptic.
//  Apply to plain SwiftUI Buttons that don't use PrimaryButton.

import SwiftUI

struct PressableStyle: ButtonStyle {
    var scale: CGFloat = 0.96
    var haptic: HapticStyle = .light

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1.0)
            .animation(.spring(response: 0.22, dampingFraction: 0.7), value: configuration.isPressed)
            .onChange(of: configuration.isPressed) { _, pressed in
                if pressed { Haptics.play(haptic) }
            }
    }
}

extension ButtonStyle where Self == PressableStyle {
    static var pressable: PressableStyle { PressableStyle() }
    static func pressable(scale: CGFloat = 0.96, haptic: HapticStyle = .light) -> PressableStyle {
        PressableStyle(scale: scale, haptic: haptic)
    }
}
