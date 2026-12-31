//
//  SiteAppApp.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 3/24/23.
//

import AppIntents
import SiteCore
import SiteUI
import SwiftUI
import TipKit
import os

#if !os(tvOS)
  import WidgetKit
#endif

extension Logger {
  fileprivate static let tips = Logger(category: "tips")
}

@main
struct SiteAppApp: App {
  #if os(iOS)
    @UIApplicationDelegateAdaptor private var appDelegate: SiteAppDelegate
  #endif
  @State private var model: SiteModel
  private let launchMode = LaunchMode()

  init() {
    let urlString = URL.archiveShows
    // Intents can run before there is a scene to load the archive, so they get it from this.
    let model = SiteModel(urlString: urlString)
    _model = State(initialValue: model)
    guard launchMode == .normal else { return }

    let provider = VaultProvider(urlString: urlString)
    AppDependencyManager.shared.add(dependency: provider)
    EntityVault.provider = provider

    model.vaultProvider = provider
    #if !os(tvOS)
      model.indexSpotlight = { await $0.indexForSpotlight() }
      model.reloadWidgetTimelines = {
        WidgetCenter.shared.reloadTimelines(ofKind: ShowsTodayWidgetKind.kind)
      }
    #endif

    SiteShortcuts.updateAppShortcutParameters()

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
          .environment(\.appHooks, .app)
      }
    }
    #if !os(tvOS)
      .commands {
        RefreshCommand { await model.load(.refresh) }
      }
    #endif
    #if os(macOS)
      Settings { SettingsView() }
    #endif
  }
}
