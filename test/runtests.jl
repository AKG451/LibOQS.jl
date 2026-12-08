using Test, LibOQS

@testset "discovery" begin
    @test !isempty(version())
    @test "ML-KEM-768" in algorithms(:kem)
    @test "ML-DSA-65" in algorithms(:signature)
    @test all(in(algorithms(:kem; enabled=false)), algorithms(:kem))
    @test_throws ArgumentError algorithms(:unknown)
    @test_throws ArgumentError KEM("nonexistent")
    disabled = setdiff(algorithms(:kem; enabled=false), algorithms(:kem))
    if !isempty(disabled)
        @test_throws ArgumentError KEM(first(disabled))
    end
end

@testset "KEM" begin
    k = KEM("ML-KEM-768")
    m = metadata(k)
    @test m.public_key_bytes > 0
    pk, sk = keypair(k)
    @test length(pk) == m.public_key_bytes
    @test length(sk) == m.secret_key_bytes
    @test_throws ArgumentError encapsulate(k, pk[1:end-1])
    @test_throws ArgumentError encapsulate(k, [pk; 0x00])
    ct, sender = encapsulate(k, pk)
    @test length(ct) == m.ciphertext_bytes
    @test_throws ArgumentError decapsulate(k, ct[1:end-1], sk)
    short_key = SecretBytes(m.secret_key_bytes - 1)
    @test_throws ArgumentError decapsulate(k, ct, short_key)
    close(short_key)
    receiver = decapsulate(k, ct, sk)
    @test secretequal(sender, receiver)
    @test copy(sender) == copy(receiver)
    close(sender); close(receiver); close(sk); close(k)
    close(sender); close(sk); close(k)
    @test !isopen(sender) && !isopen(k)
    @test_throws ArgumentError copy(sender)
    @test_throws ArgumentError keypair(k)
end

@testset "signatures" begin
    s = Signature("ML-DSA-65")
    m = metadata(s)
    pk, sk = keypair(s)
    message = UInt8[0x68, 0x69]
    signature = sign(s, message, sk)
    @test 0 < length(signature) <= m.maximum_signature_bytes
    @test verify(s, message, signature, pk)
    @test !verify(s, UInt8[0x68], signature, pk)
    changed = copy(signature); changed[1] = xor(changed[1], 0x01)
    @test !verify(s, message, changed, pk)
    @test_throws ArgumentError verify(s, message, signature, pk[1:end-1])
    short_key = SecretBytes(m.secret_key_bytes - 1)
    @test_throws ArgumentError sign(s, message, short_key)
    close(short_key)
    @test verify(s, "hi", signature, pk)
    close(sk); close(s)
    @test_throws ArgumentError sign(s, message, sk)
end

@testset "independent handles" begin
    tasks = [Threads.@spawn begin
        k = KEM("ML-KEM-768")
        try
            pk, sk = keypair(k)
            try
                ct, a = encapsulate(k, pk)
                b = decapsulate(k, ct, sk)
                try
                    secretequal(a, b)
                finally
                    close(a); close(b)
                end
            finally
                close(sk)
            end
        finally
            close(k)
        end
    end for _ in 1:4]
    @test all(fetch, tasks)
end
