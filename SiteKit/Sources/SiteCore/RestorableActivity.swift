//
//  RestorableActivity.swift
//  site
//
//  Created by Greg Bolsinga on 8/29/25.
//

import Foundation

/// What an archive item says about itself to the system, so it can be restored, handed off and found.
package struct RestorableActivity: Sendable {
  package let id: ArchivePath
  package let title: String
  package let searchDescription: String

  package init(id: ArchivePath, title: String, searchDescription: String) {
    self.id = id
    self.title = title
    self.searchDescription = searchDescription
  }
}
