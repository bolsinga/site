# RFC 015: Continuous integration and release

Status: Accepted · Updated: 2026-12-31 · Code: `.github/workflows/main.yml`,
`.github/workflows/release.yml`, `.github/actions/setup-xcode/action.yml`, `.github/scripts/linux-checks.sh`, `.github/scripts/check-format.sh`, `.github/scripts/check-boundaries.sh`, `.github/scripts/check-strings.sh`, `.github/dependabot.yml`, `Config.xcconfig`, `scripts/bump-version.sh`,
`.github/workflows/retry.yml`, `.github/scripts/check-result-bundle.sh`, `SiteApp.xcodeproj` (schemes `SiteApp` and `Builder`, build settings), `Sources/App/SiteApp.entitlements`,
`SiteWidgets/SiteWidgetsExtension.entitlements`, `Clip/Clip.entitlements`

## Summary

Two GitHub Actions workflows build the app and its tests. Neither runs the tests, signs,
archives, uploads or publishes anything. This RFC is what each workflow runs and when, how the
project is versioned and signed, and what a change has to pass. It records what the files do, and
how a release is made by hand today, not what a release process should be.

## Workflows

| | `push-and-prs-on-main` (`main.yml`) | `release-builds` (`release.yml`) |
|---|---|---|
| Trigger | a push to `main`, or a pull request into `main` | a GitHub release is `published` |
| Runner | `xcode-27` for `build`, `ubuntu-latest` for `checks` | the same |
| Steps | identical | identical |

The steps are identical, so a release gets the same checks a pull request does, on the release's
commit, and nothing more. `release.yml` also lists `branches: [ main ]` under `release`. GitHub
documents `branches` filters for push and pull request events, so under `release` it has no
documented effect, and a release is built from the tag it was published on.

### Jobs

Each workflow has two jobs. `build` is the steps below, on one macOS runner. `checks` needs no
Xcode, so it runs on `ubuntu-latest`, in the `swift:6.4.4` container. It is one step,
`.github/scripts/linux-checks.sh`, which marks the checkout as a safe directory for git, starts
the format, boundaries and strings checks at once, waits for all three, and prints each one's
output in its own group with whether it passed. It fails if any of them failed, and names it.
Each check is a script in `.github/scripts` that takes a repository root, so it can be run by hand,
as can `linux-checks.sh`.

`check-format.sh` prints the `swift format` version, then runs
`swift format format --in-place --recursive Sources SiteKit/Sources SiteKit/Tests SiteKit/Package.swift Tests SiteWidgets Clip Builder BuilderTests`, and
fails if that changes any of those files (`git diff --exit-code`), printing the change and the
command that fixes it. It then runs `swift format lint --strict --recursive` over the same
directories, which fails on any warning. `check-boundaries.sh` uses bash, grep and awk. It fails if a file of `SiteKit/Sources/SiteCore` imports `SwiftUI`, `UIKit`, `AppKit`,
`WidgetKit` or `AppIntents`; if it uses `.shared`, `UserDefaults`, `.standard`, `Bundle.main` or
`ProcessInfo.processInfo`, except `Bundle.main` in `Logger+Category.swift`, which names the log
subsystem; or if it uses `FileManager.default` or `NotificationCenter.default` anywhere but as
the default value of a parameter. `check-strings.sh` uses bash, git and awk, and reads the
catalogs as Xcode writes them, with each key at four spaces. It fails on any key of a tracked `.xcstrings` whose `extractionState` is
`stale`, naming the catalog and the key.

### Build

One job runs every step in order on a single `xcode-27` runner. Each step after the first runs
with `if: ${{ !cancelled() }}`, so a failing step doesn't skip the rest, and the job fails if any
step failed.

| Step | Runs |
|---|---|
| Build Tests macOS | `xcodebuild build-for-testing` of scheme `SiteApp` for `platform=macOS` |
| Build Tests SiteKit | `swift build --build-tests` of the `SiteKit` package |
| Build Tests Builder macOS | `xcodebuild build-for-testing` of scheme `Builder` for `platform=macOS` |
| Build macOS, iOS and tvOS | one build of scheme `SiteApp` for `platform=macOS`, `generic/platform=iOS Simulator` and `generic/platform=tvOS Simulator`, with one result bundle |
| Build Builder macOS, iOS and tvOS | the same build of scheme `Builder` |

Before building, the job checks out with `actions/checkout@v7`, then runs the local action
`.github/actions/setup-xcode`. It prints `sw_vers` and the installed Xcodes, selects the newest
`/Applications/Xcode_27.*.app` with `xcode-select`, accepts the license, runs first launch,
checks that the version is at least its `minimum-version` input (27.3), and prints the SDKs and
the scheme's destinations. All builds pass `-skipPackagePluginValidation`.
The macOS test build passes `CODE_SIGNING_ALLOWED=NO`; the other build steps don't. Each
`xcodebuild` step writes a result bundle to `$RUNNER_TEMP` with `-resultBundlePath`, then runs
`.github/scripts/check-result-bundle.sh` on it, which reads the build's warnings and analyzer
warnings with `xcresulttool get build-results`, reports each as an error, and fails the step if
there are any.

### Changing the Xcode version

The floor is the `default` of `minimum-version` in `.github/actions/setup-xcode/action.yml`, and
the workflows don't pass it.

- **A newer point release (27.4):** the build needs nothing. The newest installed `Xcode_27.*.app` is used.
- **A new Swift version in Xcode:** change the `checks` job's `container` in both workflows to the
  `swift` image of that version, such as `swift:6.4.5` (rule 8).
- **A higher floor in the same major version:** raise the default, such as to `'27.4'`. A higher deployment target needs an
  Xcode with that SDK, so the floor is at least the deployment target.
- **A new major version (28):** raise the default to `'28.0'` or higher, because the major version
  of the default decides which `Xcode_*` apps are considered, and change the runner label in both
  workflows. Rule 3 and the table above change with them.

### Retries

GitHub does not always have a Mac for a job
([actions/runner-images#15291](https://github.com/actions/runner-images/issues/15291)). It cancels a
job that has waited 15 minutes for one, a time that can't be changed, and the run fails. `Retry macOS`
(`retry.yml`) runs after each run of the two workflows above. If every job that did not pass is a
macOS job that was cancelled before its first step, it runs those jobs again, up to 3 times, and
keeps the results of the others. It leaves alone a run with any other failure, and a run that
somebody cancels. Each of its runs is named for the run's title and branch, and its summary links
the pull request, the commit and the attempt it looked at, and says whether it ran the jobs again.

GitHub uses the `retry.yml` on `main`, whatever branch the run was for, and finds the two workflows
by `name`, so renaming one is a change to `retry.yml` too. Its token can run jobs again and
writes nothing else, and it doesn't check out the code of the run.

### How a release is made today

A release is made at the desk. Nothing about it is automated:

1. The versions are bumped at the desk with `scripts/bump-version.sh` (see Versions and signing),
   and the change is committed.
2. The signed app is built at the desk, with the team id in the git-ignored
   `DevelopmentTeam.xcconfig`, and distributed from there ([#1786](https://github.com/bolsinga/site/issues/1786)
   would build and sign it in CI).
3. Publishing a GitHub release runs `release.yml`, which repeats the checks of `main.yml` and
   produces no artifact.

The team id is kept out of the repository by `DevelopmentTeam.xcconfig` (see Versions and
signing). No workflow reads a secret.

### What CI does not do

No step runs a UI test, a physical-device build, an archive, a notarization or an
upload. No step reads a repository secret or an input; the only credential-shaped setting is
`DEVELOPMENT_TEAM`, which comes from a local file (see Versions and signing).

## Scheme and targets

| Target | Product | Platforms |
|---|---|---|
| `SiteApp` | application | macOS, iOS, tvOS (`appletvos`, `iphoneos`, simulators, `macosx`) |
| `SiteWidgetsExtension` | app extension | iOS and macOS only, no tvOS |
| `Clip` | App Clip, embedded in `SiteApp` on iOS only | iOS |
| `Builder` | application, built from `Sources` and `Builder`, with its own `App` in `Builder/App` | runs on macOS; builds for macOS, iOS and tvOS, as `SiteApp` does |
| `Tests` | unit-test bundle | the same as `SiteApp`, its host; run by the scheme's `Tests.xctest` testable |
| `BuilderTests` | unit-test bundle | the same as `Builder`, its host; run by scheme `Builder`'s `BuilderTests.xctest` testable |

The shared scheme `SiteApp` builds `SiteApp.app` for testing and runs the `Tests` testable in
Debug. Its archive action uses Release. `xcodebuild` builds with the scheme's default
configuration, which is Debug for a build and a test. The test action has its own environment, not
the run action's, and sets `SITE_QUIET_HOST=1`, which makes the app that hosts the tests start none
of its own work ([RFC 016](016-testing.md)).

The shared scheme `Builder` builds `Builder.app` and runs it in Debug, and runs the `BuilderTests`
testable in Debug with `SITE_QUIET_HOST=1`, as `SiteApp`'s does.
`Builder` syncs two folders, `Sources` and `Builder`; `SiteApp` syncs only `Sources`, so code only
Builder uses goes in `Builder` and needs no membership exception.
`Builder` leaves out `Sources/Intents`, SiteApp's `App`, its delegates,
`AppShortcuts.xcstrings`, `AppIntents.stringsdict`, SiteApp's `Localizable.xcstrings` and `Info.plist`, and
has its own `Builder/App/Localizable.xcstrings`, filled from the code it builds. It has no
entitlements file, so it has no App Intents, Handoff activity types, app group or associated
domains. It embeds no widget or App Clip. It isn't sandboxed, as it never ships, and it links
itunes_json's `iTunes` product, with `NSAppleMusicUsageDescription` for the library
([RFC 017](017-site-tool.md)).

## Versions and signing

| Setting | Value | Where |
|---|---|---|
| `MARKETING_VERSION` | `2.0.1` | `Config.xcconfig`, for `SiteApp`, `SiteWidgetsExtension`, `Clip` and `Builder`, Debug and Release |
| `CURRENT_PROJECT_VERSION` | `23` | `Config.xcconfig`, for the same eight configurations |
| `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION` | `1.0`, `1` | `Tests`; `BuilderTests` takes the file's |
| Deployment targets | `27.3` for macOS, iOS and tvOS, and in `SiteKit/Package.swift` | project level |
| Bundle ids | `gdb.SiteApp`, `gdb.SiteApp.SiteWidgets`, `gdb.SiteApp.Clip`, `gdb.SiteApp.Builder`, `gdb.Tests`, `gdb.BuilderTests` | per target |
| App group | `group.gdb.SiteApp` | app, widget and App Clip entitlements |
| Associated domains | `applinks:www.bolsinga.com`, `appclips:www.bolsinga.com` | app entitlements; the App Clip has `appclips:www.bolsinga.com` |
| `DEVELOPMENT_TEAM` | `$(inherited)`, from `Config.xcconfig` | project |

The project is in Xcode's JSON format, `SiteApp.xcodeproj/project.xcproj`, which Xcode 27 and
later read, so every Xcode CI accepts (rule 3) can build it.
`Config.xcconfig` is the base configuration of every target, and holds the versions once. `SiteApp`,
`SiteWidgetsExtension`, `Clip` and `Builder` don't set them in `project.xcproj`, so they take the file's.
`Tests` keeps `1.0` and `1` in the project, which override the file, as its bundle isn't
distributed. `scripts/bump-version.sh <marketing-version>` sets `MARKETING_VERSION` and adds one to
`CURRENT_PROJECT_VERSION`. It refuses a marketing version lower than the current one, and refuses
to run while `project.xcproj` sets another version, which would override the file. No workflow or
build phase sets the versions. `Config.xcconfig` includes `DevelopmentTeam.xcconfig` with
`#include?`, so the file is optional. It is git-ignored, so CI builds without a team, and a local
build with that file signs with the developer's team.

## Rules

1. A change MUST build with scheme `SiteApp` for `platform=macOS`, `generic/platform=iOS
   Simulator` and `generic/platform=tvOS Simulator`, and so MUST scheme `Builder`, which is only
   run on macOS but builds for all three so its code keeps compiling. One step builds a scheme for
   all of its destinations, with a `-destination` for each, so a failure names the platform in the
   log, not the step. Every step of the one `build` job runs even when an earlier one fails, and a
   failed step fails the pull request.
2. The `Tests` and `BuilderTests` targets and the tests of the `SiteKit` package MUST pass on macOS. The runners' macOS
   is older than the 27.3 deployment target, so CI builds the tests but doesn't run them, and they
   are run on a Mac before a change lands.
3. The `build` jobs MUST build with Xcode 27.3 or newer on a runner labeled `xcode-27`, and fail
   when the newest installed Xcode of that major version is older than 27.3, whose SDK has the Siri tool API. The minimum is the
   `minimum-version` input of `.github/actions/setup-xcode`, in one place. A change to the runner
   label is a change to both workflow files, and they MUST stay the same. The `checks`
   job MUST NOT need Xcode, so it runs on Linux.
4. `main.yml` and `release.yml` MUST keep running the same steps, so a release is never built
   with different checks than the commit it was merged with.
5. The app, the widget, the App Clip and the app group id MUST match across `project.xcproj` and the
   three entitlements files. The widget reads the app's snapshot through that group ([RFC 007](007-shows-today-widget.md)).
6. `SiteApp`, `SiteWidgetsExtension`, `Clip` and `Builder` MUST share `MARKETING_VERSION` and
   `CURRENT_PROJECT_VERSION` in every configuration, by taking them from `Config.xcconfig`. They
   MUST NOT set them in `project.xcproj`. A version change is made with `scripts/bump-version.sh`,
   and every bump adds one to the build number.
7. A change MUST NOT put a team id, certificate or token in a tracked file. The team id belongs in
   the git-ignored `DevelopmentTeam.xcconfig`.
8. Code MUST be `swift-format` clean (default configuration): the format check fails a change
   that `swift-format format` would alter or that `swift-format lint --strict` reports, and a
   release is checked the same way. A finding that is deliberate is marked with
   `// swift-format-ignore: <Rule>` above the statement or declaration; `EndOfLineComment` can't
   be marked, so such a comment goes on the line above. The `checks` job's `swift` container MUST
   be the Swift version of the newest Xcode in use (`xcrun swift --version`), in both workflows,
   so CI formats as `xcrun swift-format` does at the desk. `CLAUDE.md`
   still says to format before pushing, so the job doesn't fail a change that could have been
   formatted first.
9. Code new on a platform MUST be guarded for the platforms that lack it, such as
   `#if !os(tvOS)`, since the tvOS build is a CI job.
10. Dependabot MAY open pull requests for `github-actions`, weekly and grouped into one. They are
    held to rules 1 and 2 like any other change.
11. `SiteCore` MUST NOT import a UI or App Intents framework or reach global state. What it needs
    from the system comes in through a parameter, and the app supplies its own; the boundaries
    check enforces it ([RFC 016](016-testing.md)).
12. A build MUST NOT have a warning. `SWIFT_TREAT_WARNINGS_AS_ERRORS` and
    `GCC_TREAT_WARNINGS_AS_ERRORS` make the app's compiler warnings errors, and `SiteKit`'s targets
    set `.treatAllWarnings(as: .error)`. The result bundle check covers what no setting reaches,
    such as the asset compiler and the build system. A warning is fixed at its cause, not
    filtered out of the check.
13. A string catalog MUST NOT keep a key that Xcode marked stale. Xcode reports one only in its
    editor, not in a build, so the strings check reads the catalogs themselves. A stale key is
    removed, or used again.

## Rationale

- **No warnings from any tool.** Only the compilers have a warnings-as-errors setting; the asset
  compiler, the build system and `xcodebuild` have none. The result bundle holds every warning
  the build reported, as Xcode's issue navigator shows them, so the check reads them as data and
  matches no text. `swift build --build-tests` makes no result bundle, and its Swift warnings are
  already errors through `SiteKit`'s settings.
- **Build all three, test one.** The tvOS and iOS builds catch API gaps and unguarded code. The
  tests are about data and logic, and one platform covers them. The package tests were tried on
  the iOS and tvOS simulators and passed, but booting a simulator and building each package for it
  took 5 to 15 minutes against seconds of tests, so they stay on macOS.
- **One runner for all three.** macOS runners are scarce, and the builds need nothing from each
  other, so one runner doing them in turn waits for one runner, not three. The steps run even after
  a failure, so one run still reports every platform.
- **Simulators and generic destinations.** They need no device or signing, so any runner can
  build them.
- **Signing off for tests only.** The test run must not need a team, which CI doesn't have.
- **Release repeats the checks.** A published release is built the way a pull request is, and the
  workflow can fail visibly on that commit.
- **Newest of a major version, with a floor.** A runner image that has a later 27.x but not the
  exact one still builds, and a runner whose Xcode is too old fails with the reason, not with a
  compile error. The floor is in one action, so both workflows share it.
- **Format and lint.** The check formats and then looks for changes, so it asks whether the code
  is what the formatter makes. `swift-format lint` also reports rules the formatter doesn't fix
  (such as `ReplaceForEachWithForLoop` and `AlwaysUseLowerCamelCase`). Those that were already in
  the code base are marked as ignored, so that lint can run in CI and a new finding fails at once,
  and each mark is a finding still to be judged.
- **Checks on Linux, in one job.** macOS runners are scarce, and none of the checks builds
  anything. swift-format is part of the Swift toolchain, so the official `swift` image has the
  same version the Xcode toolchain does, and the boundary and strings checks are shell scripts that
  need nothing the image lacks. Each check takes seconds, so one runner starting all three at
  once costs less than a runner for each, and a failure in one still shows the others' results.
- **Stale keys from the file.** Xcode marks a key stale when a build no longer finds it in the
  code, and warns about it only in the Issue Navigator, so neither the build nor the result bundle
  check sees it. The mark is saved in the catalog, which is committed, so reading the catalog
  finds it without Xcode.
- **Boundaries by search.** The model is in a package so it can be tested without the app, which
  only holds while it takes the system's services as parameters. A search of its sources is
  enough to notice a framework import or a singleton, and it runs in seconds, without a build.
- **Versions in one file, bumped at the desk.** One place for the numbers means the targets can't
  drift apart. The release is built at the desk, so the bump is a local script whose change is
  committed like any other, and the build number always moves with it.

## Open questions

- **Signed builds from CI.** Signed builds are made locally, and CI has no secrets. See [#1786](https://github.com/bolsinga/site/issues/1786).
- **Test coverage.** The tests don't run on iOS or tvOS in CI, and no test plan is used, as one test target in one environment gains nothing from it.
- **Lint.** The findings that are marked `swift-format-ignore` are each to be fixed or kept with a
  reason. See [#1742](https://github.com/bolsinga/site/issues/1742).
