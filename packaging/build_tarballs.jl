# Local BinaryBuilder recipe for the checked shim. It builds against the
# separately registered liboqs_jll, so the two libraries stay independent.
using BinaryBuilder, Pkg

name = "liboqsjulia"
version = v"0.1.0"

# Keep build artifacts and Julia runtime downloads out of DirectorySource.
project_root = normpath(joinpath(@__DIR__, ".."))
source_dir = mktempdir()
mkpath(joinpath(source_dir, "native"))
for file in ("CMakeLists.txt", "LICENSE")
    cp(joinpath(project_root, file), joinpath(source_dir, file))
end
for file in ("oqsjulia.c", "oqsjulia.h", "test_shim.c")
    cp(joinpath(project_root, "native", file), joinpath(source_dir, "native", file))
end
sources = [DirectorySource(source_dir)]

script = raw"""
cd ${WORKSPACE}/srcdir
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
dependencies = [Dependency(PackageSpec(; name="liboqs_jll", uuid="f73f08d5-36d9-596d-acf6-d5a4dbccad08"), v"0.16.0"; compat="~0.16.0")]

build_tarballs(ARGS, name, version, sources, script, platforms, products, dependencies; julia_compat="1.10")
