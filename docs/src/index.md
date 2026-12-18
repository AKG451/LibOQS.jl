# liboqs-julia

`liboqs-julia` exposes liboqs key encapsulation (KEM) and signature APIs to Julia. The packaged binaries use liboqs 0.17.0. The Julia module is `LibOQS`, because Julia identifiers cannot contain a hyphen. The package is intended for research and prototyping, in line with [liboqs's limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security).

Installation fetches a prebuilt binary from this repository's GitHub Release through Julia artifacts. Linux has been tested with Julia 1.10 and 1.13; the native binary workflow also passed on macOS Intel and Apple Silicon and Windows x86_64. See the [README](../../README.md) for the installation command and short examples.

- [KEMs](kem.md): establish a shared secret.
- [Signatures](signatures.md): sign and verify messages.
- [Randomness](randomness.md): built-in sources and native C callbacks.
- [Stateful signatures](stateful.md): opt-in verification, key generation, and signing with durable storage.
- [Algorithms](algorithms.md): discover enabled names and inspect sizes.
- [Memory and ownership](memory.md): handle lifetimes and secret buffers.
- [API coverage](coverage.md): comparison with other wrappers and release gaps.
- [Development](development.md): native build and tests.

Liboqs algorithms and their serialization formats can change across releases. Store the algorithm identifier and liboqs version alongside any persisted key or ciphertext, and verify interoperability with the exact liboqs builds in use.
