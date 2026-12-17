#!/usr/bin/env julia

# Run after uploading all native tarballs to a GitHub release owned by AKG451.
using Pkg.Artifacts, Pkg.BinaryPlatforms, SHA, TOML

length(ARGS) in (2, 3) || error("usage: julia scripts/generate-artifacts.jl DOWNLOAD_DIR RELEASE_TAG [--allow-partial]")
partial = length(ARGS) == 3 && ARGS[3] == "--allow-partial"
length(ARGS) == 2 || partial || error("unknown option: $(ARGS[3])")
directory, tag = ARGS[1:2]
occursin(r"^[A-Za-z0-9][A-Za-z0-9._-]*$", tag) || error("invalid release tag: $tag")
metadata_files = sort(filter(name -> endswith(name, ".tar.gz.toml"), readdir(directory)))
isempty(metadata_files) && error("no .tar.gz.toml metadata files found in $directory")
required = Set(("x86_64-linux-gnu", "x86_64-apple-darwin", "aarch64-apple-darwin", "x86_64-w64-mingw32"))
found = Set(TOML.parsefile(joinpath(directory, name))["triplet"] for name in metadata_files)
length(found) == length(metadata_files) || error("duplicate platform metadata in $directory")
partial || found == required || error("expected metadata for all four release platforms; found $(join(sort!(collect(found)), ", "))")
issubset(found, required) || error("unexpected platform metadata in $directory")
manifest = joinpath(@__DIR__, "..", "Artifacts.toml")
isfile(manifest) && error("$manifest already exists; review or remove it before regenerating")

try
    for name in metadata_files
        item = TOML.parsefile(joinpath(directory, name))
        item["liboqs-version"] == "0.17.0" || error("unexpected liboqs version in $name")
        item["liboqs-source-commit"] == "53cad902c0e2b9104de2497c0cf2c86d1f6a2b83" || error("unexpected liboqs source commit in $name")
        tarball = item["tarball"]
        basename(tarball) == tarball || error("tarball must be a filename in $name")
        tarball == chopsuffix(name, ".toml") || error("metadata/tarball name mismatch in $name")
        path = joinpath(directory, tarball)
        isfile(path) || error("missing $path")
        actual = open(sha256, path) |> bytes2hex
        actual == item["sha256"] || error("SHA256 mismatch for $path")
        platform = parse(Platform, item["triplet"])
        hash = Base.SHA1(hex2bytes(item["git-tree-sha1"]))
        url = "https://github.com/AKG451/liboqs-julia/releases/download/$tag/$tarball"
        bind_artifact!(manifest, "liboqsjulia_native", hash;
                       platform=platform, download_info=[(url, actual)])
    end
catch
    rm(manifest; force=true)
    rethrow()
end
println("Wrote $manifest for $(length(metadata_files)) platform(s). Review it before committing.")
