using Documenter, LibOQS

makedocs(
    modules=[LibOQS],
    sitename="LibOQS.jl",
    format=Documenter.HTML(
        prettyurls=get(ENV, "CI", "false") == "true",
        edit_link="main",
    ),
    checkdocs=:none,
    pages=[
        "Home" => "index.md",
        "KEMs" => "kem.md",
        "Signatures" => "signatures.md",
        "Stateful signatures" => "stateful.md",
        "Algorithms" => "algorithms.md",
        "Randomness" => "randomness.md",
        "Memory and ownership" => "memory.md",
        "API coverage" => "coverage.md",
        "Development" => "development.md",
    ],
)
