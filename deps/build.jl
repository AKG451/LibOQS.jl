using Libdl
using liboqs_jll

project = normpath(joinpath(@__DIR__, ".."))
build = joinpath(project, "build", "jll-shim")
include_dir = joinpath(liboqs_jll.artifact_dir, "include")
library = liboqs_jll.liboqs_path

run(`cmake -S $project -B $build -DOQS_INCLUDE_DIR=$include_dir -DOQS_LIBRARY=$library`)
run(`cmake --build $build --config Release --parallel 2`)
run(`ctest --test-dir $build -C Release --output-on-failure`)

filename = "liboqsjulia.$(Libdl.dlext)"
source = joinpath(build, filename)
if !isfile(source)
    source = joinpath(build, "Release", filename)
end
isfile(source) || error("built liboqs-julia shim not found: $filename")
cp(source, joinpath(@__DIR__, filename); force=true)
println("Installed ", joinpath(@__DIR__, filename), " using liboqs_jll ", liboqs_jll.liboqs_path)
