# Memory and ownership

`KEM` and `Signature` own native liboqs handles. `SecretBytes` owns native memory for secret keys and KEM shared secrets. Call `close` when finished; it is safe to call twice. A finalizer releases forgotten objects eventually, but its timing is not deterministic. Operations on closed handles or secrets raise `ArgumentError`.

`copy(secret)` makes an ordinary Julia `Vector{UInt8}`. The package cannot erase copies held by Julia or by other code. `SecretBytes(bytes)` copies a byte vector into native-owned memory; the original vector still needs its own handling. This is useful for restoring a key that an application has stored securely. Avoid printing or logging secrets.

`secretequal(a, b)` compares two open `SecretBytes` values in constant time when their lengths match. It returns `false` immediately for different lengths. Keep both secrets open until comparison is complete. Close can run concurrently with an operation; each object is locked during use so its native storage remains valid for that operation.

Explicit cleanup clears buffers the package owns. It cannot clear user-created copies, guarantee erasure after a crash, or make memory swapping impossible. Persisted secret key protection and protocol design remain the application's responsibility.
