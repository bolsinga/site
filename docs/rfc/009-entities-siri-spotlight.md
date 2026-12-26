# RFC 009: App Intents entities, Siri and Spotlight

Status: Accepted · Updated: 2026-12-26 · Code: `Sources/Intents`, `SiteKit/Sources/SiteCore/VaultLoader.swift`, `Sources/Intents/VaultProvider.swift`, `Sources/App/SiteAppApp.swift`,
`SiteKit/Sources/SiteCore/NSUserActivity+*.swift`, `SiteKit/Sources/SiteCore/RestorableActivity.swift`, `SiteKit/Sources/SiteCore/*+RestorableActivity.swift`, `SiteKit/Sources/SiteCore/SiteModel.swift`

## Summary

The app describes its archive to the system as App Intents entities, so Siri, Shortcuts and
Spotlight can find an artist, a venue or a concert and open it, or answer a question about it
without opening the app. An entity is a read-only view of one archive item, identified by the
item's `ArchivePath`. Opening one is a URL, and goes through the same code as any other link
([RFC 003](003-navigation-entry-points.md)). This RFC is what is exposed, how the entities are built and queried, what the
shortcuts do, and how Spotlight is kept in step with the archive.

## What is exposed

| Type | Is | Id | Opens | Indexed |
|---|---|---|---|---|
| `ArtistEntity` | an artist | the `ArchivePath`'s raw ID | its page (`OpenArtist`) | yes |
| `VenueEntity` | a venue | the same | its page (`OpenVenue`) | yes |
| `ConcertEntity` | a show | the same | its page (`OpenConcert`) | yes |
| `CityEntity` | a city and state | `"City, State"` | nothing | no |
| `CategoryEnum` | Today, Shows, Venues or Artists | its raw value | the category (`OpenCategory`) | no |

### Rules

1. An entity's id MUST be the item's `ArchivePath` in its `.rawID` form ([RFC 004](004-archive-path-category-navigation.md)), held in `EntityPath`, so an entity from
   Siri or Spotlight and the page the app shows are the same thing. `EntityPath` MUST be
   `Codable` as that same string, since the system encodes entity ids. A city has no page, and is
   named by its city and state, because a city name alone isn't unique.
2. `CategoryEnum`'s raw values are saved by the system in shortcuts, so they MUST NOT be renamed
   or reused. Settings and Search aren't offered.
3. An entity MUST carry the item's website URL, and `Open…` intents MUST be
   `URLRepresentableIntent`s, so opening is a URL and nothing in `Sources/Intents` knows about the
   app's navigation. An item whose URL can't be made has no entity. Artist, venue and concert
   entities are `Transferable` as text only: the `ArchiveSharable` message in-app sharing sends
   ([RFC 014](014-search-and-sharing.md)), kept on the entity when it is made, since the exporter
   MUST be synchronous. The URL MUST NOT be a transfer representation as well: Shortcuts then hands
   on a temporary file in place of the link, and `URLRepresentableEntity` already gives the URL.
4. `CategoryEnum` MUST be a `URLRepresentableEnum` whose URLs are the categories' website URLs
   ([RFC 004](004-archive-path-category-navigation.md)), so `OpenCategory` is a
   `URLRepresentableIntent` like the others and reads no archive. The URLs are made from
   `URL.archiveRoot` with `ArchiveCategory.url(rootURL:)`, so no host is written in `Sources/Intents`.
5. Only `@Property` members are visible to the system. Values used to match a search, or to find
   a related entity (the venue and artist ids and names on a concert), are plain stored values.
6. What links to other entities (a concert's venue and artists, an artist's or venue's concerts)
   MUST be a `@DeferredProperty`, built when asked for, so an entity stays small.
7. A partial date is exposed as year, month and day with 0 for what is unknown, a flag, and a
   `date` that is the distant past unless every part is known, so a sort follows the calendar.

## Building and finding entities

Entities are made from the archive's digests by the `Vault` (`artistEntity(for:)` and the like),
which also supplies the URL, from what the digests ([RFC 006](006-precomputed-music-data.md)) already hold.

8. Code that runs in an intent reads the archive through `@Dependency var provider:
   VaultProvider`, and `try await provider.vault()` (or `provider.catalog()`). `SiteAppApp`
   registers the provider with `AppDependencyManager` in `init`, before any scene exists. The
   provider is `VaultLoader<EntityCatalog>`: the loading is in `SiteCore`, and the catalog, which
   holds `AppEntity` values, stays in the app. The
   system runs an intent in a launched app that has no scene, so no view has loaded the archive,
   and it fails an intent whose dependency is missing at once, not after a wait.
   The provider answers with the vault it has loaded, and otherwise loads one itself, from the
   saved archive when it is current ([RFC 005](005-music-loading.md)), sharing that load among
   everything that asks while it runs. A failed load throws, and the next ask tries again.
9. `SiteModel` loads through the same provider ([RFC 005](005-music-loading.md)), so a newer load
   replaces the vault and the `EntityCatalog` an intent sees, and the app and an intent never read
   the archive twice at once. A deferred property is asked for by the system outside of an
   intent, where `@Dependency` can't be read, so it uses `EntityVault.vault()`, which asks the
   same provider.
10. Every entity type has a query with these parts:
    - **By id.** The ids that exist, in the order asked.
    - **Suggested.** The artists, venues or concerts of today's date, or the five most recent
      when there are none. Each artist or venue is suggested once, where it last appears.
    - **By string.** A localized, case and diacritic insensitive match on the name: for artists
      and venues, `Vault.artistIDs(matchingName:)` and `venueIDs(matchingName:)`, and the venue
      or an artist for concerts. This is how Siri resolves a spoken name, and when it returns more
      than one, Siri asks which was meant, so it MUST return only the best kind of match (exact
      names, else names starting with it, else names containing it), most shows first, and at
      most `Vault.spokenMatchLimit` (5), as voice-only Siri reads every choice aloud.
    - **By property.** `EntityPropertyQuery` with comparators for the properties listed below,
      evaluated over every entity, and sorted before the limit is applied.
11. A query that goes through every entity (by property, and a concert's by string, and the list
    of cities) MUST read them from `EntityCatalog`, which makes each kind the first time it is
    asked for and keeps it until the next load. The provider makes a new one with each
    `Vault`, so entities are never kept from an older archive. Entities are kept in memory from the
    first such query until the next load.

| Entity | Searchable properties | Sortable by |
|---|---|---|
| Artist | name, show count, venue count, related names | the same, except related |
| Venue | name, city, state, show count, artist count, related names | the same, except related |
| Concert | venue, artists, year, month, day, date, unknown date, artist count | date, artist count |
| City | every city, as a list, and by name | none |

## Shortcuts and Siri

`SiteShortcuts` gives Siri phrases for opening a category, for the concerts by an artist, at a
venue and in a city, and for today's concerts. The phrases are in `AppShortcuts.xcstrings`.
On iOS, the Today screen's page for today shows a `SiriTipView` for `ShowConcertsToday`, with or
without shows. The app gives the intent to SiteUI as `AppHooks.todayShortcut`, since SiteUI can't
see the app's intents. Once dismissed, the tip stays hidden (`today.tip`, RFC 011). `SiriTipView`
doesn't exist on macOS, and tvOS doesn't show it.

12. The app MUST call `updateAppShortcutParameters()` at launch, so phrases that name an artist, a
    venue or a city know the entities the archive has. It reads them through the provider, so it
    works when the app was launched for an intent and has no scene.
13. `ShowConcerts` and `ShowConcertsToday` answer: they return the concerts, a dialog, and an
    interactive snippet (`ConcertsSnippetIntent`) of six at a time. The dialog shown with the
    snippet is the count ("Found 3 concerts"); the spoken one also names the first concert and
    its venue, since there may be no screen. Tapping a concert in the snippet runs `OpenConcert`.
    Previous and Next run `ShowConcertsPage`, which sets the page for that snippet's id in memory,
    and the system then runs the snippet intent again to draw it. The snippet intent MUST stay a
    pure read, as the system may run it again at any time. The page isn't saved: the system keeps
    the app running while a snippet shows, and a new snippet starts on the first page. The intents MUST NOT open
    the app, and say so with `supportedModes` of `.background`. A search narrows by any mix of
    artist, venue, city and date, and a part left out does not narrow (`ConcertSearch`). Its
    summary in Shortcuts leads with the first of artist, venue and city that is set ("Show
    concerts by …", "at …", "in …"), and lists the other parameters below it.
14. "Today" is the day of the leap year, as in the app's Today screen.
15. Siri's model can call `ShowConcerts`, `ShowConcertsToday` and the four `Open…` intents as
    tools (`SiriTools.swift`) on iOS and macOS 27.3 or later. Tools need 27.3 and tvOS has none,
    and an attribute can't be inside `#if`, so the `ToolIntent` conformances are
    `@available(iOS 27.3, macOS 27.3, *)` extensions left out of tvOS, not `@AppIntent(.tool)`,
    and the intents stay in Shortcuts and Spotlight on 27.0. Siri doesn't use App Shortcut phrases
    once an app has a tool, so the tools MUST cover what the phrases do. The phrases still work in
    Spotlight and Shortcuts. The model decides when to call a tool, how to fill it, and what a
    result means, from the titles and descriptions of the intents, their parameters, and the
    titles of the properties of the entities they take and return, so each intent and parameter
    MUST have a description that says what the archive is and what the value means, and each
    property MUST have a title that names it.

## Spotlight

`indexForSpotlight()` puts every artist, venue and concert in a `CSSearchableIndex` named
`SiteApp`, as `IndexedEntity`s with the URL, and keywords from related names, venue addresses
and the artists and venue of a concert. It runs after each load that is not a preview, and not on
tvOS.

16. The index MUST record what it holds, as the client state of its last batch: the
    `spotlightIndexVersion` and the archive's `timestamp`. When that equals the current one,
    nothing is indexed.
17. `spotlightIndexVersion` MUST be bumped whenever what is indexed changes, so an index made by an
    older build is replaced.
18. A refresh is one batch: delete the three entity types, index them again, then end the batch
    with the new state. A failure, or a cancelled load, MUST end the batch with the old state,
    so the next load tries again.
19. When the system asks (`IndexedEntityQuery`), the ids named are indexed again, and ones the
    archive no longer has are deleted. A request for everything forces a full index.

## Onscreen content

The artist, venue and show pages set `appEntityIdentifier` on the view and on their
`NSUserActivity`, so Siri can act on what is showing. Both come from `AppHooks.entityIdentifier`,
which the app supplies to SiteUI. The activity gets it only when the page has a URL, as the entity
requires one.

## Rationale

- **The path as the id.** The website's IDs are stable across archive updates, and parsing one
  already exists for links. An entity, a link and a page are then one thing.
- **URL as the way to open.** The system's own open intents need nothing beyond the URL, and the
  app keeps one way to turn a URL into a screen.
- **Answer in the intent.** A question like "what shows were here today" is better answered with
  a list than by opening the app, so those intents return a value, dialog and snippet.
- **A provider, not a view.** Intents are the one entry point that can run with no scene, and a
  scene is what loads the archive. Registering the vault when a view had loaded it left them
  with nothing, and Shortcuts showed "This current action is not allowed" for every parameter.
  A provider that exists from launch, and loads on demand, makes the archive available to
  whatever asks.
- **Tools beside phrases.** Siri's model can answer requests a fixed phrase can't, such as
  concerts by an artist in a city, from the same intents.
- **No property descriptions.** `@Property(description:)` and its computed and deferred forms need
  27.3, and a property wrapper on a stored property can't be gated with `@available`, so they
  would raise the deployment target. The properties have titles only until the target is 27.3,
  and Xcode's Siri Integration Advisor reports each one.
- **A stamp on the index.** Indexing everything is slow work. The stamp makes a launch on the same
  archive cost one read, and the version covers changes the archive's date can't show.

## Open questions

- **Cities.** `CityEntity` is a parameter only. It isn't indexed, and has no page to open.
