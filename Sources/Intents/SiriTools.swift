//
//  SiriTools.swift
//  SiteApp
//
//  Created by Greg Bolsinga on 12/25/26.
//

import AppIntents

// tvOS has no tools, and an attribute can't be in #if, so these conform here, not with @AppIntent(.tool).
#if !os(tvOS)
  extension ShowConcerts: ToolIntent {}
  extension ShowConcertsToday: ToolIntent {}
  extension OpenArtist: ToolIntent {}
  extension OpenVenue: ToolIntent {}
  extension OpenConcert: ToolIntent {}
  extension OpenCategory: ToolIntent {}
#endif
