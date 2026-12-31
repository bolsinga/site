//
//  ClipApp.swift
//  Clip
//
//  Created by Greg Bolsinga on 12/26/26.
//

import SiteCore
import SiteUI
import SwiftUI

@main
struct ClipApp: App {
  @State private var model = SiteModel(urlString: URL.archiveShows)

  var body: some Scene {
    WindowGroup {
      SiteView(model)
    }
    .commands {
      RefreshCommand { await model.load(.refresh) }
    }
  }
}
