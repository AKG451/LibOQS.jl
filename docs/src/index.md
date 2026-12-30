# LibOQS.jl

`LibOQS.jl` exposes liboqs key encapsulation (KEM) and signature APIs to Julia (`using LibOQS`). The packaged binaries use liboqs 0.17.0. The package is intended for research and prototyping, in line with [liboqs's limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security).

Install the registered package with Julia 1.10 or newer:

```julia
using Pkg
Pkg.add("LibOQS")
```

The package uses the registered `liboqs_shim_jll` and `liboqs_jll` binaries. Yggdrasil builds them for Linux, macOS, Windows, and FreeBSD targets. The package CI tests Linux, macOS, and Windows. The [README](https://github.com/AKG451/LibOQS.jl#readme) has a short KEM example.

- [KEMs](kem.md): establish a shared secret.
- [Signatures](signatures.md): sign and verify messages.
- [Randomness](randomness.md): built-in sources and native C callbacks.
- [Stateful signatures](stateful.md): opt-in verification, key generation, and signing with durable storage.
- [Algorithms](algorithms.md): discover enabled names and inspect sizes.
- [Memory and ownership](memory.md): handle lifetimes and secret buffers.
- [API coverage](coverage.md): comparison with other wrappers and release gaps.
- [Development](development.md): native build and tests.

Liboqs algorithms and their serialization formats can change across releases. Store the algorithm identifier and liboqs version alongside any persisted key or ciphertext, and verify interoperability with the exact liboqs builds in use.
