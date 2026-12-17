# Binary packaging

## Repository-owned release binaries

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

To publish a native binary release:

1. Push the reviewed workflow, dispatch **Native binaries for liboqs 0.17.0**,
   and require all four matrix jobs to pass. Download and unpack all four
   workflow artifacts into one directory. Each contains a `.tar.gz` and its
   `.tar.gz.toml` metadata file.
2. Review the binaries, metadata, and licenses. Create a GitHub Release in
   `AKG451/liboqs-julia` with tag `native-v0.1.0`, and upload the four `.tar.gz`
   files as release assets. The tag is separate from the Julia package version
   tag so that package sources can refer to already-published binaries.
3. Generate the platform manifest with
   `julia --project=. scripts/generate-artifacts.jl /path/to/downloads native-v0.1.0`.
   The script checks each tarball's SHA256 before writing `Artifacts.toml`.
   Review the generated URLs and hashes and commit it. `Pkg.instantiate()` then
   downloads the platform's artifact, and `using LibOQS` loads its shim.
4. Verify a clean checkout with no compiler or CMake, then test Julia 1.10 and
   a current Julia release on every claimed platform. Remove the transitional
   `liboqs_jll` dependency and `deps/build.jl` default build before tagging the
   Julia package release. Keep `LIBOQS_JULIA_LIBRARY` for source-build tests.

The workflow artifacts expire, but the release assets remain at their GitHub
Release URLs. Keep the native release and its assets available for as long as
any published package version points to them.

## Earlier Yggdrasil experiments

`yggdrasil/liboqs-0.17/build_tarballs.jl` is a proposed update to Yggdrasil's existing `L/liboqs` recipe, pinned to the final liboqs 0.17.0 tag. It is retained as an optional path for a future JLL distribution.

`yggdrasil/build_tarballs.jl` builds the checked C shim as a separate BinaryBuilder product linked to `liboqs_jll` 0.17.0. The recipe uses the same native sources and CMake file as the Julia package. Its output artifact contains `liboqsjulia` and the project license; `liboqs` remains an external JLL dependency. The shim recipe is pinned to source commit `901a6fa` (shim ABI 8), which is already available on GitHub.

The earlier local x86_64 Linux shim recipe build for ABI 8 passed BinaryBuilder's dependency audit, and the resulting library passed the Julia test suite and native RNG callback check with `liboqs_jll` 0.16.0 loaded. A host build of the shim linked to shared liboqs 0.17.0 also passed the native and Julia suites. `packaging/build_tarballs.jl` remains pinned to 0.16.0 to reproduce the earlier BinaryBuilder proof until the 0.17.0 JLL is available. The updated 0.17.0 recipes still need BinaryBuilder builds and audits. The package currently compiles the shim during `Pkg.build()`.

To pursue the optional JLL distribution later:

1. Submit the liboqs 0.17.0 recipe update as its own Yggdrasil PR, build and audit each target platform, and wait for `liboqs_jll` 0.17.0 to be registered.
2. Submit the shim recipe as a separate Yggdrasil PR after that dependency is available. Build and audit each target platform. Confirm the generated `liboqsjulia_jll` loads its `liboqs_jll` dependency before the shim.
3. Once `liboqsjulia_jll` is registered, depend on it in `Project.toml` and load its library product in `src/LibOQS.jl`. Remove the default compile step while retaining `LIBOQS_JULIA_LIBRARY` for development overrides.
4. Test a fresh `Pkg.add` installation without CMake or a compiler, run the package suite on every platform claimed in the README, and tag the Julia package release.

Do not assume a successful cross compilation proves runtime compatibility on that target. The source-build CI job passed on macOS; Windows needs a compatible shim build and runtime test before being claimed as supported.
