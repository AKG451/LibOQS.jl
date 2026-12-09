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
    saved = copy(sk)
    restored = SecretBytes(saved)
    fill!(saved, 0x00)
    restored_secret = decapsulate(k, ct, restored)
    @test secretequal(sender, restored_secret)
    close(restored_secret); close(restored)
    close(sender); close(receiver); close(sk); close(k)
    close(sender); close(sk); close(k)
    @test !isopen(sender) && !isopen(k)
    @test_throws ArgumentError copy(sender)
    @test_throws ArgumentError keypair(k)
    @test_throws ArgumentError deepcopy(k)
end

@testset "signatures" begin
    s = Signature("ML-DSA-65")
    m = metadata(s)
    @test m.supports_context
    pk, sk = keypair(s)
    message = UInt8[0x68, 0x69]
    signature = sign(s, message, sk)
    @test 0 < length(signature) <= m.maximum_signature_bytes
    @test verify(s, message, signature, pk)
    @test !verify(s, UInt8[0x68], signature, pk)
    changed = copy(signature); changed[1] = xor(changed[1], 0x01)
    @test !verify(s, message, changed, pk)
    @test !verify(s, message, UInt8[], pk)
    @test_throws ArgumentError verify(s, message, zeros(UInt8, m.maximum_signature_bytes + 1), pk)
    @test_throws ArgumentError verify(s, message, signature, pk[1:end-1])
    short_key = SecretBytes(m.secret_key_bytes - 1)
    @test_throws ArgumentError sign(s, message, short_key)
    close(short_key)
    @test verify(s, "hi", signature, pk)
    empty_signature = sign(s, UInt8[], sk)
    @test verify(s, UInt8[], empty_signature, pk)
    contextual = sign(s, message, sk; context="liboqs-julia")
    @test verify(s, message, contextual, pk; context="liboqs-julia")
    @test !verify(s, message, contextual, pk; context="other")
    @test !verify(s, message, contextual, pk)
    @test_throws ArgumentError sign(s, message, sk; context=zeros(UInt8, 256))
    @test_throws ArgumentError verify(s, message, contextual, pk; context=42)
    saved = copy(sk)
    restored = SecretBytes(saved)
    fill!(saved, 0x00)
    @test verify(s, message, sign(s, message, restored), pk)
    close(restored)
    close(sk); close(s)
    @test_throws ArgumentError sign(s, message, sk)
    @test_throws ArgumentError deepcopy(sk)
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

@testset "additional enabled algorithms" begin
    for name in ("ML-KEM-512", "ML-KEM-1024", "BIKE-L1", "HQC-1", "FrodoKEM-640-SHAKE", "sntrup761")
        name in algorithms(:kem) || continue
        k = KEM(name)
        try
            pk, sk = keypair(k)
            try
                ct, a = encapsulate(k, pk)
                b = decapsulate(k, ct, sk)
                try
                    @test secretequal(a, b)
                finally
                    close(a); close(b)
                end
            finally
                close(sk)
            end
        finally
            close(k)
        end
    end
    for name in ("ML-DSA-44", "ML-DSA-87", "Falcon-512", "Falcon-padded-512", "MAYO-1", "SLH_DSA_PURE_SHA2_128S")
        name in algorithms(:signature) || continue
        scheme = Signature(name)
        try
            pk, sk = keypair(scheme)
            try
                msg = UInt8[0x00, 0xff, 0x42]
                signature = sign(scheme, msg, sk)
                @test 0 < length(signature) <= metadata(scheme).maximum_signature_bytes
                @test verify(scheme, msg, signature, pk)
                @test !verify(scheme, UInt8[0x00, 0xff], signature, pk)
                @test !verify(scheme, msg, UInt8[], pk)
                if !metadata(scheme).supports_context
                    @test_throws ArgumentError sign(scheme, msg, sk; context="domain")
                end
            finally
                close(sk)
            end
        finally
            close(scheme)
        end
    end
end
