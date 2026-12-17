module LibOQS

using Artifacts, Libdl
import Base: close, isopen, length, copy, sign

export KEM, Signature, StatefulSignature, SecretBytes, OQSError, algorithms, version, metadata,
       keypair, encapsulate, decapsulate, sign, verify, secretequal,
       randombytes, randomsecret, set_random_source!, set_native_random_source!, memcleanse!,
       StatefulKeyStore, create_stateful_key!, remaining_signatures, total_signatures

const _lib = Ref{Ptr{Cvoid}}(C_NULL)
const _rng_guard = ReentrantLock()
const _rng_frozen = Ref(false)
const _rng_libraries = Ptr{Cvoid}[]
const _KEM = Cint(1)
const _SIG = Cint(2)
const _STFL = Cint(3)
_symbol(name::Symbol) = Libdl.dlsym(_lib[], name)

struct OQSError <: Exception
    operation::String
    status::Int
end
Base.showerror(io::IO, e::OQSError) = print(io, "liboqs ", e.operation, " failed (status ", e.status, ")")

function __init__()
    path = get(ENV, "LIBOQS_JULIA_LIBRARY", "")
    if isempty(path)
        manifest = joinpath(@__DIR__, "..", "Artifacts.toml")
        if isfile(manifest)
            hash = Artifacts.artifact_hash("liboqsjulia_native", manifest)
            hash === nothing && error("No liboqs-julia binary is published for this platform")
            root = Artifacts.artifact_path(hash)
            path = joinpath(root, Sys.iswindows() ? "bin" : "lib", "liboqsjulia.$(Libdl.dlext)")
        else
            path = joinpath(@__DIR__, "..", "deps", "liboqsjulia.$(Libdl.dlext)")
        end
    end
    isfile(path) || error("liboqs-julia native shim not found at $path; instantiate artifacts with `julia --project=. -e 'using Pkg; Pkg.instantiate()'` or build locally with `Pkg.build()`")
    _lib[] = Libdl.dlopen(path)
    abi = ccall(_symbol(:oqsjulia_abi), Cint, ())
    abi == 8 || error("liboqs-julia native shim ABI $abi is unsupported; expected ABI 8; run `julia --project=. -e 'using Pkg; Pkg.build()'`")
    status = ccall(_symbol(:oqsjulia_init), Cint, ())
    if status != 0
        header = unsafe_string(ccall(_symbol(:oqsjulia_header_version), Cstring, ()))
        runtime = unsafe_string(ccall(_symbol(:oqsjulia_runtime_version), Cstring, ()))
        error("liboqs header/library version mismatch: shim built with $header, loaded $runtime")
    end
    _rng_frozen[] = false
end

"Clear an ordinary Julia byte vector in place using liboqs's cleanse primitive."
function memcleanse!(bytes::Vector{UInt8})
    _status(ccall(_symbol(:oqsjulia_memcleanse), Cint,
                  (Ptr{UInt8}, Csize_t), bytes, length(bytes)), "memory cleanse")
    bytes
end

"Return `n` bytes from liboqs's cryptographic random generator."
function randombytes(n::Integer)
    n >= 0 || throw(ArgumentError("random byte count must be nonnegative"))
    out = Vector{UInt8}(undef, n)
    lock(_rng_guard) do
        _status(ccall(_symbol(:oqsjulia_randombytes), Cint,
                      (Ptr{UInt8}, Csize_t), out, length(out)), "random byte generation")
    end
    out
end

"Return `n` cryptographically random bytes in native-owned secret memory."
function randomsecret(n::Integer)
    secret = SecretBytes(n)
    try
        lock(_rng_guard) do
            _with_secret(secret) do p
                _status(ccall(_symbol(:oqsjulia_randombytes), Cint,
                              (Ptr{UInt8}, Csize_t), p, secret.n), "secret random byte generation")
            end
        end
        secret
    catch
        close(secret)
        rethrow()
    end
end

"Select a built-in liboqs RNG before creating any algorithm handle."
function set_random_source!(name::AbstractString)
    lock(_rng_guard) do
        _rng_frozen[] && throw(ArgumentError("random source must be selected before creating an algorithm handle"))
        code = ccall(_symbol(:oqsjulia_rng_switch), Cint, (Cstring,), String(name))
        code == 0 || throw(ArgumentError("unsupported liboqs random source: $name"))
    end
    nothing
end

"Select a native C RNG callback from a shared library before creating algorithm handles."
function set_native_random_source!(library_path::AbstractString, symbol::Symbol)
    lock(_rng_guard) do
        _rng_frozen[] && throw(ArgumentError("random source must be selected before creating an algorithm handle"))
        library = Libdl.dlopen(String(library_path))
        callback = try
            Libdl.dlsym(library, symbol)
        catch
            Libdl.dlclose(library)
            rethrow()
        end
        # Root the library for process lifetime: liboqs stores the function pointer globally.
        push!(_rng_libraries, library)
        _status(ccall(_symbol(:oqsjulia_rng_custom), Cint, (Ptr{Cvoid},), callback),
                "custom random source selection")
    end
    nothing
end

"Return the loaded liboqs version."
version() = unsafe_string(ccall(_symbol(:oqsjulia_runtime_version), Cstring, ()))

function _kind(kind::Symbol)
    kind === :kem && return _KEM
    kind === :signature && return _SIG
    kind === :stateful_signature && return _STFL
    throw(ArgumentError("kind must be :kem, :signature, or :stateful_signature"))
end

"Return liboqs algorithm names; `enabled=false` includes disabled algorithms."
function algorithms(kind::Symbol; enabled::Bool=true)
    k = _kind(kind)
    count = Int(ccall(_symbol(:oqsjulia_count), Cint, (Cint,), k))
    names = String[]
    for i in 0:count-1
        p = ccall(_symbol(:oqsjulia_identifier), Cstring, (Cint, Csize_t), k, i)
        p == C_NULL && continue
        name = unsafe_string(p)
        if !enabled || ccall(_symbol(:oqsjulia_enabled), Cint, (Cint, Cstring), k, name) != 0
            push!(names, name)
        end
    end
    names
end

abstract type AbstractAlgorithm end

mutable struct KEM <: AbstractAlgorithm
    ptr::Ptr{Cvoid}
    name::String
    guard::ReentrantLock
end

mutable struct Signature <: AbstractAlgorithm
    ptr::Ptr{Cvoid}
    name::String
    guard::ReentrantLock
end

"A stateful signature algorithm handle. Verification is available when enabled by liboqs."
mutable struct StatefulSignature <: AbstractAlgorithm
    ptr::Ptr{Cvoid}
    name::String
    guard::ReentrantLock
end

_kind(::KEM) = _KEM
_kind(::Signature) = _SIG
_kind(::StatefulSignature) = _STFL

function _new(::Type{T}, name::AbstractString, kind::Cint) where T<:AbstractAlgorithm
    s = String(name)
    symbol = kind == _KEM ? :kem : kind == _SIG ? :signature : :stateful_signature
    s in algorithms(symbol; enabled=false) ||
        throw(ArgumentError("unknown liboqs algorithm: $s"))
    ccall(_symbol(:oqsjulia_enabled), Cint, (Cint, Cstring), kind, s) != 0 ||
        throw(ArgumentError("liboqs algorithm is disabled in this build: $s"))
    p = lock(_rng_guard) do
        _rng_frozen[] = true
        ccall(_symbol(:oqsjulia_new), Ptr{Cvoid}, (Cint, Cstring), kind, s)
    end
    p == C_NULL && throw(OQSError("create $s", -3))
    obj = T(p, s, ReentrantLock())
    finalizer(close, obj)
    obj
end

"Open a liboqs key encapsulation algorithm by its exact name."
KEM(name::AbstractString) = _new(KEM, name, _KEM)
"Open a liboqs stateless signature algorithm by its exact name."
Signature(name::AbstractString) = _new(Signature, name, _SIG)
"Open a stateful signature algorithm enabled by the linked liboqs build."
StatefulSignature(name::AbstractString) = _new(StatefulSignature, name, _STFL)

function close(x::AbstractAlgorithm)
    lock(x.guard) do
        if x.ptr != C_NULL
            ccall(_symbol(:oqsjulia_free), Cvoid, (Cint, Ptr{Cvoid}), _kind(x), x.ptr)
            x.ptr = C_NULL
        end
    end
    nothing
end
isopen(x::AbstractAlgorithm) = lock(x.guard) do
    x.ptr != C_NULL
end
Base.show(io::IO, x::AbstractAlgorithm) =
    print(io, nameof(typeof(x)), "(\"", x.name, "\", ", isopen(x) ? "open" : "closed", ")")

function _with_handle(f, x::AbstractAlgorithm)
    lock(x.guard) do
        x.ptr == C_NULL && throw(ArgumentError("$(typeof(x)) handle is closed"))
        f(x.ptr)
    end
end

function _size(x::AbstractAlgorithm, field::Int)
    _with_handle(x) do p
        Int(ccall(_symbol(:oqsjulia_size), Csize_t,
                  (Cint, Ptr{Cvoid}, Cint), _kind(x), p, field))
    end
end

"Return a named tuple of liboqs-reported sizes and algorithm properties."
function metadata(x::KEM)
    _with_handle(x) do p
        size(f) = Int(ccall(_symbol(:oqsjulia_size), Csize_t, (Cint, Ptr{Cvoid}, Cint), _KEM, p, f))
        flag(f) = Int(ccall(_symbol(:oqsjulia_flag), Cint, (Cint, Ptr{Cvoid}, Cint), _KEM, p, f))
        av = unsafe_string(ccall(_symbol(:oqsjulia_alg_version), Cstring, (Cint, Ptr{Cvoid}), _KEM, p))
        (name=x.name, algorithm_version=av, claimed_nist_level=flag(1), ind_cca=flag(2) != 0,
         public_key_bytes=size(1), secret_key_bytes=size(2), ciphertext_bytes=size(3), shared_secret_bytes=size(4),
         keypair_seed_bytes=size(5), encapsulation_seed_bytes=size(6),
         supports_seeded_keypair=flag(3) != 0 && size(5) > 0,
         supports_seeded_encapsulation=flag(4) != 0 && size(6) > 0)
    end
end
function metadata(x::Signature)
    _with_handle(x) do p
        size(f) = Int(ccall(_symbol(:oqsjulia_size), Csize_t, (Cint, Ptr{Cvoid}, Cint), _SIG, p, f))
        flag(f) = Int(ccall(_symbol(:oqsjulia_flag), Cint, (Cint, Ptr{Cvoid}, Cint), _SIG, p, f))
        av = unsafe_string(ccall(_symbol(:oqsjulia_alg_version), Cstring, (Cint, Ptr{Cvoid}), _SIG, p))
        (name=x.name, algorithm_version=av, claimed_nist_level=flag(1), euf_cma=flag(2) != 0,
         suf_cma=flag(3) != 0, supports_context=flag(4) != 0,
         public_key_bytes=size(1), secret_key_bytes=size(2), maximum_signature_bytes=size(3))
    end
end
function metadata(x::StatefulSignature)
    _with_handle(x) do p
        size(f) = Int(ccall(_symbol(:oqsjulia_size), Csize_t, (Cint, Ptr{Cvoid}, Cint), _STFL, p, f))
        flag(f) = Int(ccall(_symbol(:oqsjulia_flag), Cint, (Cint, Ptr{Cvoid}, Cint), _STFL, p, f))
        av = unsafe_string(ccall(_symbol(:oqsjulia_alg_version), Cstring, (Cint, Ptr{Cvoid}), _STFL, p))
        (name=x.name, algorithm_version=av, euf_cma=flag(1) != 0, suf_cma=flag(2) != 0,
         supports_keygen_and_sign=flag(3) != 0, public_key_bytes=size(1),
         secret_key_bytes=size(2), maximum_signature_bytes=size(3))
    end
end

"Native-owned bytes cleared on `close`. `copy(secret)` makes an ordinary Julia array."
mutable struct SecretBytes
    ptr::Ptr{UInt8}
    n::Int
    guard::ReentrantLock
end
function SecretBytes(n::Integer)
    n > 0 || throw(ArgumentError("secret length must be positive"))
    p = ccall(_symbol(:oqsjulia_secret_new), Ptr{UInt8}, (Csize_t,), n)
    p == C_NULL && throw(OutOfMemoryError())
    secret = SecretBytes(p, Int(n), ReentrantLock())
    finalizer(close, secret)
    secret
end
"Copy existing key material into native-owned memory. The input array remains the caller's responsibility."
function SecretBytes(bytes::AbstractVector{UInt8})
    secret = SecretBytes(length(bytes))
    try
        for (i, byte) in enumerate(bytes)
            unsafe_store!(secret.ptr, byte, i)
        end
        secret
    catch
        close(secret)
        rethrow()
    end
end
function _adopt_secret(ptr::Ptr{UInt8}, n::Integer)
    ptr != C_NULL && n > 0 || throw(OQSError("adopt native secret", -3))
    secret = SecretBytes(ptr, Int(n), ReentrantLock())
    finalizer(close, secret)
    secret
end
function close(s::SecretBytes)
    lock(s.guard) do
        if s.ptr != C_NULL
            ccall(_symbol(:oqsjulia_secret_free), Cvoid, (Ptr{UInt8}, Csize_t), s.ptr, s.n)
            s.ptr = C_NULL
        end
    end
    nothing
end
isopen(s::SecretBytes) = lock(s.guard) do
    s.ptr != C_NULL
end
length(s::SecretBytes) = s.n
Base.show(io::IO, s::SecretBytes) =
    print(io, "SecretBytes(", s.n, " bytes, ", isopen(s) ? "open" : "closed", ")")
function _with_secret(f, s::SecretBytes)
    lock(s.guard) do
        s.ptr == C_NULL && throw(ArgumentError("secret is closed"))
        f(s.ptr)
    end
end
function copy(s::SecretBytes)
    _with_secret(s) do p
        out = Vector{UInt8}(undef, s.n)
        GC.@preserve out begin
            unsafe_copyto!(pointer(out), p, s.n)
        end
        out
    end
end
Base.deepcopy_internal(::SecretBytes, ::IdDict) =
    throw(ArgumentError("SecretBytes cannot be deep-copied; use copy(secret) to create an ordinary byte array"))
Base.deepcopy_internal(::AbstractAlgorithm, ::IdDict) =
    throw(ArgumentError("native algorithm handles cannot be deep-copied"))
"Compare two open secrets in constant time when lengths match."
function secretequal(a::SecretBytes, b::SecretBytes)
    a === b && return _with_secret(_ -> true, a)
    first, second = objectid(a) < objectid(b) ? (a, b) : (b, a)
    lock(first.guard) do
        lock(second.guard) do
            (a.ptr == C_NULL || b.ptr == C_NULL) && throw(ArgumentError("secret is closed"))
            a.n == b.n || return false
            ccall(_symbol(:oqsjulia_secret_equal), Cint,
                  (Ptr{UInt8}, Ptr{UInt8}, Csize_t), a.ptr, b.ptr, a.n) == 1
        end
    end
end

function _check(actual::Integer, expected::Integer, what::AbstractString)
    actual == expected || throw(ArgumentError("$what must be $expected bytes; got $actual"))
end
function _status(code::Integer, operation::String)
    code == 0 && return nothing
    code == -2 && throw(ArgumentError("invalid buffer length in $operation"))
    code == -5 && throw(ArgumentError("this signature algorithm does not support a context string"))
    code == -6 && throw(ArgumentError("this KEM does not support the requested seeded operation"))
    throw(OQSError(operation, code))
end

function _context_bytes(context)
    context === nothing && return nothing
    bytes = if context isa AbstractString
        Vector{UInt8}(codeunits(context))
    elseif context isa AbstractVector{UInt8}
        Vector{UInt8}(context)
    else
        throw(ArgumentError("context must be a byte vector, UTF-8 string, or nothing"))
    end
    length(bytes) <= 255 || throw(ArgumentError("context must be at most 255 bytes"))
    bytes
end

function _with_seed(f, seed, expected::Int)
    expected > 0 || throw(ArgumentError("this KEM does not support a seed for this operation"))
    if seed isa SecretBytes
        _check(length(seed), expected, "seed")
        return _with_secret(p -> f(p, seed.n), seed)
    elseif seed isa AbstractVector{UInt8}
        _check(length(seed), expected, "seed")
        temporary = SecretBytes(seed)
        try
            return _with_secret(p -> f(p, temporary.n), temporary)
        finally
            close(temporary)
        end
    end
    throw(ArgumentError("seed must be SecretBytes or a byte vector"))
end

"Generate a KEM key pair. `seed` enables deterministic generation where liboqs supports it."
function keypair(k::KEM; seed=nothing)
    _with_handle(k) do p
        pk = Vector{UInt8}(undef, _size(k, 1))
        sk = SecretBytes(_size(k, 2))
        try
            _with_secret(sk) do q
                if seed === nothing
                    _status(ccall(_symbol(:oqsjulia_kem_keypair), Cint,
                                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                                  p, pk, length(pk), q, sk.n), "KEM keypair")
                else
                    _with_seed(seed, _size(k, 5)) do seed_ptr, seed_len
                        _status(ccall(_symbol(:oqsjulia_kem_keypair_seed), Cint,
                                      (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                                      p, pk, length(pk), q, sk.n, seed_ptr, seed_len), "seeded KEM keypair")
                    end
                end
            end
            (pk, sk)
        catch
            close(sk)
            rethrow()
        end
    end
end
function keypair(s::Signature)
    _with_handle(s) do p
        pk = Vector{UInt8}(undef, _size(s, 1))
        sk = SecretBytes(_size(s, 2))
        try
            _with_secret(sk) do q
                _status(ccall(_symbol(:oqsjulia_sig_keypair), Cint,
                              (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                              p, pk, length(pk), q, sk.n), "signature keypair")
            end
            (pk, sk)
        catch
            close(sk)
            rethrow()
        end
    end
end

"Encapsulate to a public key. `seed` enables deterministic encapsulation where supported."
function encapsulate(k::KEM, public_key::AbstractVector{UInt8}; seed=nothing)
    _with_handle(k) do p
        _check(length(public_key), _size(k, 1), "public key")
        pk = Vector{UInt8}(public_key)
        ct = Vector{UInt8}(undef, _size(k, 3))
        ss = SecretBytes(_size(k, 4))
        try
            _with_secret(ss) do q
                if seed === nothing
                    _status(ccall(_symbol(:oqsjulia_kem_encaps), Cint,
                                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                                  p, ct, length(ct), q, ss.n, pk, length(pk)), "KEM encapsulation")
                else
                    _with_seed(seed, _size(k, 6)) do seed_ptr, seed_len
                        _status(ccall(_symbol(:oqsjulia_kem_encaps_seed), Cint,
                                      (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                                      p, ct, length(ct), q, ss.n, pk, length(pk), seed_ptr, seed_len), "seeded KEM encapsulation")
                    end
                end
            end
            (ct, ss)
        catch
            close(ss)
            rethrow()
        end
    end
end
function decapsulate(k::KEM, ciphertext::AbstractVector{UInt8}, secret_key::SecretBytes)
    _with_handle(k) do p
        _check(length(ciphertext), _size(k, 3), "ciphertext")
        ct = Vector{UInt8}(ciphertext)
        _with_secret(secret_key) do sk
            _check(secret_key.n, _size(k, 2), "secret key")
            ss = SecretBytes(_size(k, 4))
            try
                _with_secret(ss) do q
                    _status(ccall(_symbol(:oqsjulia_kem_decaps), Cint,
                                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                                  p, q, ss.n, ct, length(ct), sk, secret_key.n), "KEM decapsulation")
                end
                ss
            catch
                close(ss)
                rethrow()
            end
        end
    end
end

function sign(s::Signature, message::AbstractVector{UInt8}, secret_key::SecretBytes; context=nothing)
    _with_handle(s) do p
        msg = Vector{UInt8}(message)
        ctx = _context_bytes(context)
        _with_secret(secret_key) do sk
            _check(secret_key.n, _size(s, 2), "secret key")
            sig = Vector{UInt8}(undef, _size(s, 3))
            actual = Ref{Csize_t}(0)
            code = if ctx === nothing
                ccall(_symbol(:oqsjulia_sig_sign), Cint,
                      (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ref{Csize_t}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                      p, sig, length(sig), actual, msg, length(msg), sk, secret_key.n)
            else
                ccall(_symbol(:oqsjulia_sig_sign_ctx), Cint,
                      (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ref{Csize_t}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                      p, sig, length(sig), actual, msg, length(msg), ctx, length(ctx), sk, secret_key.n)
            end
            _status(code, "signing")
            resize!(sig, Int(actual[]))
            sig
        end
    end
end
sign(s::Signature, message::AbstractString, secret_key::SecretBytes; context=nothing) =
    sign(s, Vector{UInt8}(codeunits(message)), secret_key; context)

function verify(s::Signature, message::AbstractVector{UInt8}, signature::AbstractVector{UInt8}, public_key::AbstractVector{UInt8}; context=nothing)
    _with_handle(s) do p
        _check(length(public_key), _size(s, 1), "public key")
        length(signature) <= _size(s, 3) || throw(ArgumentError("signature exceeds maximum length"))
        msg, sig, pk = Vector{UInt8}(message), Vector{UInt8}(signature), Vector{UInt8}(public_key)
        ctx = _context_bytes(context)
        code = if ctx === nothing
            ccall(_symbol(:oqsjulia_sig_verify), Cint,
                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                  p, msg, length(msg), sig, length(sig), pk, length(pk))
        else
            ccall(_symbol(:oqsjulia_sig_verify_ctx), Cint,
                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                  p, msg, length(msg), sig, length(sig), ctx, length(ctx), pk, length(pk))
        end
        code == -4 && return false
        _status(code, "verification")
        true
    end
end
verify(s::Signature, message::AbstractString, signature::AbstractVector{UInt8}, public_key::AbstractVector{UInt8}; context=nothing) =
    verify(s, Vector{UInt8}(codeunits(message)), signature, public_key; context)

"Verify a stateful signature with a liboqs build that enables its algorithm."
function verify(s::StatefulSignature, message::AbstractVector{UInt8}, signature::AbstractVector{UInt8}, public_key::AbstractVector{UInt8})
    _with_handle(s) do p
        _check(length(public_key), _size(s, 1), "public key")
        length(signature) <= _size(s, 3) || throw(ArgumentError("signature exceeds maximum length"))
        msg, sig, pk = Vector{UInt8}(message), Vector{UInt8}(signature), Vector{UInt8}(public_key)
        code = ccall(_symbol(:oqsjulia_stfl_verify), Cint,
                     (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t, Ptr{UInt8}, Csize_t),
                     p, msg, length(msg), sig, length(sig), pk, length(pk))
        code == -4 && return false
        _status(code, "stateful signature verification")
        true
    end
end
verify(s::StatefulSignature, message::AbstractString, signature::AbstractVector{UInt8}, public_key::AbstractVector{UInt8}) =
    verify(s, Vector{UInt8}(codeunits(message)), signature, public_key)

"A caller-managed durable stateful-key backend. `transaction(f)` must hold an exclusive lock while `f` runs."
struct StatefulKeyStore{T,L,S}
    transaction::T
    load::L
    save::S
end
StatefulKeyStore(; transaction, load, save) = StatefulKeyStore(transaction, load, save)

function _require_stateful_signing(s::StatefulSignature, p)
    ccall(_symbol(:oqsjulia_flag), Cint, (Cint, Ptr{Cvoid}, Cint), _STFL, p, 3) == 1 ||
        throw(ArgumentError("stateful key generation and signing are disabled in this liboqs build"))
end

"Generate a stateful key and save its initial state durably before returning the public key."
function create_stateful_key!(s::StatefulSignature, store::StatefulKeyStore)
    _with_handle(s) do p
        _require_stateful_signing(s, p)
        store.transaction() do
            pk = Vector{UInt8}(undef, _size(s, 1))
            state_ptr = Ref{Ptr{UInt8}}(C_NULL)
            state_len = Ref{Csize_t}(0)
            _status(ccall(_symbol(:oqsjulia_stfl_keypair), Cint,
                          (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ref{Ptr{UInt8}}, Ref{Csize_t}),
                          p, pk, length(pk), state_ptr, state_len), "stateful key generation")
            state = _adopt_secret(state_ptr[], state_len[])
            try
                store.save(state)
            finally
                close(state)
            end
            pk
        end
    end
end

function _loaded_state(store::StatefulKeyStore)
    state = store.load()
    state isa SecretBytes || throw(ArgumentError("stateful key store load must return a fresh SecretBytes"))
    state
end

"Sign using fresh stored state and persist the advanced state before returning the signature."
function sign(s::StatefulSignature, message::AbstractVector{UInt8}, store::StatefulKeyStore)
    _with_handle(s) do p
        _require_stateful_signing(s, p)
        store.transaction() do
            state = _loaded_state(store)
            try
                msg = Vector{UInt8}(message)
                sig = Vector{UInt8}(undef, _size(s, 3))
                actual = Ref{Csize_t}(0)
                next_ptr = Ref{Ptr{UInt8}}(C_NULL)
                next_len = Ref{Csize_t}(0)
                _with_secret(state) do q
                    _status(ccall(_symbol(:oqsjulia_stfl_sign), Cint,
                                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ref{Csize_t}, Ptr{UInt8}, Csize_t,
                                   Ptr{UInt8}, Csize_t, Ref{Ptr{UInt8}}, Ref{Csize_t}),
                                  p, sig, length(sig), actual, msg, length(msg), q, state.n,
                                  next_ptr, next_len), "stateful signing")
                end
                advanced = _adopt_secret(next_ptr[], next_len[])
                try
                    store.save(advanced)
                catch
                    memcleanse!(sig)
                    rethrow()
                finally
                    close(advanced)
                end
                resize!(sig, Int(actual[]))
                sig
            finally
                close(state)
            end
        end
    end
end
sign(s::StatefulSignature, message::AbstractString, store::StatefulKeyStore) =
    sign(s, Vector{UInt8}(codeunits(message)), store)

"Return the number of signatures left in the stored stateful key."
function remaining_signatures(s::StatefulSignature, store::StatefulKeyStore)
    _with_handle(s) do p
        _require_stateful_signing(s, p)
        store.transaction() do
            state = _loaded_state(store)
            try
                remaining = Ref{Culonglong}(0)
                _with_secret(state) do q
                    _status(ccall(_symbol(:oqsjulia_stfl_sigs_remaining), Cint,
                                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ref{Culonglong}),
                                  p, q, state.n, remaining), "remaining stateful signatures")
                end
                UInt64(remaining[])
            finally
                close(state)
            end
        end
    end
end

"Return the total signing capacity of the stored stateful key."
function total_signatures(s::StatefulSignature, store::StatefulKeyStore)
    _with_handle(s) do p
        _require_stateful_signing(s, p)
        store.transaction() do
            state = _loaded_state(store)
            try
                total = Ref{Culonglong}(0)
                _with_secret(state) do q
                    _status(ccall(_symbol(:oqsjulia_stfl_sigs_total), Cint,
                                  (Ptr{Cvoid}, Ptr{UInt8}, Csize_t, Ref{Culonglong}),
                                  p, q, state.n, total), "total stateful signatures")
                end
                UInt64(total[])
            finally
                close(state)
            end
        end
    end
end

end # module
