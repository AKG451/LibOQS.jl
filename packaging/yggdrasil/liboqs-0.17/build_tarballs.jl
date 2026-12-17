# Proposed update for Yggdrasil/L/liboqs/build_tarballs.jl.
# Kept here until the upstream liboqs_jll 0.17.0 release is published.
using BinaryBuilder, Pkg

name = "liboqs"
version = v"0.17.0"

sources = [
    GitSource(
        "https://github.com/open-quantum-safe/liboqs.git",
        "53cad902c0e2b9104de2497c0cf2c86d1f6a2b83";
        tag = "$(version)",
    ),
]

script = raw"""
cd ${WORKSPACE}/srcdir/liboqs
install_license LICENSE.txt

# Let the cross toolchain select the target CPU and ABI.
LC_ALL=C sed -i -E 's/-march=[^" )]+//g; s/-mcpu=[^" )]+//g; s/-mtune=[^" )]+//g' .CMake/*.cmake

EXTRA_FLAGS=()
if [[ ${target} == *arm-linux* ]]; then
  EXTRA_FLAGS+=(-DOQS_PERMIT_UNSUPPORTED_ARCHITECTURE=ON)
fi

if [[ ${target} == *aarch64-apple* ]]; then
  EXTRA_FLAGS+=(-DOQS_DIST_BUILD=OFF)
fi

if [[ ${target} == *aarch64-linux* || ${target} == aarch64-*-freebsd* ]]; then
  EXTRA_FLAGS+=(-DOQS_DIST_BUILD=OFF)
  EXTRA_FLAGS+=(-DOQS_USE_AES_INSTRUCTIONS=OFF)
fi

cmake -B build -DCMAKE_INSTALL_PREFIX=${prefix} \
  -DCMAKE_TOOLCHAIN_FILE=${CMAKE_TARGET_TOOLCHAIN} \
  -DOQS_USE_OPENSSL=OFF \
  -DBUILD_SHARED_LIBS=ON \
  -DOQS_BUILD_ONLY_LIB=ON \
  -DCMAKE_BUILD_TYPE=Release \
  "${EXTRA_FLAGS[@]}"

cmake --build build --parallel ${nproc}
cmake --install build
"""

products = [LibraryProduct("liboqs", :liboqs)]
platforms = supported_platforms()
dependencies = Dependency[]

build_tarballs(ARGS, name, version, sources, script, platforms, products, dependencies;
               julia_compat = "1.10", preferred_gcc_version=v"11")
