# Development

The C shim in `native/oqsjulia.c` is the only code that reads liboqs structs. Every cryptographic call accepts explicit lengths and rejects invalid buffers before calling liboqs. Status codes are 0 for success, -1 for invalid handle, -2 for invalid length or buffer, -3 for native failure, -4 for signature mismatch, -5 for unsupported signature context, and -6 for an unsupported seeded KEM operation. The shim reports ABI 8 and checks the compile-time liboqs version against the linked runtime version at initialization.

Install the published binary and run the Julia tests:

```sh
julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.test()'
```

Build this Documenter site from the repository root:

```sh
julia --project=docs -e 'using Pkg; Pkg.develop(path=pwd()); Pkg.instantiate()'
julia --project=docs docs/make.jl
```

The documentation workflow builds the site on pull requests and deploys it to GitHub Pages from `main` once GitHub Pages is configured to use GitHub Actions.

For a separate liboqs build, run `bash scripts/build-local.sh /path/to/liboqs/build`, then set `LIBOQS_JULIA_LIBRARY` to the resulting absolute `deps/liboqsjulia.so` or `.dylib` path before running Julia. `ctest --test-dir build --output-on-failure` runs the C boundary test alone. When linking a static liboqs archive, the shim CMake build adds its system math and dynamic-loader libraries explicitly; an archive path does not carry liboqs's CMake link interface. The Julia suite covers discovery, round trips, malformed input, metadata, contexts, and ownership. The ABI 8 suite passed locally with Julia 1.10.14 and 1.13.4 on Linux, including opt-in XMSS and LMS signing and the native RNG callback.

The final liboqs 0.17.0 default build passed the native and Julia suites, including the new external-μ signature variant, and a full enabled-algorithm sweep: 31 KEM and 293 stateless signature identifiers. Opt-in XMSS and LMS builds against final 0.17.0 passed the Julia stateful signing tests. The native XMSS test wrote a public-key, message, and signature vector that passed through Julia's `StatefulSignature.verify`. Earlier pre-release testing also covered a verify-only XMSS build, which validates liboqs's alternate stateful struct layout. The four-platform native binary workflow passed its C and Julia tests.

The current binary release path builds liboqs 0.17.0 and the shim in this repository's manual native-binary workflow and stores the tarballs in a GitHub Release owned by `AKG451`. See [binary packaging](https://github.com/AKG451/LibOQS.jl/blob/main/packaging/README.md) for its manifest and hashes. A Yggdrasil recipe for `liboqs_jll` 0.17.0 is under review; a separate `liboqsjulia_jll` recipe will follow. The package will use those JLLs for General registration.

The packaged Linux artifact passed the Julia suite locally on Julia 1.10 and 1.13 after installation from the downloaded tarball. The published assets are also tested by the package CI on Linux, macOS, and Windows.

The CI minimal-build and opt-in XMSS jobs also compile the C shim with AddressSanitizer and UndefinedBehaviorSanitizer and run native tests. The stateful native test passed locally with both sanitizers. A separate C shared-library fixture in `test/native_rng.c` exercises the native RNG callback from Julia on Linux. Leak detection is disabled for the sanitizer tests; the checked environment used for local validation runs processes under ptrace, which prevents LeakSanitizer from operating.

Run `julia --project=. scripts/sweep-algorithms.jl` for an optional round trip through every KEM and stateless signature enabled by the loaded liboqs build. It also checks deterministic seeded key generation and encapsulation wherever the KEM advertises usable support. It reports each algorithm and any failure. This can take much longer than the default test suite and checks API interoperability, not cryptographic security.

The final 0.17.0 default source build passed 31 KEM and 293 stateless signature identifiers. A manual GitHub workflow runs a full sweep through the published binary, while the final 0.17.0 source-build CI jobs run their full sweep automatically.
