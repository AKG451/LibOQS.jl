using Test, LibOQS

length(ARGS) == 1 || error("usage: native_rng.jl /path/to/test_rng shared library")
library = abspath(ARGS[1])
@testset "native RNG callback" begin
    @test isnothing(set_native_random_source!(library, :oqsjulia_test_rng))
    @test randombytes(32) == fill(UInt8(0x5a), 32)
    @test isnothing(set_random_source!("system"))
    algorithm = KEM("ML-KEM-768")
    try
        @test_throws ArgumentError set_native_random_source!(library, :oqsjulia_test_rng)
    finally
        close(algorithm)
    end
end
