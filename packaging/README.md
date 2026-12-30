# Binary packaging

## Repository-owned native release (historical)

Before General registration, the manual
`.github/workflows/native-binaries.yml` workflow produced the `native-v0.1.0`
binaries. Registered installations now use JLLs. The workflow builds liboqs
0.17.0 and the shim on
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

The `native-v0.1.0` release and its eight assets are published. To reproduce
that build:

1. Push the reviewed workflow, dispatch **Native binaries for liboqs 0.17.0**,
   and require all four matrix jobs to pass. Download and unpack all four
   workflow artifacts into one directory. Each contains a `.tar.gz` and its
   `.tar.gz.toml` metadata file.
2. Review the binaries, metadata, and licenses against the existing
   `native-v0.1.0` GitHub Release and its
   [release notes](native-v0.1.0-release-notes.md). The tag is separate from the
   Julia package version tag.
3. Generate the platform manifest with
   `julia --project=. scripts/generate-artifacts.jl /path/to/downloads native-v0.1.0`.
   The script checks each tarball's SHA256 before writing `Artifacts.toml`.
   Review the generated URLs and hashes and commit it. `Pkg.instantiate()` then
   downloads the platform's artifact, and `using LibOQS` loads its shim.
4. Verify the artifact-backed revision in a clean checkout with no compiler or
   CMake, then test Julia 1.10 and a current Julia release on every claimed
   platform. Registered LibOQS.jl versions use the JLLs described below.

The workflow artifacts expire, but the release assets remain at their GitHub
Release URLs. Keep the native release and its assets available to reproduce
the historical artifact-backed revision.

## Registered JLL distribution

`yggdrasil/liboqs-0.17/build_tarballs.jl` updated Yggdrasil's existing `L/liboqs` recipe to the final liboqs 0.17.0 tag. [Yggdrasil PR #16247](https://github.com/JuliaPackaging/Yggdrasil/pull/16247) merged on December 24, 2026, and `liboqs_jll` 0.17.0+0 is published for all 18 standard BinaryBuilder platforms.

`yggdrasil/build_tarballs.jl` builds the checked C shim as a separate BinaryBuilder product linked to `liboqs_jll` 0.17.0. The recipe uses the same native sources and CMake file as the Julia package. Its output artifact contains `liboqsjulia` and the project license; `liboqs` remains an external JLL dependency. The shim recipe is pinned to source commit `901a6fa` (shim ABI 8). [Yggdrasil PR #16268](https://github.com/JuliaPackaging/Yggdrasil/pull/16268) merged, and `liboqs_shim_jll` 0.1.0+0 is published.

The earlier local x86_64 Linux shim recipe build for ABI 8 passed BinaryBuilder's dependency audit, and the resulting library passed the Julia test suite and native RNG callback check with `liboqs_jll` 0.16.0 loaded. A host build of the shim linked to shared liboqs 0.17.0 also passed the native and Julia suites. `packaging/build_tarballs.jl` remains pinned to 0.16.0 to reproduce the earlier BinaryBuilder proof. The 0.17.0 Yggdrasil recipe passed CI builds and audits on all 18 target platforms.

The [LibOQS.jl v0.1.0 registration](https://github.com/JuliaRegistries/General/pull/182011) merged after [PR #4](https://github.com/AKG451/LibOQS.jl/pull/4) switched the package to `liboqs_shim_jll`. `Pkg.add("LibOQS")` installs the shim and liboqs binaries through Julia's artifact system. A fresh Julia 1.10 installation completed an ML-KEM round trip without a local C compiler or CMake.

For a custom build, the JLL supports the `liboqsjulia_path` preference. The `LIBOQS_JULIA_LIBRARY` environment variable remains available for local source-build tests. The package CI tests Linux, macOS, and Windows; runtime testing across every BinaryBuilder target remains follow-up work.

GitHub tags and releases are separate from General registration. TagBot normally creates them, but a registered commit that changes GitHub workflow files can require a manual tag and release or an SSH deploy key. The Julia package tag `v0.1.0` points to the registered commit and is separate from the earlier `native-v0.1.0` binary release.

The native binary workflow ran native and Julia tests on macOS Intel and Apple Silicon and Windows x86_64 in addition to Linux x86_64.
