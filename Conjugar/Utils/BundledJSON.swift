//
//  BundledJSON.swift
//  Conjugar
//
//  Copyright © 2026 Josh Adams. All rights reserved.
//

import Foundation

/// The app's bundled JSON: the authored sentences and choices, the example uses, the
/// etymologies, and the medieval examples.
nonisolated enum BundledJSON {
  /// `name`.json decoded as `T`, or nil when the bundle lacks it or it does not decode. Looked for
  /// in the main bundle, then in the bundle that holds this code, which a test runner's main bundle
  /// is not.
  static func load<T: Decodable>(_ type: T.Type, named name: String) -> T? {
    let bundle = Bundle.main.url(forResource: name, withExtension: "json") != nil ? Bundle.main : Bundle(for: BundleToken.self)
    guard let url = bundle.url(forResource: name, withExtension: "json"), let data = try? Data(contentsOf: url) else {
      return nil
    }
    return try? JSONDecoder().decode(T.self, from: data)
  }

  private final class BundleToken {}
}
