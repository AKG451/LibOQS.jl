# liboqs-julia

Julia bindings for the [Open Quantum Safe liboqs](https://github.com/open-quantum-safe/liboqs) KEM and stateless signature APIs. This project is called **liboqs-julia**. Julia package and module identifiers cannot contain a hyphen, so the import remains `using LibOQS`. This package is for research and prototyping. A KEM establishes a shared secret; it does not encrypt application messages.

The package uses the registered `liboqs_jll` binary for liboqs 0.16.0 and builds a small checked C shim locally. It has been tested on Linux with Julia 1.10 and 1.13. A prebuilt shim and registry release are still future distribution work.

## Install from a checkout

Install Julia 1.10 or newer, CMake, and a C compiler. From this directory:

```sh
julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.build(); Pkg.test()'
```

`Pkg.build()` uses `liboqs_jll` headers and library, compiles the shim into `deps/liboqsjulia.so` on Linux (or the platform equivalent), and runs its native tests. The shim refuses a header/runtime version mismatch. To use a shim elsewhere, set `LIBOQS_JULIA_LIBRARY` to its full path before starting Julia. Only Linux has been tested so far.

To test against a separate liboqs build, run `bash scripts/build-local.sh /path/to/liboqs/build` before the Julia tests. This replaces the local shim with one linked to that build; the script supports Linux and macOS.

## KEM example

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

## Signature example

```julia
sig = Signature("ML-DSA-65")
public_key, secret_key = keypair(sig)
signature = sign(sig, "hello", secret_key) # UTF-8 bytes
@assert verify(sig, "hello", signature, public_key)
contextual = sign(sig, "hello", secret_key; context="example-v1")
@assert verify(sig, "hello", contextual, public_key; context="example-v1")
close(secret_key)
close(sig)
```

`algorithms(:kem)` and `algorithms(:signature)` list enabled names. Set `enabled=false` to include names known to liboqs but disabled in this build. `metadata(kem)` and `metadata(sig)` report sizes, claimed security level, and algorithm version. Signature metadata also reports `supports_context`. `version()` reports the loaded liboqs version. Signature lengths can vary by algorithm; `metadata(sig).maximum_signature_bytes` is an upper bound. The optional `context` keyword accepts bytes or a UTF-8 string and must match between signing and verification.

Run `julia --project=. examples/sizes.jl` to print the key and ciphertext sizes reported by your liboqs build.

Secret keys and shared secrets live in native allocated `SecretBytes` and are cleared by `close`; a finalizer is a fallback. `copy(secret)` explicitly creates an ordinary Julia byte array that the package cannot clear. `SecretBytes(saved_bytes)` copies an existing byte array into native-owned memory; the caller remains responsible for clearing the source array. Handles and secrets reject use after close. Liboqs operations are serialized per handle so `close` cannot free a handle during an operation.

## Scope and limits

Stateful signatures and deterministic operations are not exposed yet. Algorithm availability, sizes, versions, and wire formats depend on the liboqs build and release. Verify compatibility before persisting or exchanging keys. Neither this package nor liboqs supplies a complete secure protocol. See [liboqs limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security) and [liboqs licensing](https://github.com/open-quantum-safe/liboqs/blob/main/LICENSE.txt).

See the [user guide](docs/src/index.md) for detailed usage and the [development notes](docs/src/development.md) for the native ABI and test commands.
