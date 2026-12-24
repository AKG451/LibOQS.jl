# LibOQS.jl

`LibOQS.jl` exposes liboqs key encapsulation (KEM) and signature APIs to Julia (`using LibOQS`). The packaged binaries use liboqs 0.17.0. The package is intended for research and prototyping, in line with [liboqs's limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security).

Until General registration is complete, install directly from the repository:

```julia
using Pkg
Pkg.add(url="https://github.com/AKG451/LibOQS.jl")
```

The current package fetches a prebuilt binary from its GitHub Release through Julia artifacts. Linux has been tested with Julia 1.10 and 1.13; the native binary workflow also passed on macOS Intel and Apple Silicon and Windows x86_64. The [README](https://github.com/AKG451/LibOQS.jl#readme) has a short KEM example.

- [KEMs](kem.md): establish a shared secret.
- [Signatures](signatures.md): sign and verify messages.
- [Randomness](randomness.md): built-in sources and native C callbacks.
- [Stateful signatures](stateful.md): opt-in verification, key generation, and signing with durable storage.
- [Algorithms](algorithms.md): discover enabled names and inspect sizes.
- [Memory and ownership](memory.md): handle lifetimes and secret buffers.
- [API coverage](coverage.md): comparison with other wrappers and release gaps.
- [Development](development.md): native build and tests.

Liboqs algorithms and their serialization formats can change across releases. Store the algorithm identifier and liboqs version alongside any persisted key or ciphertext, and verify interoperability with the exact liboqs builds in use.
