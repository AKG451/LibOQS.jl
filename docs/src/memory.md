# Memory and ownership

`KEM` and `Signature` own native liboqs handles. `SecretBytes` owns native memory for secret keys and KEM shared secrets. Call `close` when finished; it is safe to call twice. A finalizer releases forgotten objects eventually, but its timing is not deterministic. Operations on closed handles or secrets raise `ArgumentError`.

`copy(secret)` makes an ordinary Julia `Vector{UInt8}`. The package cannot erase copies held by Julia or by other code. `SecretBytes(bytes)` copies a byte vector into native-owned memory; the original vector still needs its own handling. This is useful for restoring a key that an application has stored securely. Avoid printing or logging secrets.

Use `memcleanse!(bytes::Vector{UInt8})` to clear an ordinary mutable byte vector in place when it is no longer needed. This clears only that vector's storage; other copies remain the application's responsibility.

`secretequal(a, b)` compares two open `SecretBytes` values in constant time when their lengths match. It returns `false` immediately for different lengths. Keep both secrets open until comparison is complete. Close can run concurrently with an operation; each object is locked during use so its native storage remains valid for that operation.

`randombytes(n)` returns `n` bytes from liboqs's random generator as an ordinary Julia vector. `randomsecret(n)` returns the same kind of output in a native-owned `SecretBytes` that can be cleared with `close`. `set_random_source!("system")` selects a liboqs built-in source before creating any algorithm handle; unsupported names raise `ArgumentError`. Source selection is frozen after the first handle is created so it cannot race with package cryptographic operations. The default source is liboqs's system source.

Explicit cleanup clears buffers the package owns. It cannot clear user-created copies, guarantee erasure after a crash, or make memory swapping impossible. Persisted secret key protection and protocol design remain the application's responsibility.
