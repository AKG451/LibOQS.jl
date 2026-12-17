# liboqs-julia

`liboqs-julia` exposes liboqs key encapsulation (KEM) and signature APIs to Julia. The registered binary currently provides liboqs 0.16.0; the wrapper has also been tested against final liboqs 0.17.0 source builds. The Julia module is `LibOQS`, because Julia identifiers cannot contain a hyphen. The package is intended for research and prototyping, in line with [liboqs's limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security).

The current installation path uses the registered `liboqs_jll` binary and compiles a small C shim during `Pkg.build()`. Linux has been tested with Julia 1.10 and 1.13. See the [README](../../README.md) for the installation command and short examples.

- [KEMs](kem.md): establish a shared secret.
- [Signatures](signatures.md): sign and verify messages.
- [Randomness](randomness.md): built-in sources and native C callbacks.
- [Stateful signatures](stateful.md): opt-in verification, key generation, and signing with durable storage.
- [Algorithms](algorithms.md): discover enabled names and inspect sizes.
- [Memory and ownership](memory.md): handle lifetimes and secret buffers.
- [API coverage](coverage.md): comparison with other wrappers and release gaps.
- [Development](development.md): native build and tests.

Liboqs algorithms and their serialization formats can change across releases. Store the algorithm identifier and liboqs version alongside any persisted key or ciphertext, and verify interoperability with the exact liboqs builds in use.
