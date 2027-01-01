# RFC 017: The command-line tool and the diary data

Status: Accepted · Updated: 2026-12-31 · Code: `Builder/site_tool` (`Program`, `*Command`,
`RootURLArguments*`, `AppSiteAssociation`), `Builder/App/main.swift`, `Sources/DiaryData` (`Diary`, `Entry`, `Diary+URL`),
itunes_json's `iTunes` product (`iTunes.Program`)

## Summary

`site_tool` prints the website's data and a few generated files from a terminal, for checking the
generator's output and to choose new ids. It is not a separate binary: Builder's macOS
executable runs it when it is given arguments. SiteApp has no command line. The app's loading ([RFC 005](005-music-loading.md), [RFC 006](006-precomputed-music-data.md)) is cached and
conditional; the tool's `Bracket`, `Music` and diary reads go straight to a URL.

## Invocation

Builder's `main.swift` calls `Program.asyncMain()` on macOS when `CommandLine.arguments.count > 1` and
`arguments[1]` does not contain `NSTreatUnknownArgumentsAsOpen`. Otherwise it starts
`SiteBuilder`. Every other platform always starts the app. The `site_tool` sources are filtered to
macOS in the Xcode project and are built into the `Builder` target with swift-argument-parser.
`SiteApp` starts `SiteAppApp` with `@main` and does not link swift-argument-parser.
CI builds and tests the `Builder` scheme; it never runs the tool.

```
<Builder executable> [subcommand] <root-url> [options]
```

The root URL is one argument, parsed with `URL(string:)`; a string it rejects throws
`RootURLError.notURLString`. The tool appends a file name to it with `appending(path:)`.

## Commands

`Program` is `site_tool`; `dumpVault` is the default subcommand. `--version` prints the app's
version and build number, `2.0.1 (23)`, from the bundle (`Bundle.version` in `SiteCore`, which
Settings shows too).

| Command | Reads | Prints |
|---|---|---|
| `dumpVault <url> [--search-string s]` | `shows.json` | Counts of artists, shows, venues; every show (`.full`, newest first); every venue (`.oneLine`); each artist with shows and its shows; optionally the venues and artists matching `s` |
| `dumpLookup <url>` | `shows.json` | The `Lookup` as JSON |
| `dumpBracket <url>` | `music.json` | The `Bracket` as JSON |
| `nextID <url>` | `music.json` | `Next Show: n`, `Next Venue: n`, `Next Artist: n` |
| `dumpDiary <url>` | `diary.json` | `<title> has <n> entries.` |
| `tunes [subcommand]` | the Music library, or an archive | itunes_json's `tunes` commands; `tunes backup`, its default, writes the library's tracks as JSON |
| `associatedDomains` | Builder's signing team | The apple-app-site-association JSON: `applinks` for the app ID, `appclips` for `<appID>.Clip` |

The JSON dumps use sorted keys, pretty printing and ISO 8601 dates, and are printed once.
`associatedDomains` reads the team ID from the code signature of the app it runs in and joins it
to SiteApp's bundle ID, `gdb.SiteApp`, for the app ID (`<team>.<bundleID>`), so it fails in a
Builder built without a team. It builds the file from `AppSiteAssociation`, printed with sorted keys, pretty
printing and unescaped slashes. Its `applinks` components are the URL paths of an artist, a
show and a venue `ArchivePath` with `*` as the ID ([RFC 004](004-archive-path-category-navigation.md)):
`/bands/*.html`, `/dates/*.html`, `/venues/*.html`. Its `appclips` name the App Clip,
`<appID>.Clip`.

`tunes` is `iTunes.Program` from itunes_json's `iTunes` product, which only Builder links: the
command iTunesJson.app runs, with its own subcommands and options. `tunes backup` reads the library
with `ITLibrary` and writes `itunes.json` to standard output, to `--output-directory`, or into a
git repository with `--json-git`, as iTunesJson.app does. Builder isn't sandboxed, so it can write
there and run git, and its Info.plist has `NSAppleMusicUsageDescription`, without which the
system ends it when it opens the library.

## How the tool loads

| Command | Path | `Last-Modified` | Bracket cache |
|---|---|---|---|
| `dumpBracket` | `Bracket(url:)` | not read | not read or written |
| `nextID` | `Bracket(url:artistsWithShowsOnly: false)` | not read | not read or written |
| `dumpVault`, `dumpLookup` | `Vault.load` / `Lookup(url:)` with `policy: .uncached` | not read | not read or written |
| `dumpDiary` | `Diary.load` | not read | none |

`Bracket(url:)` downloads with `.reloadIgnoringLocalCacheData`, decodes, and derives the snapshot
([RFC 006](006-precomputed-music-data.md)); the date it returns is not used. `dumpVault` and `dumpLookup` use [RFC 005](005-music-loading.md)'s
`uncached` policy, so they always download and print from the download. No `HEAD` is sent, and the
`Bracket` the app saved in its Caches is neither read nor replaced.

## The diary

`Diary` (`timestamp`, `colophon`, `header`, `title`, `statics`, `friends`, `entries`) and `Entry`
(`timestamp`, optional `title`, `id`, `comment`) decode `diary.json` at the archive root with the
shared `fromJSON` (ISO 8601 dates), next to `shows.json` and `music.json`. Only `dumpDiary` reads it
today; the app, widgets and intents do not yet. The app is meant to use the diary in the future,
which is why `DiaryData` is in `Sources`, compiled into SiteApp on every platform, and not limited to the tool.
`Diary.load` does a plain `URLSession.shared` request with no cache policy and no status check.

## Next IDs

The archive's ids are the `ID` strings of `ArchivePath` (its `description`); shows, venues and
artists each have their own map. `nextID` loads the music with
`artistsWithShowsOnly: false`, so artists without shows still hold their ids. For each of the
three maps it strips every non-digit from each key, and parses the result as an `Int` (keys
with no digits are dropped). It builds `0..<count`, removes the existing numbers, and prints the
smallest one left. If nothing is left, it prints the number of keys, which for an empty map is
`0`.

## Rules

1. The tool MUST run only in Builder on macOS, and only when Builder's `main.swift` finds
   arguments; with none (or with `NSTreatUnknownArgumentsAsOpen` first) the app starts. SiteApp
   MUST NOT have a command line.
2. A command that fails MUST throw, and swift-argument-parser prints the error and exits
   non-zero. The commands catch no errors. A JSON dump that can't be made into text throws
   `OutputEncodingError` ("cannot encode bracket" or "cannot encode lookup"), so the command exits
   non-zero instead of printing the message as if it were the dump.
3. The tool MUST NOT read or write what the app saved. `dumpVault` and `dumpLookup` load with
   the `uncached` policy, so a Mac that has run the app keeps its saved `Bracket`, and a failed
   download is an error and not a stale answer.
4. `nextID` MUST load all artists, not only those with shows.
5. The JSON dumps MUST use sorted keys and ISO 8601 dates, so output is stable for diffing.
   The text dumps have no stated stability.

## Rationale

- **Straight to the URL.** `Bracket(url:)` shows what the generator produced now, with no
  dependence on what an earlier run saved, and no change to it. The tool runs in Builder's
  executable and so shares its caches, which is why it is kept away from Builder's cache.
- **Gaps first.** A new id fills a gap before extending the sequence, so ids stay dense.
- **In Builder.** The tool shares Builder's code without a target of its own, and SiteApp, which
  ships, starts only its windows.
- **The diary on every platform.** The app will use it, so it is built for the app's platforms
  now, and the tool is its only reader until then.

## Open questions

- The id format (prefix and number) is not read here; `nextID` assumes digits in each id.
- Where `shows.json` and `music.json` come from is outside this repo (the generator).
