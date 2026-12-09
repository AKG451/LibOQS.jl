# Randomness

`randombytes(n)` returns ordinary bytes from liboqs's selected random source. `randomsecret(n)` returns native-owned `SecretBytes`; close it after use. `set_random_source!("system")` selects the built-in system source. `"OpenSSL"` is available only when the linked liboqs build enables it.

For an application-provided source, compile a shared library exporting a C function with this exact signature:

```c
#include <stddef.h>
#include <stdint.h>
void my_randombytes(uint8_t *out, size_t length);
```

Select it before creating any KEM or signature handle:

```julia
using LibOQS
set_native_random_source!("/absolute/path/to/libmyrng.so", :my_randombytes)
bytes = randombytes(32)
```

The callback must fill all requested bytes, be cryptographically secure for production use, be safe if liboqs calls it from native threads, and handle failures without returning incomplete output. liboqs's callback has no status return. The library remains loaded for the Julia process lifetime because liboqs keeps the function pointer. A Julia `@cfunction` callback is not supported here: liboqs may call it from a native thread that Julia does not manage. The test fixture in `test/native_rng.c` is deterministic and only checks the API path.

Random source selection is process-global within liboqs and must happen before any algorithm handle is created. Once a handle exists, both source-selection functions reject changes. Selecting a built-in source after a custom source replaces the custom callback for subsequent liboqs calls.
