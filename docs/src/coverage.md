# API coverage and release target

This comparison covers the public cryptographic wrapper APIs through [liboqs 0.17.0](https://github.com/open-quantum-safe/liboqs/releases/tag/0.17.0). The registered `liboqs_jll` binary available to this package is still 0.16.0. Algorithm names and availability depend on the linked liboqs build.

| Capability | Python | Go | Java | liboqs-julia now |
|---|---|---|---|---|
| KEM key generation, encapsulation, decapsulation | Yes | Yes | Yes | Yes |
| Seeded KEM key generation | Yes | Yes | Yes | Yes |
| Seeded KEM encapsulation | Yes | Yes | No | Yes |
| Stateless signatures and context strings | Yes | Yes | Signatures; no context method documented | Yes |
| Stateful signature discovery, metadata, verification | Yes, opt-in liboqs build | No | No | Yes, when enabled |
| Stateful key generation and signing | Yes, opt-in liboqs build | No | No | Yes, opt-in build and caller-managed durable store |
| liboqs random bytes and built-in source selection | Yes | Yes | Yes | Yes |
| Custom RNG callback | Yes | Yes | No | Yes, native C shared library callback |
| Explicit liboqs thread/process shutdown | Yes | Yes | No documented public API | No |
| Native-owned clearable secret buffers | No general wrapper type | No general wrapper type | No general wrapper type | Yes |
| Checked input lengths at the native boundary | Yes in current releases | Public inputs checked in current code | Selected inputs checked | Yes |

Sources: [Python wrapper](https://github.com/open-quantum-safe/liboqs-python/blob/main/README.md), [Go wrapper](https://github.com/open-quantum-safe/liboqs-go/blob/main/oqs/oqs.go), [Java wrapper](https://github.com/open-quantum-safe/liboqs-java/blob/master/README.md), and [liboqs public headers](https://openquantumsafe.org/liboqs/api/doxygen/files.html). This table compares high-level wrapper functionality. liboqs also exports lower-level AES, SHA, CPU, and memory helpers; this package currently uses some of those internally without exposing them as Julia functions.

## Release work remaining

1. Harden stateful signing for release with a reviewed durable store integration and rollback protection. The new `StatefulKeyStore` API requires the application to provide exclusive cross-process transactions and durable saves; these guarantees cannot be verified by the wrapper. A signing key must never be loaded independently in two processes, because that can reuse one-time signing material. The standard `liboqs_jll` build currently has stateful algorithms disabled.
2. Validate native C RNG callback loading on each claimed platform. Julia function callbacks remain excluded because liboqs may invoke them from unmanaged native threads, and its callback has no error return.
3. Publish and validate `liboqs_jll` 0.17.0, then build and audit the 0.17.0 shim JLL across each claimed platform. Final 0.17.0 source builds passed the native and Julia suites and all 31 enabled KEMs and 293 stateless signatures on Linux; the 0.16.0 JLL sweep passed 41 KEMs and 221 stateless signatures. The new final-0.17 CI jobs still need to pass after the next push.
4. Publish the shim JLL, test a fresh installation without a compiler, require passing GitHub CI on each claimed platform, and register the Julia package.

The wrapper intentionally does not call `OQS_destroy()` automatically at Julia process exit. liboqs requires applications to stop using the library across all threads before destroying it; a Julia package cannot establish that condition for other loaded native users. [liboqs lifecycle documentation](https://openquantumsafe.org/liboqs/api/doxygen/common_8h.html) describes those calls.
