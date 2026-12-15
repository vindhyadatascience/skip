# VDS build of Skip

This is Vindhya Data Science's public fork of [skiptools/skip](https://github.com/skiptools/skip).
From upstream 1.9.21 the Skip transpiler (skipstone) is the `skipstone/` folder of this
repository, and this fork is the single home of our transpiler. The standalone
[vindhyadatascience/skipstone](https://github.com/vindhyadatascience/skipstone) fork stops at
`1.9.20-vds.1`; its whole history is merged into `skipstone/` here (see the 1.9.24 port below).

Licensing: this fork, VDS patches included, is Apache-2.0 with the Runtime Library Exception,
exactly as upstream (`LICENSE.txt`). Our patches follow whatever licence upstream uses; see
"Relicensing" below. Each archive carries `LICENSE.txt` (that file, unchanged) and `SOURCE.txt`
naming the exact source commit. The release's tag in this repository is the source.

## Branches and tags

- `vds/<upstream>` (for example `vds/1.9.24`): our patches on top of the upstream release tag
  `<upstream>`, brought in by merging, so every past patch stays reviewable.
- `<upstream>-vds.N`: a release of that branch, a SemVer prerelease (never `+vds.N`: SwiftPM
  ignores build metadata). `skipstone/Sources/SkipSyntax/Version.swift` (and
  `Sources/SkipDrive/Version.swift`, kept in step as upstream's release script does) stamp
  `skipVersion` as `<upstream>-vds.N`, so `skip version` identifies a VDS build.
- `<upstream>-vds.0-rc.N`: a release candidate, published as a GitHub prerelease for the app gate.
- We move to a newer upstream tag only when we deliberately upgrade Skip. We never open
  upstream PRs or issues.
- `Package.swift`'s `binaryTarget` points at this repository's own release assets. The commit
  that does so comes after the release's source commit, because the checksum is only known
  once the archive is built.

## Toolchain

| Item | 1.9.12-vds.* to 1.9.20-vds.1 | 1.9.24-vds.1 |
| --- | --- | --- |
| Host | macOS 27.0.1, Apple silicon | macOS 27.2.1 (26B131), Apple silicon |
| Xcode | 27.1 (27A9275) | 27.2 (27B52), `/Applications/Xcode.app` |
| Swift | Apple Swift 6.4 (swiftlang-6.4.0.34.1) | Apple Swift 6.4.2 (swiftlang-6.4.2.1.9) |
| zip | Info-ZIP 3.0 (Apple build) | Info-ZIP 3.0 (Apple build) |

`skipstone/Package.resolved` is committed (upstream ignores it), so the dependency versions
are fixed: swift-syntax 602.0.0, swift-argument-parser 1.8.2, swift-tools-support-core 0.8.0,
universal 5.3.0, ELFKit 0.2.1. They still satisfy upstream 1.9.24's manifest. There is no
`skip` submodule any more: `skipstone/Sources/SkipDriveExternal` is a symlink to this
repository's `Sources/SkipDrive`.

## Build the macOS binary

```bash
git clone https://github.com/vindhyadatascience/skip.git
cd skip
git checkout 1.9.24-vds.1            # or the vds tag you want
cd skipstone
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
swift package resolve                # must not change Package.resolved
git diff --exit-code Package.resolved
swift package clean                  # a stale build keeps old canImport(SkipDriveExternal) results
SKIP_VERSION=1.9.24-vds.1 bash scripts/build_macos_plugin.sh   # must match the committed stamp
shasum -a 256 .build/artifactbundle-macos/skip-macos.zip
```

The output is `skipstone/.build/artifactbundle-macos/skip-macos.zip`: a universal
(arm64 + x86_64) SwiftPM artifact bundle with upstream's layout and `info.json`, plus
`LICENSE.txt` and `SOURCE.txt`. The script refuses a dirty checkout or a
`SKIP_VERSION` that differs from the stamp, and `scripts/vds_linux_artifact.py verify-macos`
checks the finished archive. `skip version` prints `Skip version <tag>`.

The zip is **not byte-identical** from one build to the next: the binary embeds build paths
and the zip stores timestamps. Whoever publishes a binary records its SHA-256 in
`Package.swift`'s `binaryTarget` checksum, and every machine then downloads that one file.

## Build the Linux binary

`skipstone/scripts/build_linux_plugin.sh` cross-compiles static musl binaries with the Swift
static Linux SDK, exactly as upstream's release workflow does on macOS (it installs a
swift.org toolchain and the matching static SDK with swiftly). Pass `--arch aarch64` and/or
`--arch x86_64`. The `vds-linux-build.yml` workflow builds and tests each architecture natively
on GitHub runners and combines the two receipts; a local single-architecture build must be
labeled with the architecture it contains.

# History from vindhyadatascience/skipstone

The sections below were written in the standalone skipstone fork; paths in them are relative
to that repository's root, which is now `skipstone/`.

## Check a build against stock Skip

In a scratch clone of the app, run FoxKit's `swift build` and
`swift test --filter XCSkipTests` once with stock Skip and once with this binary,
then compare the generated trees under `FoxKit/.build/plugins/outputs`. To point
the app at a local binary, use a copy of skiptools/skip at the matching tag whose
macOS `binaryTarget` is changed to `.binaryTarget(name: "skip", path: "<path to skip-macos.zip>")`,
and attach it with `swift package edit skip --path <that copy>`. Remove the
`.build/plugins/outputs` tree before each run.

1.9.12-vds.0 result (2026-10-18, RNABrowser `origin/feat/foxkit-lift` at d65e859e): both
runs built, and both passed `XCSkipTests` (623 JUnit suites, 5068 tests, 0 failures).
The generated trees (2833 files and symlinks, 1400 `.kt` files across FoxCore,
FoxCoreTests, FoxTestSupport, SkipLib, SkipFoundation and SkipUnit, Gradle `.build` and
`.gradle` state left out) were identical: the manifest SHA-256 was
`0d4d28918015688983300fff2b1d091236e1500d210eeb3314be659008d50ca2` for both. The binary
used was confirmed by hash in `.build/artifacts`. Self-built `skip-macos.zip` SHA-256:
`ed58dae8c32c85c6bb8d39d405cd202cb9343694bb1c6a771357a82a4d330862` (attached to the
GitHub release `1.9.12-vds.0`).

1.9.12-vds.1 result (2026-10-19, same app commit d65e859e, same toolchain): build and
`XCSkipTests` passed (623 suites, 5068 tests, 0 failures). Of the 2833 generated files and
symlinks, after mapping the scratch worktree path back to the stock run's path, exactly six
differ: the per-module `.<Module>.sourcehash` markers (FoxCore, FoxCoreTests, FoxTestSupport,
SkipFoundation, SkipLib, SkipUnit), whose only change is `"skipstone":"1.9.12-vds.1"` in place of
`"skipstone":"1.9.12"`. With that string swapped back each hashes to the stock value. All 1400
`.kt` files and every other file are identical. `skip-macos.zip` SHA-256:
`4ef539f28223dee2f1e783e114c8d536c9be748fabb3c92a7d94efe7425b099e` (public release `1.9.12-vds.1`).

1.9.16-vds.1 result (2026-10-19, RNABrowser `qa/skip-1916-upgrade` tree at 2b131ef7, which is
`qa/fiea-20-skipstone` merged with `feat/foxkit-lift`; same toolchain): FoxKit
`swift build --build-tests` ran once with the stock 1.9.16 `skip-macos.zip`
(`080c808d6c3b7d0fb64e0ae7c979867e7328bcbe445247cf92f741aed93e5bfe`) and once with this build,
in the same checkout. Of the 2873 generated files and symlinks (1420 `.kt` files), exactly six
differ: the six `.<Module>.sourcehash` markers, whose only change is
`"skipstone":"1.9.16-vds.1"` in place of `"skipstone":"1.9.16"`. With that string swapped back each
hashes to the stock value. The binary each run used was confirmed by hash in `.build/artifacts`
(stock `3b0a4caf…`, ours `8e969f80…`). `skip-macos.zip` SHA-256:
`f37161ffeb236e2fcf9f8fdce8ff15c0081d887d3bbf154cad252ed3de0bfcb5` (public release `1.9.16-vds.1`).


## 1.9.19 VDS port

The 1.9.19 port uses upstream source `dafe21778f0cc4c9d07cae29939a137d47981d01`.
It retains the accepted build recipe and dependency lock, and stamps the binary as
`1.9.19-vds.1`. The pending 1.9.17 rebase contains only earlier versions of those
build records; its history is included without replacing the newer source.
Upstream's Skip submodule remains pinned to `a71b1480`.

Use upstream's `scripts/build_macos_plugin.sh` (including its clean release build
and submodule checks). Verify the exact archive against stock 1.9.19 using the
hardened `skip-fork-sync` controller at `8e2676c1ad25b3e423574be14c078423b64d0269`.
Only the top-level compiler version in valid generated `.sourcehash` markers may
be normalized; Kotlin and other generated bytes must match exactly. Preserve the
built source SHA and archive checksum separately from prebuilt recheck output.
Before publication, exercise the same archive through a local wrapper binary target.
Publish those verified bytes, then update the wrapper revision, CLI, CI and tap
checksums together. Runtime/package verification evidence accompanies the release.


## 1.9.19-vds.2 compiler repairs

This release intentionally changes Kotlin output. It retains the 1.9.19 upstream
base and pinned Skip submodule, and adds tested Swift language and interoperability
repairs: explicit closure signatures, contextual literals and type erasure,
constructor metadata and access, nested generic captures, property-wrapper
memberwise initialization, and explicit testing metadata with Kotlin friendship.

Stored collection mutation and scalar-read accessors are advertised by separate
producer metadata capabilities. Old producers keep the copying path. The scalar
read path returns only `count` or `isEmpty`; ordinary copies, observers, escaped
values and unsupported receivers preserve their existing value semantics.
Immutable View body evaluation likewise requires the matching public SDK
capability and proven immutable inputs. Unknown or mutable inputs retain the
existing evaluation path.

Validate changed behavior with the native compiler tests, actual generated Kotlin
compiled and executed against the matching runtime, and compiled defect controls
that restore the exact source and rerun the positive. Do not normalize generated
Kotlin to make an old/new comparison pass. The historical identical-output checks
above describe their original unpatched producers only.

For macOS, use the build command above with `SKIP_VERSION=1.9.19-vds.2`. For Linux,
use Swift 6.4.0 with its matching static Linux SDK; build and exercise both
`aarch64` and `x86_64` variants. `.github/workflows/vds-linux-build.yml` records the
native build/test procedure without publishing a release. The packaging verifier
`scripts/vds_linux_artifact.py` rejects mismatched source, version, architecture,
submodules, locks and receipts before combining native artifacts. Cross-built
artifacts must be labeled as cross-built and executed with their recorded runner;
they must not be represented as a native test run on that architecture.

Publish source and exact archive checksums together, then update the SwiftPM
wrapper, CLI, CI and tap pins as one graph. Recheck that graph without local
package edits or a compiler override before application integration.

Every macOS and Linux artifact bundle contains the unchanged `LICENSE.txt`
(AGPL-3.0-only) and a deterministic `SOURCE.txt`: the embedded compiler version,
full source commit, public corresponding-source URL and upstream repository.
These files sit beside `info.json`; executable and launcher paths are unchanged.
Both builders require `SKIP_VERSION` to match a clean, committed checkout and
its pinned submodules. They capture that actual commit before building and check
it again when stamping the bundle. Commit the complete candidate first; never
substitute a future commit or stamp an uncommitted worktree as a release source.

The native CI receipt and combined Linux archive retain and verify both files.
Verification requires the exact license bytes and canonical source record for
the reviewed version/commit, rejects missing, duplicate, symlinked and unexpected
archive entries, and preserves metadata as ordinary readable files. Recomputed
archive checksums do not make changed license or source identities acceptable.
The local exported-source Linux procedure derives the same record from its
verified clean-commit snapshot receipt because that snapshot contains no `.git`.
Prepare new receipts and archive checksums after this packaging change; older
bundles without this metadata are deliberately rejected.

## 1.9.19-vds.3 repairs (RNABrowser-fiea.28, .30)

Gated against GeneFox's two JVM suites (FoxCoreTests 5451, LocusTests 2902) and a
whole-app differential transpilation against 1.9.16-vds.1; 1.9.19-vds.2 had not been.

- Memberwise initializers follow Swift 6.4 access: a private/fileprivate defaulted
  property adds an initializer that omits it; private wrapped defaulted properties
  are omitted entirely.
- An unmatched constructor of another module's concrete type yields that type
  (no invented signature); an explicitly specialized `T<X>(...)` keeps `T<X>`.
- Literal parameter context is formal-first again; nested `[[], []]` takes its
  builtin element expectation; `a...b` matches `ClosedRange<Bound>` parameters.
- Optional function typealiases keep `.typealiased(alias, .optional(fn))`.
- Private stored properties get private scoped-modify accessors; memberwise Kotlin
  constructors start from public again, as upstream.
- AnyHashable boxing is off (`KotlinStandardLibraryParity.boxesAnyHashable`): the
  runtime keeps `typealias AnyHashable = Hashable`, because runtime collections hold
  raw keys. Its tests skip while it is off.
- Swift Testing `Comment(...)` messages are passed as their text.

Tags are now SemVer prereleases (`1.9.19-vds.3` here, and `<version>-vds.N` on the
runtime forks): SwiftPM ignores `+build` metadata, so `+vds.N` tags were not distinct
versions to it. Consumers pin every fork by exact revision.

## 1.9.19-vds.4 (RNABrowser-fiea.28)

- Explicitly typed closures emitted as Kotlin lambdas (an `@MainActor`/async closure
  parameter cannot take an anonymous function) wrote their parameter types in Swift
  spelling (`l@{ _: Bool -> ...`); they now use the Kotlin spelling (`Boolean`, `Long`,
  `Array<...>`, ...). Found by GeneFox's Mac Pro gate (DestinationClaimTests).

## 1.9.19-vds.5 (RNABrowser-fiea.28)

- The async/await actor-match warning fires only for the awaited expression itself
  (the target's primary spine: left operand, member base, callee), not for argument
  constructors or right-hand operands nested in it. Those inherited `isInAwait` and
  warned spuriously while the awaited call matched and the Kotlin was unchanged.
- The "unable to match this API call ... View" warning now names the call's argument
  labels. Its usual cause is an argument list out of declaration order, which drops
  `.Compose(composectx)` and makes the View vanish on Android.
- Diagnostics only: generated Kotlin is unchanged from vds.4.

## 1.9.19-vds.6 (RNABrowser-fz7x)

- `Task {}` inherits `@MainActor` isolation from its enclosing context, as Swift does:
  a Task constructed in a `@MainActor` type or member (including a SwiftUI View's
  `body`) now launches on Main. `nonisolated` members, `Task.detached`, and ordinary or
  unrelated contexts are unchanged. Generated Kotlin changes for MainActor-enclosed Tasks.
- Fork-wide tag scheme: every fork (skipstone, skip, skip-lib, skip-foundation, skip-ui)
  now tags releases `<upstream>-vds.N`, never `+vds.N` (SwiftPM ignores build metadata).

## 1.9.19-vds.7 (RNABrowser-ptt6)

- `Task {}` inherits the enclosing actor through more of the contexts Swift recognises:
  local assignments and bindings (inheritance continues past them), constructors and
  computed members, and callback closures. Stored-property initializers do not inherit
  the property's actor, while isolated `willSet`/`didSet` observers do, matching the
  Swift compiler. `Task.detached`, explicit-actor callbacks, Sendable boundaries and
  `nonisolated` code are unchanged. Generated Kotlin changes for the newly covered Tasks.

## 1.9.19-vds.8 (RNABrowser-vds.8)

- Synchronous `@MainActor` callbacks stay plain calls inside `@Sendable` async closures
  (stored closure properties included), instead of being suspended; matches Swift.
- Generated Gradle files build without Kotlin warnings: `JvmTarget.fromTarget` takes the
  version string directly, and plugin tasks use `tasks.register(...)` instead of the deprecated
  `task(...)`.

## 1.9.19-vds.9 (RNABrowser-vo64)

- A Swift `continue` inside a `switch` case continues the enclosing loop. A switch whose cases
  contain `break` becomes a Kotlin `when` inside a one-pass loop; an unlabeled `continue` there
  only left that wrapper and ran the rest of the enclosing loop body. The enclosing loop now
  labels itself `skipcontinue@` (or keeps its Swift label) and those continues name it.
  Generated Kotlin changes only for loops holding such a continue.

## 1.9.20-vds.1 (RNABrowser-bha1)

- Upstream skipstone 1.9.20 merged (not rebased) into the VDS line; no new fork patches. Adds the
  upstream stale-output canonical-path fix. Generated Kotlin from the fork patches is unchanged.

# 1.9.24-vds.1: port into the skip repository (RNABrowser-58ug)

Upstream folded skipstone into skiptools/skip at 1.9.21 (`782cf4f3` "Merge skipstone history
into the skipstone/ sub-folder", `970a4daf` "Build the skip tool from the skipstone/
sub-folder"). Upstream rewrote skipstone's history under the `skipstone/` prefix and without
the old `skip` submodule. Rewriting our skipstone fork the same way
(`git filter-repo --invert-paths --path .gitmodules --path skip --to-subdirectory-filter skipstone`)
reproduces upstream's commits exactly: upstream skipstone 1.9.20 (`aeaecbd4`) becomes
upstream skip's `d0352e72`, so every VDS commit lands on upstream's own history and keeps
its message, author and diff.

`vds/1.9.24` starts at upstream tag `1.9.24` (`e668a11c`) and merges, in order:

1. `origin/vds/1.9.20` of this repository (the 1.9.16 to 1.9.20 wrapper pin history and the
   README section). `Package.swift` conflicted and took upstream 1.9.24; it is re-pinned to
   our own release at the end of the branch.
2. The rewritten `1.9.20-vds.1` of vindhyadatascience/skipstone (36 commits, 3 of them
   merges). Two conflicts: `skipstone/Sources/SkipSyntax/Version.swift` took upstream
   `1.9.24` (the VDS stamp is its own commit), and `vds-linux-build.yml`, which git moved to
   `.github/workflows/` because upstream moved skipstone's workflows there.

## Carried patches (all of them)

Every VDS patch is carried; none is dropped. Upstream 1.9.21 to 1.9.24 changed no file our
patches touch except for the removed license headers, `testArgumentsProviderName` (#765,
parameterized Swift Testing) and `SkipstoneCommand.swift` package-root and symlink
enumeration fixes; each of those merged without overlap. #768 and #769 change only the
bridging visitors (`KotlinBridgeToKotlinVisitor`, `KotlinBridgeToSwiftVisitor`,
`KotlinBridgeTransformer`), which no VDS patch touches, and #771 changes only
`ExportCommand.swift`. Upstream PR #760 (open) would make the same `tasks.register` change as
our `6de1185b`.

| Commit | Patch | Why |
| --- | --- | --- |
| `c7c3c876`, `824fb4d1` | Build recipe and pinned `Package.resolved` | reproducible builds |
| `09537a37` | Stamp `skipVersion` | `skip version` identifies a VDS build |
| `64e4af0f`, `0f500fbc` | VDS-BUILD.md 1.9.16 record | provenance |
| `dcd8cafc` | Swift value semantics and view construction | GeneFox correctness on Android (1.9.19-vds.2) |
| `38649f17` | Generic cast value copies; compiler source provenance (`SOURCE.txt`, licence in bundle) | correctness; AGPL source offer |
| `8601b53d` | Swift 6.4 memberwise initializer access | Kotlin matched Swift access |
| `dce9e8f3` | Unmatched dependency constructor typed as its type | wrong inferred types |
| `5ac3b787` | Explicit constructor specialization keeps its type | same |
| `13c84237` | Literal context, optional aliases, private modify accessors | vds.2 regressions |
| `55f99cf0` | Nested empty literals; Swift Testing comments as text | same |
| `543b205d` | AnyHashable boxing off | SkipLib keeps `AnyHashable` a typealias |
| `c96c4e36` | `a...b` matches `ClosedRange` parameters | overload resolution |
| `0a5fcdf9` | Memberwise Kotlin constructors public, as upstream | access regression |
| `3af7a86a` | Record vds.3 | provenance |
| `904ff0fe` | Lambda parameter types in Kotlin spelling | Kotlin compile failure |
| `370101e5`, `7ea693aa`, `e8aaeee1`, `299c26e0` | Actor-match warning only for the awaited expression | spurious warnings (warning gate) |
| `57d3df63` | Stamp vds.5 | provenance |
| `5b16c131` | `Task {}` inherits `@MainActor` | Swift isolation semantics |
| `b63cba11` | Stamp vds.6 | provenance |
| `e6eb6274`, `cf42be10` | Task actor context through assignments, callbacks; stored initializers vs observers | same |
| `a86c471f` | Stamp vds.7 | provenance |
| `a8765607` | Sync MainActor callbacks stay plain in Sendable async closures | Swift semantics |
| `6de1185b` | Generated Gradle files without Kotlin warnings | zero-warning policy |
| `280e7456` | Stamp vds.8 | provenance |
| `d167fb51` | `continue` inside a switch's break loop continues the enclosing loop | wrong control flow on Android |
| `ddc65189`, `6abcb5fe` | Stamp vds.9; record 1.9.20-vds.1 | provenance |

## Dropped patches

None.

## Port changes

- The packaging verifier (`skipstone/scripts/vds_linux_artifact.py`) expects `skipstone/` inside
  this repository, names this repository in `SOURCE.txt` (`Corresponding source:
  .../tree/<commit>/skipstone`). The native Linux workflow runs in `source/skipstone`.
- rc.1 still shipped the VDS patches as AGPL-3.0-only (AGPL `LICENSE.txt` plus upstream's
  licence as `LICENSE-APACHE.txt`); rc.2 is Apache-2.0 only (see "Relicensing").

## 1.9.24-vds.0-rc.1 build and checks (2026-12-06)

Source `1501a9fadc94ae1930beee64d226899a022df0cf` (skipVersion `1.9.24-vds.1`), published as the
GitHub prerelease `1.9.24-vds.0-rc.1`; the next commit points `Package.swift` at it.

| Archive | SHA-256 | Built |
| --- | --- | --- |
| `skip-macos.zip` | `63fde680c59b45be68c50b4a34a5505cad0e54a8c4bc2e1a8e78ced6be7e0cd7` | universal arm64 + x86_64; Xcode 27.2, Swift 6.4.2; `build_macos_plugin.sh` after `swift package clean` |
| `skip-linux.zip` | `63c7ae51b5bfa0f54d08eebbeaf06ddeed4a65229b6ae45ee4c2842239bf4641` | static musl aarch64 + x86_64; `swift:6.4-noble` arm64 container (Swift 6.4.2), static SDK `swift-6.4.2-RELEASE_static-linux-0.1.0` (archive SHA-256 `3786b179…4dc5a`), `USE_SWIFTLY=0 build_linux_plugin.sh --arch aarch64 --arch x86_64` |

The x86_64 Linux binary is cross-built; it was only run (`skip version`) under OrbStack's amd64
emulation. The aarch64 binary ran natively in the container. Both archives pass
`vds_linux_artifact.py verify-macos` / `verify-linux`, and `Package.resolved` did not change.

- Compiler suite, macOS, `swift test --force-resolved-versions` in `skipstone/`:
  SkipSyntaxTests 1047 tests, 30 skipped, 0 failures; SkipBuildTests 65, 0 failures;
  SkipRunnerTests 2, 0 failures. Packaging tests: 21, OK.
- skip-lib `1.4.4-vds.7` (`c82bed0d`) end to end, once with the 1.9.20-vds.1 tool and once with
  the downloaded `skip-macos.zip` from this prerelease (`swift package edit skip` onto this
  repository at `2e3f8365` and at the re-pinned commit; skip-unit resolved upstream 1.8.2 in both):
  `swift build` passed; `swift test` passed with XCTest 8 tests (XCSkipTests included, 245 JUnit
  tests passed on the JVM) and Swift Testing 229 tests in 31 suites, identically for both tools.
  All 79 generated `.kt` files (SkipLib, SkipLibTests, SkipUnit) are byte-identical between the two
  runs; `.skipcode.json` matches after swapping the checkout path, and only path-bearing
  `.sourcemap`/`.sourcehash` files differ.

## Miscompile fix after rc.1 (RNABrowser-58ug)

Upstream skip-foundation 1.5.0's Skip-only `httpURLResponse(from:with:)` returns
`HTTPURLResponse(url:statusCode:httpVersion:headerFields:)` (a failable init) from a function
returning `HTTPURLResponse`. rc.1 emitted `(try { HTTPURLResponse(...) } catch (_: NullReturnException)
{ null })` there, and Kotlin rejected it ("Return type mismatch: expected 'HTTPURLResponse', actual
'HTTPURLResponse?'", `URLSessionTask.kt:869`); stock 1.9.24 emits the plain constructor.

Root cause, bisected with the real sources against SkipLib's exported symbols: `dcd8cafc` ("Fix Swift
value semantics and view construction in the VDS compiler"). Upstream typed the `headerDictionary`
argument, `Dictionary(response.headers.toMap(), nocopy: true)` (a Kotlin-only initializer), as
`[Key: Value]`, which did not match `[String: String]?`, so the call went unmatched and took the
expected type `HTTPURLResponse`. After `dcd8cafc` the argument is untyped, the failable init matches,
and the call is typed `HTTPURLResponse?`. Upstream compiled the code only because it failed to match.

Fix `44bd7cdb`: a constructor call typed `T?` where the context requires exactly the non-optional
`T` is typed `T` and emitted as the plain constructor, like `T(...)!` (the Kotlin constructor throws
on failure). Contexts that accept `T?` keep mapping failure to null. Regression test:
`FailableInitializerReturnTests` (the two positive cases fail before, pass after; the optional-context
control passes on both).

## Relicensing (2026-12-06)

VDS patches relicensed from AGPL-3.0-only to Apache-2.0 WITH the Runtime Library Exception,
matching upstream from 1.9.21, by the copyright holder's decision on 2026-12-06. The AGPL file
headers our commits added are removed (upstream files carry none), `skipstone/LICENSE-VDS-AGPL.txt`
is deleted, and archives ship only upstream's `LICENSE.txt` (with its Runtime Library Exception)
plus `SOURCE.txt`. The history sections above describe the licence in force when they were written.

## 1.9.24-vds.0-rc.2 build and checks (2026-12-06)

Built from `9229783dadce401c946543f0d90cea716392b8bb` (miscompile fix 44bd7cdb + Apache-2.0 relicensing),
Xcode 27.2 (27B52) / Swift 6.4.2. GitHub prerelease `1.9.24-vds.0-rc.2`; `Package.swift` points at it.

| Asset | SHA-256 |
|---|---|
| `skip-macos.zip` (universal arm64 + x86_64) | `c250fc7b3557106ac010155c5985ba665c84fe7b8eb57ee25f5a49a951cd8ce8` |
| `skip-linux.zip` (aarch64 + cross-built x86_64, static musl) | `c70940293f78d966a2b14e05ed892b5dd0e2e4da8425aaf6eae0294563b4edcd` |

Checks:
- `vds_linux_artifact.py verify-macos` and `verify-linux --arches aarch64,x86_64` (source 9229783d, version 1.9.24-vds.1): both pass.
- Transpiler suite on 9229783d: SkipSyntaxTests 1050 executed, 30 skipped, 0 failures; SkipRunnerTests 2/0; SkipBuildTests 65/0.
- skip-lib 1.4.4-vds.7 with this tool: build OK, 8 XCTest + 229 Swift Testing passed; all 77 generated SkipLib `.kt` files byte-identical to the 1.9.20-vds.1 tool's output.
- skip-foundation fork `vds/1.5.0` (78815f9) with fork skip-lib `vds/1.4.5`: Gradle BUILD SUCCESSFUL, tests exit 0.
- Upstream skip-foundation 1.5.0 with upstream skip-lib does not compile with this tool (`swiftEquatable` unresolved): expected, since the VDS transpiler targets the VDS skip-lib runtime. Use the forks together.

## 1.9.24-vds.1 release (2026-12-07)

GitHub release `1.9.24-vds.1` (prerelease until the GeneFox gate) holds the same two archives and checksums as rc.2; `Package.swift` points at it.

## 1.9.24-vds.2 release (2026-12-13)

Built from `4ba520648769d1fae2bf11f99788b866128a4fe7` (`RNABrowser-nxx3.81`: emit test-only target dependencies as `testImplementation` / `androidTestImplementation` instead of `api()`).

| Asset | SHA-256 |
|---|---|
| `skip-macos.zip` (universal arm64 + x86_64) | `c2320f5d1bad0a8621ce1c1213b92a0c2ac69fde53c0e76a1212cbf37a9a74d0` |
| `skip-linux.zip` (aarch64 + cross-built x86_64, static musl) | `b12c46583cbe6e57b7c727bea0c8ee1c5f4e0124122fef8bdcf68cf4871185cd` |

Checks: `SkipBuildTests` 67/67 PASS (including `TestModuleDependencyTests`), `vds_linux_artifact.py verify-macos` and `verify-linux --arches aarch64,x86_64` PASS.

## 1.9.24-vds.3 release (2026-12-14)

Built from `2b3a30be30f773967ef122c282ab1ff6861a0acd` (`RNABrowser-maes` Phase 2b: emit `@androidx.annotation.Keep` on companion objects only for reflective/bridged types and protocol companions, letting R8 shrink, inline, and obfuscate ordinary companions).

| Asset | SHA-256 |
|---|---|
| `skip-macos.zip` (universal arm64 + x86_64) | `84e6435c3041f537dac9fed5a9f1d58d348f8dc2c01ceaaa51e3d3148dbf276f` |
| `skip-linux.zip` (aarch64 + cross-built x86_64, static musl) | `6c856ba40776f0c48083ab58b77cdfb02d23aec1db1caf66999bc01ccb3690a0` |

Checks: `SkipSyntaxTests` 1,052/1,052 PASS (including `KeepAnnotationNarrowingTests`), `SkipBuildTests` 67/67 PASS, `vds_linux_artifact.py verify-macos` and `verify-linux --arches aarch64,x86_64` PASS.

# 1.9.26-vds.1: upstream 1.9.26 (RNABrowser-58ug round 2)

`vds/1.9.26` starts at `vds/1.9.24` @ `4b230c1d` (1.9.24-vds.3) and merges upstream tag
`1.9.26` (`b100e372`; 1.9.25 `d6c408c5` is its ancestor). Upstream 1.9.25 and 1.9.26 add
`@MainActor` bridging fixes (#783), scoped Android SwiftUI compatibility imports (#784),
compileSdk minor levels (#778, #804), calls through named or typealiased function-typed values
(#793), and a warning when a sync main-actor function converts to an async type (#794).

## Carried patches

Every VDS patch of 1.9.24-vds.3 is carried (the table in the 1.9.24 port above, plus
`44bd7cdb` failable init as plain constructor, `9229783d` Apache-2.0 relicensing, `4ba52064`
test-only dependencies as `testImplementation` (vds.2), and `2b3a30be` narrowed
`@androidx.annotation.Keep` (vds.3)). None is dropped: upstream 1.9.25/1.9.26 cover none of them.

## Conflicts

- `skipstone/Sources/SkipSyntax/CodebaseInfo.swift`: upstream (#793) now accepts a `"_"` label
  for function-type parameters; VDS passes `isSingleGraphemeLiteral` to `compatibilityScore`.
  Both kept.
- `skipstone/Sources/SkipSyntax/TypeInferenceContext.swift`: upstream (#793) looks a local
  function up through `asTypealiased(nil)` and builds the `APIMatch` itself; VDS (`dcd8cafc`)
  uses `codebaseInfo.callableMatch(of:...)`. Kept upstream's lookup and the VDS body.
- `Version.swift` (both): took upstream 1.9.26 in the merge; the stamp is its own commit.
- `Package.swift`: kept the 1.9.24-vds.3 pin in the merge; re-pinned after the release.

## PR #2 (`rebase/1.9.25`)

Superseded. It is a bot cherry-pick of `vds/1.9.24` onto 1.9.25 with 23 of 51 patches not
applied (among them `dcd8cafc`, `38649f17`, `8601b53d`, `13c84237`, `55f99cf0`, `543b205d`,
`0a5fcdf9`, `904ff0fe`, `9229783d`), and it predates vds.2/vds.3: against `vds/1.9.24` it deletes
2365 lines of VDS compiler source (e.g. `KotlinStandardLibraryParity.swift`,
`KotlinCollectionModifyTransformer.swift`). None of its resolutions were needed here.

## 1.9.26-vds.0-rc.1 build and checks (2026-12-14)

Built from `539ff14655053b0cca29423f7233e834c6f95e22` (skipVersion `1.9.26-vds.1`), Xcode 27.2 /
Swift 6.4.2, published as the GitHub prerelease `1.9.26-vds.0-rc.1`; this commit points
`Package.swift` at it.

| Asset | SHA-256 | Built |
| --- | --- | --- |
| `skip-macos.zip` | `0fcc88c3afd92d21b608f1431fdcf50554f997d8afcbb5374fe7adab1fc1dfee` | universal arm64 + x86_64; `swift package clean` then `build_macos_plugin.sh` |
| `skip-linux.zip` | `6be9ce274eb51c63419be016d754629dd76ecbf53ba1ff662c39bf412618d423` | static musl aarch64 + cross-built x86_64; `swift:6.4.2-noble` arm64 container, static SDK `swift-6.4.2-RELEASE_static-linux-0.1.0`, `USE_SWIFTLY=0 build_linux_plugin.sh --arch aarch64 --arch x86_64` |

`Package.resolved` did not change. aarch64 ran `skip version` natively in the container; x86_64
only under amd64 emulation. The downloaded assets pass `vds_linux_artifact.py verify-macos` and
`verify-linux --arches aarch64,x86_64`.

- Transpiler suite (`swift test --force-resolved-versions` in `skipstone/`): SkipSyntaxTests 1070
  executed, 30 skipped, 0 failures; SkipBuildTests 71, 0 failures; SkipRunnerTests 2, 0 failures.
- skip-lib `1.4.5-vds.3` (`216ece5`), once with the 1.9.24-vds.3 release and once with this
  `skip-macos.zip` (`swift package edit skip`; skip-unit resolved upstream in both): build passed;
  `swift test` passed identically (XCTest 8, JVM via XCSkipTests; Swift Testing 251 tests in 31
  suites). All 80 generated `.kt` files (43 SkipLib, 35 SkipLibTests, 2 SkipUnit), compared by
  relative path, are byte-identical between the two tools.
- skip-foundation `1.5.0-vds.1` (`d7c6510`) with that skip-lib and this tool: build passed;
  `swift test` exit 0, XCTest 1374 executed, 14 skipped, 0 failures; JUnit 75 suites, 1077 tests,
  0 failed (483 skipped).

## 1.9.26-vds.1 release (2026-12-15)

GitHub release `1.9.26-vds.1` (prerelease until the GeneFox gate) holds the same two archives and checksums as rc.1; `Package.swift` points at it.
