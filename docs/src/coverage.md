# API coverage and release target

This comparison covers the public cryptographic wrapper APIs through [liboqs 0.17.0](https://github.com/open-quantum-safe/liboqs/releases/tag/0.17.0). The repository-owned package binaries use liboqs 0.17.0. Algorithm names and availability depend on the linked liboqs build.

| Capability | Python | Go | Java | LibOQS.jl now |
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

1. The application must provide exclusive cross-process transactions, durable saves, and rollback protection before using `StatefulKeyStore` for signing. A signing key must never be loaded independently in two processes, because that can reuse one-time signing material. The default binary has stateful algorithms disabled.
2. Publish `liboqsjulia_jll` through Yggdrasil, switch the Julia package to the shim JLL, and verify fresh installation on its supported platforms. `liboqs_jll` 0.17.0 is already published. The current repository-owned 0.17.0 native binaries have passed CI on Linux, macOS Intel and Apple Silicon, and Windows. Final 0.17.0 source builds passed the native and Julia suites and all 31 enabled KEMs and 293 stateless signatures on Linux.
3. Validate native C RNG callback loading on each claimed platform. Julia function callbacks remain excluded because liboqs may invoke them from unmanaged native threads, and its callback has no error return.
4. Require passing package and documentation CI for the JLL-backed package, then complete General registration.

The wrapper intentionally does not call `OQS_destroy()` automatically at Julia process exit. liboqs requires applications to stop using the library across all threads before destroying it; a Julia package cannot establish that condition for other loaded native users. [liboqs lifecycle documentation](https://openquantumsafe.org/liboqs/api/doxygen/common_8h.html) describes those calls.
