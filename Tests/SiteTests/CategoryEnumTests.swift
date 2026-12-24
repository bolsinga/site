//
//  CategoryEnumTests.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 12/24/26.
//

import AppIntents
import Foundation
import Testing

@testable import SiteApp
@testable import SiteCore

struct CategoryEnumTests {
  @Test(arguments: [CategoryEnum.today, .shows, .venues, .artists])
  func urlRepresentationIsTheCategoryURL(category: CategoryEnum) throws {
    let root = try #require(URL.archiveRoot)
    let expected = try #require(category.archiveCategory.url(rootURL: root))
    let url = try OpenURLIntent(urlRepresentable: category).url
    #expect(url.absoluteString == expected.absoluteString)
  }
}
