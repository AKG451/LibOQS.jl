# Binary packaging

`build_tarballs.jl` builds the checked C shim as a separate BinaryBuilder product linked to `liboqs_jll` 0.16.0. The recipe uses the same native sources and CMake file as the Julia package. Its output artifact contains `liboqsjulia` and the project license; `liboqs` remains an external JLL dependency. `yggdrasil/build_tarballs.jl` is a standalone submission recipe pinned to source commit `3ffe32a` (shim ABI 8). That commit must be pushed to GitHub before Yggdrasil can fetch it.

The local x86_64 Linux recipe build for shim ABI 8 passed BinaryBuilder's dependency audit, and the resulting library passed the Julia test suite and native RNG callback check with `liboqs_jll` 0.16.0 loaded. This is a packaging proof, not yet a published JLL. The package currently compiles the shim during `Pkg.build()`.

To prepare an installable release:

1. Publish the pinned source commit so the standalone Yggdrasil recipe can fetch it, and verify that it builds from GitHub.
2. Build and audit each target platform supported by `liboqs_jll`, then submit the recipe to Yggdrasil. Confirm the generated `liboqsjulia_jll` loads its `liboqs_jll` dependency before the shim.
3. Once `liboqsjulia_jll` is registered, depend on it in `Project.toml` and load its library product in `src/LibOQS.jl`. Remove the default compile step while retaining `LIBOQS_JULIA_LIBRARY` for development overrides.
4. Test a fresh `Pkg.add` installation without CMake or a compiler, run the package suite on every platform claimed in the README, and tag the Julia package release.

Do not assume a successful cross compilation proves runtime compatibility on that target. The CI macOS job is prepared but has not yet run; Windows needs a compatible shim build and runtime test before being claimed as supported.
