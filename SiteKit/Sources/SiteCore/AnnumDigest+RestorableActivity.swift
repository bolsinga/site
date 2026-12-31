//
//  AnnumDigest+RestorableActivity.swift
//
//
//  Created by Greg Bolsinga on 6/21/23.
//

import Foundation

extension AnnumDigest {
  package var restorableActivity: RestorableActivity {
    RestorableActivity(
      id: id, title: annum.formatted(),
      searchDescription: String(localized: "See Shows From This Year", bundle: #bundle))
  }
}
