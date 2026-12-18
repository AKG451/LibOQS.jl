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

`verify` returns `false` for a signature mismatch and raises `ArgumentError` for a malformed public-key length or a signature longer than the reported maximum. `metadata(scheme).supports_keygen_and_sign` reports whether liboqs was built with the experimental stateful generation and signing flag.

When key generation and signing are enabled, `StatefulKeyStore` connects Julia to an application-managed durable store:

```julia
store = StatefulKeyStore(
    transaction = f -> with_exclusive_key_transaction(key_id, f),
    load = () -> load_fresh_secret_bytes(key_id),
    save = state -> persist_and_sync_state!(key_id, state),
)

public_key = create_stateful_key!(scheme, store)  # only for a new, unique key ID
remaining = remaining_signatures(scheme, store)
capacity = total_signatures(scheme, store)
signature = sign(scheme, message, store)
```

The three storage functions in this example are application functions. `transaction(f)` must hold an exclusive lock across every process that could use this key while `f` runs, prevent rollback to an earlier state, and return `f`'s result. `load()` must return a **fresh** `SecretBytes`; the wrapper closes it after use. `save(state)` receives a temporary `SecretBytes` and must durably commit its contents before returning; the wrapper closes it immediately afterward, so asynchronous retention of its pointer is invalid. The same transaction must cover reading, signing, and committing the advanced state. If storage fails, signing throws and does not return a signature. The caller must ensure that no other copy of the secret key can be used.

The native bridge limits serialized state to 64 MiB. `remaining_signatures` reports the count from the currently stored state, and `total_signatures` reports the key's lifetime capacity. The signing API has been exercised with XMSS and LMS in opt-in final liboqs 0.17.0 builds; it remains experimental because liboqs requires an explicit hazardous build flag for key generation and signing.

The published default liboqs 0.17.0 build has stateful algorithms disabled, so `algorithms(:stateful_signature)` is empty with the standard installation. The opt-in final liboqs 0.17.0 builds used for development enable XMSS or LMS and their experimental key/sign operations. An earlier verify-only build exercised the layout where key generation and signing are disabled.

Stateful signing keys must advance and be stored durably for **every** signature. Loading one old key state twice can reuse one-time signing material. `StatefulKeyStore` supplies the callback interface; the application must provide atomic persistence, cross-process locking, and rollback protection. [liboqs's stateful-signature guidance](https://github.com/open-quantum-safe/liboqs/blob/main/CONFIGURE.md#stateful-hash-based-signatures) explicitly warns about file-based key storage and recommends hardware for enforcing one-time use.
