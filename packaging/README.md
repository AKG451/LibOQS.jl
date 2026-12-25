# Binary packaging

## Current repository-owned release binaries

The primary release path uses a manual GitHub Actions workflow in this repository:
`.github/workflows/native-binaries.yml`. It builds liboqs 0.17.0 and the shim on
Linux x86_64, macOS x86_64/arm64, and Windows x86_64, runs the native and Julia
tests, then uploads a tarball and metadata file for each platform as workflow
artifacts. The workflow has read-only repository permissions. It does not publish
a GitHub Release, create a tag, or push anything.

Each tarball contains one shared `liboqsjulia` binary with static liboqs code,
the project license, and liboqs's root and bundled component license files.
Linux binaries built on Ubuntu 22.04 require a compatible glibc (2.35 or newer).
The default liboqs build excludes opt-in stateful signing; the wrapper still
supports stateful algorithms when built against a liboqs configuration that
enables them.

The `native-v0.1.0` release and its eight assets are published. To reproduce or
update that release:

1. Push the reviewed workflow, dispatch **Native binaries for liboqs 0.17.0**,
   and require all four matrix jobs to pass. Download and unpack all four
   workflow artifacts into one directory. Each contains a `.tar.gz` and its
   `.tar.gz.toml` metadata file.
2. Review the binaries, metadata, and licenses. Create a GitHub Release in
   `AKG451/LibOQS.jl` with tag `native-v0.1.0`, use
   [the prepared release notes](native-v0.1.0-release-notes.md), and upload the
   four `.tar.gz` files and four `.tar.gz.toml` files as release assets. The
   tag is separate from the Julia package version tag so that package sources
   can refer to already-published binaries.
3. Generate the platform manifest with
   `julia --project=. scripts/generate-artifacts.jl /path/to/downloads native-v0.1.0`.
   The script checks each tarball's SHA256 before writing `Artifacts.toml`.
   Review the generated URLs and hashes and commit it. `Pkg.instantiate()` then
   downloads the platform's artifact, and `using LibOQS` loads its shim.
4. Verify a clean checkout with no compiler or CMake, then test Julia 1.10 and
   a current Julia release on every claimed platform. The package manifest
   replaces the former `liboqs_jll` build dependency; keep
   `LIBOQS_JULIA_LIBRARY` for source-build tests. Tag the Julia package only
   after the artifact-backed CI passes.

The workflow artifacts expire, but the release assets remain at their GitHub
Release URLs. Keep the native release and its assets available for as long as
any published package version points to them.

## JLL distribution for General registration

`yggdrasil/liboqs-0.17/build_tarballs.jl` updated Yggdrasil's existing `L/liboqs` recipe to the final liboqs 0.17.0 tag. [Yggdrasil PR #16247](https://github.com/JuliaPackaging/Yggdrasil/pull/16247) merged on December 24, 2026, and `liboqs_jll` 0.17.0+0 is published for all 18 standard BinaryBuilder platforms.

`yggdrasil/build_tarballs.jl` builds the checked C shim as a separate BinaryBuilder product linked to `liboqs_jll` 0.17.0. The recipe uses the same native sources and CMake file as the Julia package. Its output artifact contains `liboqsjulia` and the project license; `liboqs` remains an external JLL dependency. The shim recipe is pinned to source commit `901a6fa` (shim ABI 8), which is already available on GitHub.

The earlier local x86_64 Linux shim recipe build for ABI 8 passed BinaryBuilder's dependency audit, and the resulting library passed the Julia test suite and native RNG callback check with `liboqs_jll` 0.16.0 loaded. A host build of the shim linked to shared liboqs 0.17.0 also passed the native and Julia suites. `packaging/build_tarballs.jl` remains pinned to 0.16.0 to reproduce the earlier BinaryBuilder proof. The 0.17.0 Yggdrasil recipe passed CI builds and audits on all 18 target platforms.

The [General registration review](https://github.com/JuliaRegistries/General/pull/182011) asks for the published shim JLL before registering LibOQS.jl. The remaining steps are:

1. Complete the [shim recipe PR](https://github.com/JuliaPackaging/Yggdrasil/pull/16268). Confirm the generated `liboqs_shim_jll` loads its `liboqs_jll` dependency before the shim.
2. Once `liboqs_shim_jll` is registered, depend on it in `Project.toml` and load its library product in `src/LibOQS.jl`. Use the JLL's `liboqsjulia_path` preference for local library overrides instead of `LIBOQS_JULIA_LIBRARY`.
3. Test a fresh `Pkg.add` installation without CMake or a compiler, run the package suite on every claimed platform, then retrigger Registrator on the JLL-backed commit.

After General registers the package, the TagBot workflow creates the Julia package tag and GitHub Release. Repository **Settings → Actions → General → Workflow permissions** must allow read and write access for its `GITHUB_TOKEN`. This package release is separate from the existing `native-v0.1.0` binary release.

The native binary workflow ran native and Julia tests on macOS Intel and Apple Silicon and Windows x86_64 in addition to Linux x86_64.
