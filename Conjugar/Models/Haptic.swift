//
//  Haptic.swift
//  Conjugar
//
//  The vocabulary of tactile feedback, played through `Current.hapticPlayer`
//  (see `HapticPlayer`). The boss fight taps it on its dance judgments so a correct
//  echo, a banked phrase, a fail, and the freeze "hold!" moment each have their own
//  feel. The cases map onto UIKit's feedback generators: the `impact*` →
//  `UIImpactFeedbackGenerator`, and `success`/`warning`/`error` →
//  `UINotificationFeedbackGenerator`.
//

enum Haptic {
  case impactLight
  case impactMedium
  case impactHeavy
  case success
  case warning
  case error
}
