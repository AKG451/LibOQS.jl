# LibOQS.jl

Julia bindings for [Open Quantum Safe's liboqs](https://github.com/open-quantum-safe/liboqs). The package covers key encapsulation, stateless signatures, and the opt-in stateful signature APIs available in liboqs 0.17.0. It is intended for research and prototyping, in line with [liboqs's limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security).

## Install

With Julia 1.10 or newer, install the registered package:

```julia
using Pkg
Pkg.add("LibOQS")
```

LibOQS.jl uses `liboqs_shim_jll` and `liboqs_jll` 0.17.0 for prebuilt binaries. Julia installs the appropriate binary for the platform through its artifact system; no C compiler or CMake is needed for the registered package. The earlier [native binary release](https://github.com/AKG451/LibOQS.jl/releases/tag/native-v0.1.0) remains available for reproducing pre-registration builds.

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
