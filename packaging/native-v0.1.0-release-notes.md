# liboqs-julia native binaries v0.1.0

These binaries bundle liboqs 0.17.0 (source commit
`53cad902c0e2b9104de2497c0cf2c86d1f6a2b83`) with the liboqs-julia
native shim from commit `3e73452b54073edfc02076cac5ddcf47e9575d95`.
They were built and tested by the [four-platform native-binary workflow](https://github.com/AKG451/liboqs-julia/actions/runs/50004530193).
The archives include the liboqs-julia license and liboqs component licenses.

Upload the four `.tar.gz` files and their four `.tar.gz.toml` metadata files
from `products/native-downloads/`. Julia's `Artifacts.toml` downloads the
tarballs and verifies their SHA256 and Git tree hashes.

| Platform | Tarball SHA256 |
| --- | --- |
| Linux x86_64 (`x86_64-linux-gnu`) | `3b6f974ca8270cb723f2f0f240f82c0960a92dbdda7e9ce543caa966e7aa8c44` |
| macOS Intel (`x86_64-apple-darwin`) | `773c758023c80764a1eab8b6c0fdee3720ec62514fa314d45c4fc3c974b0695c` |
| macOS Apple Silicon (`aarch64-apple-darwin`) | `9223103cedcd32773ebcc73e917412ef805fdd0f82f8ee1a44ab54798caf480c` |
| Windows x86_64 (`x86_64-w64-mingw32`) | `0c525a7d6fa1406c3113188b8dfe1f37fa76b254cea3fc7f348a4a2775087b67` |

Linux binaries were built on Ubuntu 22.04 and require glibc 2.35 or newer.
The macOS binaries were tested on macOS 15 runners. The default liboqs
configuration does not enable experimental stateful signing.
