# Key encapsulation

A KEM lets two parties derive the same secret. It does not encrypt an application message. Both parties must agree on the algorithm and on compatible liboqs key and ciphertext formats.

```julia
using LibOQS

kem = KEM("ML-KEM-768")
try
    public_key, secret_key = keypair(kem)
    try
        ciphertext, sender_secret = encapsulate(kem, public_key)
        try
            receiver_secret = decapsulate(kem, ciphertext, secret_key)
            try
                @assert secretequal(sender_secret, receiver_secret)
            finally
                close(receiver_secret)
            end
        finally
            close(sender_secret)
        end
    finally
        close(secret_key)
    end
finally
    close(kem)
end
```

`keypair` returns a public `Vector{UInt8}` and a native-owned `SecretBytes`. `encapsulate` returns a public ciphertext and a `SecretBytes` shared secret. `decapsulate` returns a `SecretBytes` shared secret. Close each secret and algorithm handle after use.

`metadata(kem)` reports `public_key_bytes`, `secret_key_bytes`, `ciphertext_bytes`, `shared_secret_bytes`, `claimed_nist_level`, `ind_cca`, and `algorithm_version`. Public keys, ciphertexts, and secret keys must have their exact reported lengths. An invalid length raises `ArgumentError`; a liboqs operation failure raises `OQSError`. A successful decapsulation call alone does not establish peer identity or make a complete protocol.

Some KEMs support deterministic operations. `metadata(kem)` reports `supports_seeded_keypair`, `keypair_seed_bytes`, `supports_seeded_encapsulation`, and `encapsulation_seed_bytes`. A support flag is true only when liboqs provides the operation and a nonzero seed length; some algorithms publish a function stub with no usable seed. Supply a `SecretBytes` seed of the reported length with `keypair(kem; seed=seed)` or `encapsulate(kem, public_key; seed=seed)`. A byte vector is also accepted; the package copies it to native memory and clears that copy, while the original remains the caller's responsibility. Seeded operations are useful for reproducible tests. Encapsulation seeds must be secret and must never be reused in real protocols.
