# liboqs-julia

Julia bindings for the [Open Quantum Safe liboqs](https://github.com/open-quantum-safe/liboqs) KEM and stateless signature APIs. This project is called **liboqs-julia**. Julia package and module identifiers cannot contain a hyphen, so the import remains `using LibOQS`. This package is for research and prototyping. A KEM establishes a shared secret; it does not encrypt application messages.

The current package builds a checked C shim against a local liboqs build. It has been compiled and tested on Linux with liboqs 0.16.0. A portable binary dependency and registry release are still future distribution work.

## Build locally

Install Julia 1.10 or newer, CMake, a C compiler, and liboqs build dependencies. Build liboqs 0.16.0 with position independent code and at least ML-KEM-768 and ML-DSA-65:

```sh
git clone --branch 0.16.0 --depth 1 https://github.com/open-quantum-safe/liboqs.git /tmp/liboqs-0.16
cmake -S /tmp/liboqs-0.16 -B /tmp/liboqs-0.16/build -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
  -DOQS_BUILD_ONLY_LIB=ON -DOQS_MINIMAL_BUILD='KEM_ml_kem_768;SIG_ml_dsa_65'
cmake --build /tmp/liboqs-0.16/build --parallel
bash scripts/build-local.sh /tmp/liboqs-0.16/build
julia --project=. -e 'using Pkg; Pkg.test()'
```

`scripts/build-local.sh` writes the shim to `deps/liboqsjulia.so` and runs its C tests. The shim links to the exact liboqs library selected at build time and refuses a header/runtime version mismatch. To use a shim elsewhere, set `LIBOQS_JULIA_LIBRARY` to its full path before starting Julia. The local build script currently targets Linux.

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
close(secret_key)
close(sig)
```

`algorithms(:kem)` and `algorithms(:signature)` list enabled names. Set `enabled=false` to include names known to liboqs but disabled in this build. `metadata(kem)` and `metadata(sig)` report sizes, claimed security level, and algorithm version. `version()` reports the loaded liboqs version. Signature lengths can vary by algorithm; `metadata(sig).maximum_signature_bytes` is an upper bound.

Secret keys and shared secrets live in native allocated `SecretBytes` and are cleared by `close`; a finalizer is a fallback. `copy(secret)` explicitly creates an ordinary Julia byte array that the package cannot clear. Handles and secrets reject use after close. Liboqs operations are serialized per handle so `close` cannot free a handle during an operation.

## Scope and limits

Stateful signatures, deterministic operations, and signature context strings are not exposed yet. Algorithm availability, sizes, versions, and wire formats depend on the liboqs build and release. Verify compatibility before persisting or exchanging keys. Neither this package nor liboqs supplies a complete secure protocol. See [liboqs limitations](https://github.com/open-quantum-safe/liboqs#limitations-and-security) and [liboqs licensing](https://github.com/open-quantum-safe/liboqs/blob/main/LICENSE.txt).

See [development notes](docs/src/development.md) for the native ABI and test commands.
