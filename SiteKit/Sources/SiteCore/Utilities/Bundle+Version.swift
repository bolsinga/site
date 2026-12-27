//
//  Bundle+Version.swift
//  SiteKit
//
//  Created by Greg Bolsinga on 12/26/26.
//

import Foundation

extension Bundle {
  private var buildNumber: String {
    guard let value = object(forInfoDictionaryKey: "CFBundleVersion"), let vers = value as? String
    else { return "Unknown" }
    return vers
  }

  private var shortVersion: String {
    guard let value = object(forInfoDictionaryKey: "CFBundleShortVersionString"),
      let vers = value as? String
    else { return "Unknown" }
    return vers
  }

  /// The marketing version and build number, as `2.0.1 (23)`.
  public var version: String {
    "\(shortVersion) (\(buildNumber))"
  }
}
