//
//  ArchiveNavigationUserActivityModifier.swift
//  site
//
//  Created by Greg Bolsinga on 9/29/24.
//

import AppIntents
import SiteCore
import SwiftUI
import os

extension ArchiveCategory {
  public static let activityType = "gdb.SiteApp.view-archiveCategory"
}

extension ArchivePath {
  static let activityType = "gdb.SiteApp.view-archivePath"
}

extension Logger {
  fileprivate static let navigationUserActivity = Logger(category: "navigationUserActivity")
}

struct ArchiveNavigationUserActivityModifier: ViewModifier {
  let activity: ArchiveActivity
  let urlForCategory: (ArchiveCategory) -> URL?
  /// The sort of the category in `activity`, if it has one.
  let categorySort: ArchiveCategorySort?

  @Environment(VaultModel.self) private var model
  @Environment(\.appHooks) private var appHooks

  func body(content: Content) -> some View {
    Logger.navigationUserActivity.log("activity: \(activity, privacy: .public)")
    return
      content
      .userActivity(
        ArchiveCategory.activityType, isActive: appHooks.advertisesActivities && activity.isCategory
      ) { userActivity in
        guard let category = activity.category else { return }

        Logger.navigationUserActivity.log("update category \(category.rawValue, privacy: .public)")
        userActivity.update(category, url: urlForCategory(category), sort: categorySort)
      }
      .userActivity(
        ArchivePath.activityType, isActive: appHooks.advertisesActivities && activity.isPath
      ) { userActivity in
        guard let path = activity.path else { return }

        Logger.navigationUserActivity.log("update path \(path.formatted(.json), privacy: .public)")
        guard let pathUserActivity = model.vault.restorableActivity(for: path) else { return }
        let url = model.vault.url(for: path)
        userActivity.update(pathUserActivity, url: url)
        // The entity requires a URL.
        if url != nil { userActivity.appEntityIdentifier = appHooks.entityIdentifier(path) }
      }
  }
}

extension View {
  func advertiseUserActivity(
    for activity: ArchiveActivity,
    urlForCategory: @escaping (ArchiveCategory) -> URL?,
    categorySort: ArchiveCategorySort? = nil
  ) -> some View {
    modifier(
      ArchiveNavigationUserActivityModifier(
        activity: activity, urlForCategory: urlForCategory, categorySort: categorySort))
  }
}
