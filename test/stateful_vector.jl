using Test, LibOQS

length(ARGS) == 1 || error("usage: julia --project=. test/stateful_vector.jl /path/to/vector-dir")
directory = only(ARGS)
public_key = read(joinpath(directory, "public_key.bin"))
signature = read(joinpath(directory, "signature.bin"))
message = read(joinpath(directory, "message.bin"))

@testset "XMSS stateful verification vector" begin
    scheme = StatefulSignature("XMSS-SHA2_10_256")
    try
        @test verify(scheme, message, signature, public_key)
        altered = copy(message)
        altered[1] = xor(altered[1], 0x01)
        @test !verify(scheme, altered, signature, public_key)
        @test_throws ArgumentError verify(scheme, message, signature, public_key[1:end-1])
    finally
        close(scheme)
    end
end
