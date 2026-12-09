using Test, LibOQS

@testset "randomness" begin
    @test isnothing(set_random_source!("system"))
    @test_throws ArgumentError set_random_source!("not-a-liboqs-rng")
    @test isempty(randombytes(0))
    @test length(randombytes(32)) == 32
    @test_throws ArgumentError randombytes(-1)
    secret = randomsecret(32)
    @test length(secret) == 32
    close(secret)
    @test !isopen(secret)
    copied = UInt8[0x01, 0x02, 0x03]
    @test memcleanse!(copied) === copied
    @test all(iszero, copied)
end

@testset "discovery" begin
    @test !isempty(version())
    @test "ML-KEM-768" in algorithms(:kem)
    @test "ML-DSA-65" in algorithms(:signature)
    @test all(in(algorithms(:kem; enabled=false)), algorithms(:kem))
    @test !isempty(algorithms(:stateful_signature; enabled=false))
    @test all(in(algorithms(:stateful_signature; enabled=false)), algorithms(:stateful_signature))
    @test_throws ArgumentError algorithms(:unknown)
    @test_throws ArgumentError KEM("nonexistent")
    disabled = setdiff(algorithms(:kem; enabled=false), algorithms(:kem))
    if !isempty(disabled)
        @test_throws ArgumentError KEM(first(disabled))
    end
end

@testset "stateful signature discovery" begin
    names = algorithms(:stateful_signature)
    if isempty(names)
        @test_throws ArgumentError StatefulSignature(first(algorithms(:stateful_signature; enabled=false)))
    else
        s = StatefulSignature(first(names))
        try
            m = metadata(s)
            @test m.public_key_bytes > 0
            @test m.maximum_signature_bytes > 0
            @test_throws ArgumentError verify(s, UInt8[], UInt8[], UInt8[])
            if m.supports_keygen_and_sign
                saved = Ref{Union{Nothing,Vector{UInt8}}}(nothing)
                allow_save = Ref(true)
                guard = ReentrantLock()
                store = StatefulKeyStore(
                    transaction=f -> lock(f, guard),
                    load=() -> SecretBytes(something(saved[])),
                    save=state -> begin
                        allow_save[] || error("test store rejected advanced state")
                        previous = saved[]
                        saved[] = copy(state)
                        previous === nothing || memcleanse!(previous)
                    end,
                )
                try
                    public_key = create_stateful_key!(s, store)
                    before = remaining_signatures(s, store)
                    @test total_signatures(s, store) >= before > 1
                    signature = sign(s, "stateful test", store)
                    @test verify(s, "stateful test", signature, public_key)
                    @test !verify(s, "different", signature, public_key)
                    @test remaining_signatures(s, store) == before - 1
                    second_signature = sign(s, "stateful second", store)
                    @test verify(s, "stateful second", second_signature, public_key)
                    @test signature != second_signature
                    @test remaining_signatures(s, store) == before - 2
                    allow_save[] = false
                    @test_throws ErrorException sign(s, "rejected state", store)
                    @test remaining_signatures(s, store) == before - 2
                finally
                    saved[] === nothing || memcleanse!(saved[])
                end
            else
                placeholder = StatefulKeyStore(transaction=identity, load=() -> error("unused"), save=_ -> error("unused"))
                @test_throws ArgumentError create_stateful_key!(s, placeholder)
            end
        finally
            close(s)
        end
        @test !isopen(s)
    end
end

@testset "KEM" begin
    k = KEM("ML-KEM-768")
    @test_throws ArgumentError set_random_source!("system")
    m = metadata(k)
    @test m.public_key_bytes > 0
    pk, sk = keypair(k)
    @test length(pk) == m.public_key_bytes
    @test length(sk) == m.secret_key_bytes
    @test m.supports_seeded_keypair && m.supports_seeded_encapsulation
    if "BIKE-L1" in algorithms(:kem)
        unseeded = KEM("BIKE-L1")
        try
            unseeded_info = metadata(unseeded)
            @test unseeded_info.keypair_seed_bytes == 0
            @test unseeded_info.encapsulation_seed_bytes == 0
            @test !unseeded_info.supports_seeded_keypair
            @test !unseeded_info.supports_seeded_encapsulation
            @test_throws ArgumentError keypair(unseeded; seed=UInt8[])
        finally
            close(unseeded)
        end
    end
    key_seed = SecretBytes(fill(UInt8(0x42), m.keypair_seed_bytes))
    seeded_pk1, seeded_sk1 = keypair(k; seed=key_seed)
    seeded_pk2, seeded_sk2 = keypair(k; seed=key_seed)
    @test seeded_pk1 == seeded_pk2
    @test secretequal(seeded_sk1, seeded_sk2)
    @test_throws ArgumentError keypair(k; seed=zeros(UInt8, m.keypair_seed_bytes - 1))
    enc_seed = SecretBytes(fill(UInt8(0x24), m.encapsulation_seed_bytes))
    seeded_ct1, seeded_ss1 = encapsulate(k, seeded_pk1; seed=enc_seed)
    seeded_ct2, seeded_ss2 = encapsulate(k, seeded_pk1; seed=enc_seed)
    @test seeded_ct1 == seeded_ct2
    @test secretequal(seeded_ss1, seeded_ss2)
    @test_throws ArgumentError encapsulate(k, seeded_pk1; seed=zeros(UInt8, m.encapsulation_seed_bytes - 1))
    seeded_receiver = decapsulate(k, seeded_ct1, seeded_sk1)
    @test secretequal(seeded_ss1, seeded_receiver)
    for secret in (key_seed, seeded_sk1, seeded_sk2, enc_seed, seeded_ss1, seeded_ss2, seeded_receiver)
        close(secret)
    end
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
    empty_context = sign(s, UInt8[], sk; context="")
    @test verify(s, UInt8[], empty_context, pk; context="")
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

@testset "ML-DSA external-mu when available" begin
    name = "ML-DSA-65-extmu"
    if name in algorithms(:signature)
        scheme = Signature(name)
        try
            pk, sk = keypair(scheme)
            try
                mu = zeros(UInt8, 64) # API exercise; protocols must compute mu per FIPS 204.
                signature = sign(scheme, mu, sk)
                @test verify(scheme, mu, signature, pk)
                mu[1] = 0x01
                @test !verify(scheme, mu, signature, pk)
                @test_throws ArgumentError sign(scheme, UInt8[0x00], sk)
                @test_throws ArgumentError verify(scheme, UInt8[0x00], signature, pk)
            finally
                close(sk)
            end
        finally
            close(scheme)
        end
    end
end
