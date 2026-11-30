//
//  SoundPlayer.swift
//  Conjugar
//
//  Created by Josh Adams on 11/18/15.
//  Copyright © 2015 Josh Adams. All rights reserved.
//

import Foundation

@MainActor
protocol SoundPlayer {
  func setup()
  func play(_ sound: Sound, shouldDebounce: Bool, volume: Float)
  func warmUpSounds()
  func startMusic(_ music: Music)
  func stopMusic()
  /// Stop the looping music, ramping its volume to zero over `fadeDuration` first. `stopMusic()`
  /// remains the immediate hard stop.
  func stopMusic(fadeDuration: TimeInterval)
}

extension SoundPlayer {
  func play(_ sound: Sound) {
    play(sound, shouldDebounce: true, volume: 1.0)
  }

  func play(_ sound: Sound, shouldDebounce: Bool) {
    play(sound, shouldDebounce: shouldDebounce, volume: 1.0)
  }
}
