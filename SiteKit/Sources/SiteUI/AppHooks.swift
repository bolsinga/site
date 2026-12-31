//
//  AppHooks.swift
//  site
//
//  Created by Greg Bolsinga on 11/22/26.
//

import AppIntents
import SiteCore
import SwiftUI

/// What the views ask of the app, which declares the App Intents entities.
public final class AppHooks: Sendable {
  /// The App Intents entity of an archive item.
  public let entityIdentifier: @Sendable (ArchivePath) -> EntityIdentifier?

  /// The App Shortcut whose Siri tip the Today screen shows.
  public let todayShortcut: (any AppIntent)?

  /// Whether the views advertise what they show, for Handoff and Spotlight.
  public let advertisesActivities: Bool

  public init(
    entityIdentifier: @escaping @Sendable (ArchivePath) -> EntityIdentifier?,
    todayShortcut: (any AppIntent)? = nil,
    advertisesActivities: Bool = true
  ) {
    self.entityIdentifier = entityIdentifier
    self.todayShortcut = todayShortcut
    self.advertisesActivities = advertisesActivities
  }

  /// The hooks of an app that has no entities, such as previews.
  public static let none = AppHooks(entityIdentifier: { _ in nil })
}

extension EnvironmentValues {
  @Entry public var appHooks = AppHooks.none
}
