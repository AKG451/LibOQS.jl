#!/usr/bin/env julia
# Full enabled-algorithm smoke sweep. This can take much longer than Pkg.test().
using LibOQS

function check_kem(name)
    kem = KEM(name)
    try
        pk, sk = keypair(kem)
        try
            ciphertext, sender = encapsulate(kem, pk)
            try
                receiver = decapsulate(kem, ciphertext, sk)
                try
                    secretequal(sender, receiver) || error("shared secrets differ")
                finally
                    close(receiver)
                end
            finally
                close(sender)
            end
        finally
            close(sk)
        end
    finally
        close(kem)
    end
end

function check_signature(name)
    scheme = Signature(name)
    try
        pk, sk = keypair(scheme)
        try
            message = endswith(name, "-extmu") ? fill(UInt8(0x31), 64) : UInt8[0x00, 0xff, 0x42]
            signature = sign(scheme, message, sk)
            verify(scheme, message, signature, pk) || error("valid signature rejected")
            changed = copy(message)
            changed[1] = xor(changed[1], 0x01)
            !verify(scheme, changed, signature, pk) || error("altered message accepted")
        finally
            close(sk)
        end
    finally
        close(scheme)
    end
end

failures = String[]
for (kind, checker) in ((:kem, check_kem), (:signature, check_signature))
    names = algorithms(kind)
    println(kind, ": ", length(names), " enabled algorithms")
    for (index, name) in enumerate(names)
        elapsed = @elapsed try
            checker(name)
        catch error
            push!(failures, "$(kind) $name: $(sprint(showerror, error))")
        end
        println("  [", index, "/", length(names), "] ", name, " (", round(elapsed; digits=3), " s)")
        flush(stdout)
    end
end

if isempty(failures)
    println("All enabled KEM and stateless signature round trips passed.")
else
    println(stderr, "Failures (", length(failures), "):")
    foreach(failure -> println(stderr, "  ", failure), failures)
    exit(1)
end
