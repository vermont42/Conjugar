//
//  IntExtension.swift
//  Conjugar
//
//  Created by Joshua Adams on 6/25/17.
//  Copyright © 2017 Josh Adams. All rights reserved.
//

import Foundation

extension Int {
  /// Seconds as a clock reads them, minutes always shown and hours once there are any: 0:05,
  /// 2:22, 1:00:01. The quiz's clock, the Speed Round's countdown, the results, and the Live
  /// Activity all use it.
  var timeString: String {
    let seconds = Swift.max(self, 0)
    let hours = seconds / 3600
    let minutes = seconds % 3600 / 60
    let remainingSeconds = seconds % 60
    if hours > 0 {
      return String(format: "%d:%02d:%02d", hours, minutes, remainingSeconds)
    }
    return String(format: "%d:%02d", minutes, remainingSeconds)
  }
}
