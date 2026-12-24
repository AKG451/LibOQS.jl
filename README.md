# LibOQS.jl

Julia bindings for [Open Quantum Safe's liboqs](https://github.com/open-quantum-safe/liboqs). The package covers key encapsulation, stateless signatures, and the opt-in stateful signature APIs available in liboqs 0.17.0. It is intended for research and prototyping, in line with [liboqs's limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security).

## Install

With Julia 1.10 or newer, install the current release directly from this repository while [General registration](https://github.com/JuliaRegistries/General/pull/182011) is pending:

```julia
using Pkg
Pkg.add(url="https://github.com/AKG451/LibOQS.jl")
```

The current package downloads a prebuilt liboqs 0.17.0 binary from this repository's [native release](https://github.com/AKG451/LibOQS.jl/releases/tag/native-v0.1.0). Prebuilt binaries cover Linux x86_64, macOS Intel and Apple Silicon, and Windows x86_64. Packaging through Julia's JLL ecosystem is in progress to support more platforms.

## Example

```julia
using LibOQS

kem = KEM("ML-KEM-768")
public_key, secret_key = keypair(kem)
ciphertext, sender_secret = encapsulate(kem, public_key)
receiver_secret = decapsulate(kem, ciphertext, secret_key)
@assert secretequal(sender_secret, receiver_secret)

close(sender_secret)
close(receiver_secret)
close(secret_key)
close(kem)
```

A KEM establishes a shared secret; it does not encrypt application messages.

See the [documentation](https://akg451.github.io/LibOQS.jl/) for signatures, algorithm discovery, memory ownership, stateful signing, and development instructions. Algorithm availability depends on the liboqs build. The default binary does not enable experimental stateful signing.
