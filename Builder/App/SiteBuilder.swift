//
//  SiteBuilder.swift
//  Builder
//
//  Created by Greg Bolsinga on 12/31/26.
//

import SiteCore
import SiteUI
import SwiftUI
import TipKit
import os

extension Logger {
  fileprivate static let tips = Logger(category: "tips")
}

extension AppHooks {
  /// Builder declares no entities and leaves Handoff and Spotlight to SiteApp.
  fileprivate static let builder = AppHooks(
    entityIdentifier: { _ in nil }, advertisesActivities: false)
}

struct SiteBuilder: App {
  @State private var model: SiteModel
  private let launchMode = LaunchMode()

  init() {
    let model = SiteModel(urlString: URL.archiveShows)
    #if !os(tvOS)
      model.publishesWidgetSnapshot = false
    #endif
    _model = State(initialValue: model)
    guard launchMode == .normal else { return }

    do {
      try Tips.configure([.displayFrequency(.daily)])
    } catch {
      Logger.tips.error("configure: \(error, privacy: .public)")
    }
  }

  var body: some Scene {
    WindowGroup {
      if launchMode == .normal {
        SiteView(model)
          .environment(\.appHooks, .builder)
      }
    }
    #if !os(tvOS)
      .commands {
        RefreshCommand { await model.load(.refresh) }
      }
    #endif
    #if os(macOS)
      Settings { SettingsView() }
      // The command opens it, so the window menu doesn't list it.
      Window("Venue Places", id: VenuePlaces.windowID) {
        VenuePlacesView(model: model)
          // Restoration only covers a window left open, so it also saves its own frame.
          .windowFrameAutosave(VenuePlaces.windowFrameName)
      }
      .defaultWindowPlacement { _, context in
        let frame = VenuePlaces.defaultWindowPlacement(in: context.defaultDisplay.visibleRect)
        return WindowPlacement(frame.origin, size: frame.size)
      }
      .commandsReplaced { VenuePlacesCommand() }
      .defaultLaunchBehavior(.suppressed)
    #endif
  }
}
