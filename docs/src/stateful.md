# Stateful signatures

`StatefulSignature` exposes discovery, metadata, and verification for stateful algorithms enabled by the linked liboqs build:

```julia
using LibOQS

names = algorithms(:stateful_signature)
if !isempty(names)
    scheme = StatefulSignature(first(names))
    try
        info = metadata(scheme)
        # Obtain message, signature, and public_key from the protocol being checked.
        # valid = verify(scheme, message, signature, public_key)
        println(info)
    finally
        close(scheme)
    end
end
```

`verify` returns `false` for a signature mismatch and raises `ArgumentError` for a malformed public-key length or a signature longer than the reported maximum. `metadata(scheme).supports_keygen_and_sign` reports whether liboqs was built with the experimental stateful generation and signing flag. The Julia API does not yet expose those operations.

The normal `liboqs_jll` 0.16.0 build has stateful algorithms disabled, so `algorithms(:stateful_signature)` is empty with the standard installation. The opt-in liboqs 0.17.0-rc1 build used for development enables XMSS and its experimental key/sign operations. This exercises the wrapper's discovery and verification path and the native boundary's XMSS round trip.

Stateful signing keys must advance and be stored durably for **every** signature. Loading one old key state twice can reuse one-time signing material. A Julia signing API needs a storage callback, atomic persistence, and cross-process locking before it can safely return signatures. [liboqs's stateful-signature guidance](https://github.com/open-quantum-safe/liboqs/blob/main/CONFIGURE.md#stateful-hash-based-signatures) explicitly warns about file-based key storage and recommends hardware for enforcing one-time use.
