//
//  QuizState.swift
//  Conjugar
//
//  Created by Joshua Adams on 6/17/17.
//  Copyright © 2017 Josh Adams. All rights reserved.
//

nonisolated enum QuizState {
  case notStarted
  case inProgress
  /// The last question answered: the results, which may offer Ten More.
  case finished
  /// Left before the last question, by Quit or by the sheet that held the quiz going away. A
  /// quit quiz shows no results and offers no Ten More.
  case quit
}
