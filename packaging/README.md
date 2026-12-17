# Binary packaging

`yggdrasil/liboqs-0.17/build_tarballs.jl` is a proposed update to Yggdrasil's existing `L/liboqs` recipe, pinned to the final liboqs 0.17.0 tag. It must be submitted and published before the shim JLL can depend on `liboqs_jll` 0.17.0.

`yggdrasil/build_tarballs.jl` builds the checked C shim as a separate BinaryBuilder product linked to `liboqs_jll` 0.17.0. The recipe uses the same native sources and CMake file as the Julia package. Its output artifact contains `liboqsjulia` and the project license; `liboqs` remains an external JLL dependency. The shim recipe is pinned to source commit `901a6fa` (shim ABI 8), which is already available on GitHub.

The earlier local x86_64 Linux shim recipe build for ABI 8 passed BinaryBuilder's dependency audit, and the resulting library passed the Julia test suite and native RNG callback check with `liboqs_jll` 0.16.0 loaded. `packaging/build_tarballs.jl` remains pinned to 0.16.0 to reproduce that proof until the 0.17.0 JLL is available. The updated 0.17.0 recipes still need BinaryBuilder builds and audits. The package currently compiles the shim during `Pkg.build()`.

To prepare an installable release:

1. Submit the liboqs 0.17.0 recipe update to Yggdrasil, build and audit each target platform, and wait for `liboqs_jll` 0.17.0 to be registered.
2. Build and audit the 0.17.0 shim recipe on each target platform, then submit it to Yggdrasil. Confirm the generated `liboqsjulia_jll` loads its `liboqs_jll` dependency before the shim.
3. Once `liboqsjulia_jll` is registered, depend on it in `Project.toml` and load its library product in `src/LibOQS.jl`. Remove the default compile step while retaining `LIBOQS_JULIA_LIBRARY` for development overrides.
4. Test a fresh `Pkg.add` installation without CMake or a compiler, run the package suite on every platform claimed in the README, and tag the Julia package release.

Do not assume a successful cross compilation proves runtime compatibility on that target. The source-build CI job passed on macOS; Windows needs a compatible shim build and runtime test before being claimed as supported.
