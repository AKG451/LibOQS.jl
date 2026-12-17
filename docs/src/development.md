# Development

The C shim in `native/oqsjulia.c` is the only code that reads liboqs structs. Every cryptographic call accepts explicit lengths and rejects invalid buffers before calling liboqs. Status codes are 0 for success, -1 for invalid handle, -2 for invalid length or buffer, -3 for native failure, -4 for signature mismatch, -5 for unsupported signature context, and -6 for an unsupported seeded KEM operation. The shim reports ABI 8 and checks the compile-time liboqs version against the linked runtime version at initialization.

Build against the registered `liboqs_jll` binary:

```sh
julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.build(); Pkg.test()'
```

For a separate liboqs build, run `bash scripts/build-local.sh /path/to/liboqs/build`. `ctest --test-dir build --output-on-failure` runs that C boundary test alone; `ctest --test-dir build/jll-shim --output-on-failure` tests the JLL-linked shim. When linking a static liboqs archive, the shim CMake build adds its system math and dynamic-loader libraries explicitly; an archive path does not carry liboqs's CMake link interface. The Julia test suite covers discovery, round trips, malformed input, metadata, contexts, and ownership. The current ABI 8 suite passed locally with Julia 1.10.14 and 1.13.4 on Linux, including opt-in XMSS and LMS signing and the native RNG callback. The GitHub CI JLL build passed on macOS with Julia 1.13. Linux CI also covers the registered JLL and minimal and default liboqs builds.

The final liboqs 0.17.0 default build passed the native and Julia suites, including the new external-μ signature variant, and a full enabled-algorithm sweep: 31 KEM and 293 stateless signature identifiers. Opt-in XMSS and LMS builds against final 0.17.0 passed the Julia stateful signing tests. The native XMSS test wrote a public-key, message, and signature vector that passed through Julia's `StatefulSignature.verify`. Earlier pre-release testing also covered a verify-only XMSS build, which validates liboqs's alternate stateful struct layout. CI now targets the final 0.17.0 source release for its default sweep and opt-in XMSS and LMS tests; these updated CI jobs await a push. The registered package binary remains liboqs 0.16.0 until `liboqs_jll` 0.17.0 is published.

`packaging/build_tarballs.jl` is a local BinaryBuilder recipe for a separate `liboqsjulia_jll` artifact that depends on `liboqs_jll`. The current ABI 8 Linux x86_64 build passed BinaryBuilder's binary and dependency audit, and the packaged library passed the Julia suite and native RNG callback test when loaded with the matching `liboqs_jll` library path. The recipe is not yet published as a JLL; ordinary installation still builds the shim locally. To reproduce its local build, install BinaryBuilder in a separate Julia environment and run `julia --project=/path/to/binarybuilder-env packaging/build_tarballs.jl x86_64-linux-gnu`. The output goes to `products/`.

A separate clean source copy, with `deps/liboqsjulia.so` and `Manifest.toml` removed, has also passed `Pkg.instantiate()`, `Pkg.build()`, and `Pkg.test()` on Linux. This checks that the source package does not depend on a leftover compiled shim from this checkout.

The CI minimal-build and opt-in XMSS jobs also compile the C shim with AddressSanitizer and UndefinedBehaviorSanitizer and run native tests. The stateful native test passed locally with both sanitizers. A separate C shared-library fixture in `test/native_rng.c` exercises the native RNG callback from Julia on Linux. Leak detection is disabled for the sanitizer tests; the checked environment used for local validation runs processes under ptrace, which prevents LeakSanitizer from operating.

Run `julia --project=. scripts/sweep-algorithms.jl` for an optional round trip through every KEM and stateless signature enabled by the loaded liboqs build. It also checks deterministic seeded key generation and encapsulation wherever the KEM advertises usable support. It reports each algorithm and any failure. This can take much longer than the default test suite and checks API interoperability, not cryptographic security.

The full sweep passed locally on Linux with the registered liboqs 0.16.0 JLL: all 41 enabled KEM identifiers and 221 enabled stateless signature identifiers completed key generation and a round trip. The final 0.17.0 default source build passed 31 KEM and 293 stateless signature identifiers. The default JLL CI suite remains shorter; a manual GitHub workflow runs its full sweep, while the final 0.17 source-build CI jobs run their full sweep automatically.
