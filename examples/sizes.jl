using LibOQS

println("liboqs ", version())
println("KEM                  public key  secret key  ciphertext  shared secret")
for name in algorithms(:kem)
    k = KEM(name)
    try
        m = metadata(k)
        println(rpad(name, 20), lpad(m.public_key_bytes, 10), lpad(m.secret_key_bytes, 12),
                lpad(m.ciphertext_bytes, 12), lpad(m.shared_secret_bytes, 15))
    finally
        close(k)
    end
end

println("\nSignature            public key  secret key  maximum signature")
for name in algorithms(:signature)
    s = Signature(name)
    try
        m = metadata(s)
        println(rpad(name, 20), lpad(m.public_key_bytes, 10), lpad(m.secret_key_bytes, 12),
                lpad(m.maximum_signature_bytes, 19))
    finally
        close(s)
    end
end
