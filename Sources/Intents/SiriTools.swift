//
//  SiriTools.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 12/25/26.
//

import AppIntents

// Tools need 27.3 and tvOS has none; an attribute can't be in #if, so these aren't @AppIntent(.tool).
#if !os(tvOS)
  @available(iOS 27.3, macOS 27.3, *)
  extension ShowConcerts: ToolIntent {}
  @available(iOS 27.3, macOS 27.3, *)
  extension ShowConcertsToday: ToolIntent {}
  @available(iOS 27.3, macOS 27.3, *)
  extension OpenArtist: ToolIntent {}
  @available(iOS 27.3, macOS 27.3, *)
  extension OpenVenue: ToolIntent {}
  @available(iOS 27.3, macOS 27.3, *)
  extension OpenConcert: ToolIntent {}
  @available(iOS 27.3, macOS 27.3, *)
  extension OpenCategory: ToolIntent {}
#endif
