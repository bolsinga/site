//
//  Vault+RestorableActivity.swift
//  site
//

import Foundation

extension Vault {
  /// What the page at `path` restores, shares and links to.
  package func restorableActivity(for path: ArchivePath) -> RestorableActivity? {
    switch path {
    case .show: digest(show: path)?.restorableActivity
    case .venue: digest(venue: path)?.restorableActivity
    case .artist: digest(artist: path)?.restorableActivity
    case .year(let annum): digest(annum: annum)?.restorableActivity
    }
  }
}
