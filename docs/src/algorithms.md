# Algorithms and metadata

```julia
using LibOQS

version()                         # loaded liboqs version
algorithms(:kem)                  # enabled KEM identifiers
algorithms(:signature)            # enabled stateless signature identifiers
algorithms(:stateful_signature)   # enabled stateful signature identifiers
algorithms(:kem; enabled=false)   # all names known to this liboqs build

kem = KEM("ML-KEM-768")
metadata(kem)
close(kem)
```

Names are liboqs identifiers, with the same spelling and case. An unknown name or a known but disabled algorithm raises `ArgumentError` when opened. Availability depends on the liboqs build. Use `algorithms` to discover it at runtime instead of assuming every algorithm is installed.

KEM metadata includes byte lengths for public and secret keys, ciphertext, shared secret, and supported deterministic-operation seeds. Signature metadata includes public and secret key lengths, maximum signature length, `supports_context`, and security properties. Both include the algorithm's liboqs version string and claimed NIST security level. These are liboqs-reported properties, not independent security assessments.

Stateful signature metadata reports public-key, secret-key, and maximum signature lengths, algorithm version, EUF-CMA and SUF-CMA flags, and `supports_keygen_and_sign`. The latter reflects liboqs's build option; Julia currently exposes verification only.

Run `julia --project=. examples/sizes.jl` for a table of the enabled algorithms' reported sizes. The table is generated from your installed liboqs build.

The [liboqs 0.17.0-rc1 release notes](https://github.com/open-quantum-safe/liboqs/releases/tag/0.17.0-rc1) report that UOV, MAYO, and SNOVA changed parameters or outputs even where identifiers stayed the same. Store the liboqs version alongside persisted keys and signatures, and test cross-version interoperability before exchanging them.
