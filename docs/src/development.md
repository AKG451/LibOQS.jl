# Development

The C shim in `native/oqsjulia.c` is the only code that reads liboqs structs. Every cryptographic call accepts explicit lengths and rejects invalid buffers before calling liboqs. Status codes are 0 for success, -1 for invalid handle, -2 for invalid length or buffer, -3 for native failure, and -4 for signature mismatch. The shim reports ABI 1 and checks the compile-time liboqs version against the linked runtime version at initialization.

Build against the headers and library from the same liboqs build directory:

```sh
bash scripts/build-local.sh /path/to/liboqs/build
julia --project=. -e 'using Pkg; Pkg.test()'
```

`ctest --test-dir build --output-on-failure` runs the C boundary test alone. The Julia test suite covers discovery, round trips, malformed input, metadata, and ownership. The CI job uses a minimal liboqs 0.16.0 build. A binary artifact containing liboqs and the shim will be needed for installation without a local C toolchain.
