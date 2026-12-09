# Standalone Yggdrasil recipe. The pinned source commit must be available on
# GitHub before this recipe can be submitted or built from a fresh machine.
using BinaryBuilder, Pkg

name = "liboqsjulia"
version = v"0.1.0"

sources = [GitSource(
    "https://github.com/AKG451/liboqs-julia.git",
    "22c3b8b4989a0b48e4fad4bf56e60c38f87564fd",
)]

script = raw"""
cd ${WORKSPACE}/srcdir/liboqs-julia
install_license LICENSE
cmake -S . -B build \
  -DCMAKE_TOOLCHAIN_FILE=${CMAKE_TARGET_TOOLCHAIN} \
  -DCMAKE_INSTALL_PREFIX=${prefix} \
  -DCMAKE_BUILD_TYPE=Release \
  -DOQS_INCLUDE_DIR=${includedir} \
  -DOQS_LIBRARY_DIR=${libdir} \
  -DOQSJULIA_BUILD_TESTS=OFF
cmake --build build --parallel ${nproc}
cmake --install build
"""

products = [LibraryProduct("liboqsjulia", :liboqsjulia)]
platforms = supported_platforms()
dependencies = [Dependency(
    PackageSpec(; name="liboqs_jll", uuid="f73f08d5-36d9-596d-acf6-d5a4dbccad08"),
    v"0.16.0";
    compat="~0.16.0",
)]

build_tarballs(ARGS, name, version, sources, script, platforms, products, dependencies; julia_compat="1.10")
