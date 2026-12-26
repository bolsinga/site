//
//  ArchivePathUserActivityTests.swift
//
//
//  Created by Greg Bolsinga on 6/24/23.
//

import CoreSpotlight
import Foundation
import Testing

@testable import SiteCore

struct ArchivePathUserActivityTests {
  let rootURL = URL(string: "https://www.example.com/")!

  @Test func show() throws {
    let userActivity = NSUserActivity(activityType: "test-type")

    let concert = ShowDigest(
      id: .show("sh17"), date: PartialDate(), performers: [], venue: "v",
      venueID: .venue("v0"), location: Location(city: "c", state: "s"), comment: nil)
    userActivity.update(concert.restorableActivity, url: rootURL)

    #expect(userActivity.isEligibleForHandoff)

    #expect(userActivity.targetContentIdentifier == "sh-sh17")

    #expect(userActivity.isEligibleForSearch)
    #if os(tvOS)
      #expect(userActivity.contentAttributeSet == nil)
    #else
      #expect(userActivity.contentAttributeSet != nil)
    #endif

    #expect(userActivity.isEligibleForPublicIndexing)
    #expect(userActivity.webpageURL == rootURL)

    #expect(try ArchivePath("sh-sh17") == userActivity.archivePath)

    #expect(userActivity.expirationDate != nil)
  }

  @Test func artist() throws {
    let userActivity = NSUserActivity(activityType: "test-type")

    let artist = Artist(id: "ar0", name: "AR0")
    let digest = ArtistDigest(
      id: .artist(artist.id), artist: artist, shows: [], related: [], rank: .empty)
    userActivity.update(digest.restorableActivity, url: rootURL)

    #expect(userActivity.isEligibleForHandoff)

    #expect(userActivity.targetContentIdentifier == "ar-ar0")
    #expect(userActivity.title == "AR0")

    #expect(userActivity.isEligibleForSearch)
    #if os(tvOS)
      #expect(userActivity.contentAttributeSet == nil)
    #else
      #expect(userActivity.contentAttributeSet != nil)
    #endif

    #expect(userActivity.isEligibleForPublicIndexing)
    #expect(userActivity.webpageURL == rootURL)

    #expect(try ArchivePath("ar-ar0") == userActivity.archivePath)
  }

  @Test func venue() throws {
    let userActivity = NSUserActivity(activityType: "test-type")

    let venue = Venue(id: "v10", location: Location(city: "c", state: "s"), name: "V10")
    let digest = VenueDigest(
      id: .venue(venue.id), venue: venue, shows: [], related: [], rank: .empty)
    userActivity.update(digest.restorableActivity, url: rootURL)

    #expect(userActivity.isEligibleForHandoff)

    #expect(userActivity.targetContentIdentifier == "v-v10")
    #expect(userActivity.title == "V10")

    #expect(userActivity.isEligibleForSearch)
    #if os(tvOS)
      #expect(userActivity.contentAttributeSet == nil)
    #else
      #expect(userActivity.contentAttributeSet != nil)
    #endif

    #expect(userActivity.isEligibleForPublicIndexing)
    #expect(userActivity.webpageURL == rootURL)

    #expect(try ArchivePath("v-v10") == userActivity.archivePath)
  }

  @Test func annum() throws {
    let userActivity = NSUserActivity(activityType: "test-type")

    let item = AnnumDigest(annum: .year(1990), shows: [], rank: .empty)

    userActivity.update(item.restorableActivity, url: rootURL)

    #expect(userActivity.isEligibleForHandoff)

    #expect(userActivity.targetContentIdentifier == "y-1990")

    #expect(userActivity.isEligibleForSearch)
    #if os(tvOS)
      #expect(userActivity.contentAttributeSet == nil)
    #else
      #expect(userActivity.contentAttributeSet != nil)
    #endif

    #expect(userActivity.isEligibleForPublicIndexing)
    #expect(userActivity.webpageURL == rootURL)

    #expect(try ArchivePath("y-1990") == userActivity.archivePath)
  }

  @Test func show_withURL() {
    let userActivity = NSUserActivity(activityType: "test-type")

    let concert = ShowDigest(
      id: .show("sh17"), date: PartialDate(), performers: [], venue: "V",
      venueID: .venue("v0"), location: Location(city: "c", state: "s"), comment: nil)

    userActivity.update(concert.restorableActivity, url: rootURL)

    #expect(userActivity.isEligibleForPublicIndexing)
    #expect(userActivity.webpageURL == rootURL)
  }

  @Test func decodeError_noUserInfo() {
    let userActivity = NSUserActivity(activityType: "test-type")
    userActivity.userInfo = nil

    #expect(userActivity.archivePath == nil)
  }

  @Test func decodeError_emptyUserInfo() {
    let userActivity = NSUserActivity(activityType: "test-type")
    userActivity.userInfo = [:]

    #expect(userActivity.archivePath == nil)
  }

  @Test func decodeError_wrongType() {
    let userActivity = NSUserActivity(activityType: "test-type")
    userActivity.userInfo = [NSUserActivity.archivePathKey: 6]

    #expect(userActivity.archivePath == nil)
  }

  @Test func decode() {
    let userActivity = NSUserActivity(activityType: "test-type")
    userActivity.userInfo = [NSUserActivity.archivePathKey: "y-1988"]

    #expect(userActivity.archivePath == ArchivePath.year(Annum.year(1988)))
  }
}
