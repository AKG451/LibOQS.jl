#!/usr/bin/env julia

# Package a tested shim and its liboqs notices as a Julia artifact tarball.
import Pkg
using Pkg.Artifacts, Pkg.BinaryPlatforms, TOML

length(ARGS) == 4 || error("usage: julia scripts/package-native.jl SHIM LIBOQS_SOURCE PLATFORM_TRIPLET OUTPUT_DIR")
shim, source, platform_name, output_dir = ARGS
isfile(shim) || error("shim not found: $shim")
isfile(joinpath(source, "LICENSE.txt")) || error("liboqs source/LICENSE.txt not found: $source")
source_commit = readchomp(`git -C $source rev-parse HEAD`)
source_commit == "53cad902c0e2b9104de2497c0cf2c86d1f6a2b83" || error("unexpected liboqs 0.17.0 source commit: $source_commit")
platform = parse(Platform, platform_name)
platform_os = Pkg.BinaryPlatforms.os(platform)
expected_ext = platform_os == "windows" ? "dll" : platform_os == "macos" ? "dylib" : "so"
basename(shim) == "liboqsjulia.$expected_ext" || error("unexpected shim name: $shim")

mkpath(output_dir)
filename = "liboqsjulia-liboqs-0.17.0-$platform_name.tar.gz"
tarball = joinpath(output_dir, filename)
metadata = joinpath(output_dir, "$filename.toml")
hash = create_artifact() do root
    libdir = joinpath(root, platform_os == "windows" ? "bin" : "lib")
    mkpath(libdir)
    cp(shim, joinpath(libdir, basename(shim)))

    own_license = joinpath(@__DIR__, "..", "LICENSE")
    mkpath(joinpath(root, "share", "licenses", "liboqsjulia"))
    cp(own_license, joinpath(root, "share", "licenses", "liboqsjulia", "LICENSE"))
    license_root = joinpath(root, "share", "licenses", "liboqs")
    mkpath(license_root)
    cp(joinpath(source, "LICENSE.txt"), joinpath(license_root, "LICENSE.txt"); force=true)
    for (directory, _, files) in walkdir(source)
        occursin(r"(^|/)(build|\.git)(/|$)", replace(relpath(directory, source), '\\' => '/')) && continue
        for name in files
            occursin(r"^(LICENSE|LICENCE|COPYING|NOTICE)([.\-_].*)?$"i, name) || continue
            path = joinpath(directory, name)
            destination = joinpath(license_root, relpath(path, source))
            mkpath(dirname(destination))
            cp(path, destination; force=true)
        end
    end
end
sha256 = archive_artifact(hash, tarball)
open(metadata, "w") do io
    TOML.print(io, Dict(
        "triplet" => platform_name,
        "tarball" => filename,
        "git-tree-sha1" => bytes2hex(hash.bytes),
        "sha256" => sha256,
        "liboqs-version" => "0.17.0",
        "liboqs-source-commit" => source_commit,
    ); sorted=true)
end
println("Packaged $tarball")
println("Metadata $metadata")
