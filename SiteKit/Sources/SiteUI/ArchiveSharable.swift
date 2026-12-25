//
//  ArchiveSharable.swift
//
//
//  Created by Greg Bolsinga on 8/2/23.
//

import Foundation
import SiteCore

// iOS Only:
// When sharing via Messages, link is shared followed by the message text.
// When sharing via Mail, subject is as expected, and message is link followed by message text.
// macOS: Mail shows no subject.

public protocol ArchiveSharable {
  var subject: String { get }
  var message: String { get }
}

extension ShowDigest: ArchiveSharable {
  public var subject: String { self.formatted(.headlinerAndVenue) }
  public var message: String { self.formatted(.full) }
}

extension VenueDigest: ArchiveSharable {
  public var subject: String { String(localized: "Shows at \(self.name)", bundle: #bundle) }
  public var message: String { subject }
}

extension AnnumDigest: ArchiveSharable {
  public var subject: String { annum.formatted(.shared) }
  public var message: String { subject }
}

extension ArtistDigest: ArchiveSharable {
  public var subject: String { String(localized: "Shows with \(self.name)", bundle: #bundle) }
  public var message: String { subject }
}
