# Stateless signatures

Use the exact liboqs algorithm name. Messages are byte vectors; strings are accepted as a convenience and encoded as UTF-8.

```julia
using LibOQS

scheme = Signature("ML-DSA-65")
try
    public_key, secret_key = keypair(scheme)
    try
        signature = sign(scheme, "hello", secret_key)
        @assert verify(scheme, "hello", signature, public_key)
        @assert !verify(scheme, "different", signature, public_key)
    finally
        close(secret_key)
    end
finally
    close(scheme)
end
```

`verify` returns `false` for an invalid signature and raises for malformed inputs such as an incorrect public key length. `metadata(scheme).maximum_signature_bytes` is an upper bound; the returned signature may be shorter.

For algorithms whose metadata reports `supports_context=true`, pass the same `context` to `sign` and `verify` while the handle and secret key are open:

```julia
signature = sign(scheme, "hello", secret_key; context="my-protocol-v1")
verify(scheme, "hello", signature, public_key; context="my-protocol-v1")
```

Contexts accept a byte vector or UTF-8 string of at most 255 bytes. A context is passed to liboqs's context-aware signing API; it is not a substitute for a protocol's full domain-separation and message-format design. Passing a context to an algorithm that does not support one raises `ArgumentError`. This package exposes stateless signatures only.
