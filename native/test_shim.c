#include "oqsjulia.h"
#ifdef NDEBUG
#undef NDEBUG
#endif
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

int main(void) {
    assert(oqsjulia_abi() == 4);
    assert(oqsjulia_init() == 0);
    uint8_t randomness[32];
    assert(oqsjulia_rng_switch("system") == 0);
    assert(oqsjulia_randombytes(randomness, sizeof(randomness)) == 0);
    assert(oqsjulia_randombytes(NULL, 1) == -2);
    assert(oqsjulia_rng_switch("invalid") == -3);
    assert(strcmp(oqsjulia_header_version(), oqsjulia_runtime_version()) == 0);
    assert(oqsjulia_count(1) > 0 && oqsjulia_count(2) > 0);
    assert(oqsjulia_identifier(1, (size_t) oqsjulia_count(1)) == NULL);
    assert(oqsjulia_new(1, "does-not-exist") == NULL);

    void *k = oqsjulia_new(1, "ML-KEM-768");
    assert(k != NULL);
    size_t pn = oqsjulia_size(1, k, 1), sn = oqsjulia_size(1, k, 2);
    size_t cn = oqsjulia_size(1, k, 3), xn = oqsjulia_size(1, k, 4);
    uint8_t *pk = malloc(pn), *ct = malloc(cn);
    uint8_t *sk = oqsjulia_secret_new(sn);
    uint8_t *ss1 = oqsjulia_secret_new(xn), *ss2 = oqsjulia_secret_new(xn);
    assert(pk && ct && sk && ss1 && ss2);
    assert(oqsjulia_kem_keypair(k, pk, pn - 1, sk, sn) == -2);
    assert(oqsjulia_kem_keypair(k, pk, pn + 1, sk, sn) == -2);
    assert(oqsjulia_kem_keypair(k, pk, pn, sk, sn) == 0);
    size_t keyseed_len = oqsjulia_size(1, k, 5);
    if (oqsjulia_flag(1, k, 3)) {
        uint8_t *seed = calloc(keyseed_len, 1);
        assert(seed && keyseed_len > 0);
        assert(oqsjulia_kem_keypair_seed(k, pk, pn, sk, sn, seed, keyseed_len - 1) == -2);
        assert(oqsjulia_kem_keypair_seed(k, pk, pn, sk, sn, seed, keyseed_len) == 0);
        free(seed);
    }
    assert(oqsjulia_kem_encaps(k, ct, cn, ss1, xn, pk, pn - 1) == -2);
    assert(oqsjulia_kem_encaps(k, ct, cn, ss1, xn, pk, pn + 1) == -2);
    assert(oqsjulia_kem_encaps(k, ct, cn, ss1, xn, pk, pn) == 0);
    size_t encseed_len = oqsjulia_size(1, k, 6);
    if (oqsjulia_flag(1, k, 4)) {
        uint8_t *seed = calloc(encseed_len, 1);
        assert(seed && encseed_len > 0);
        assert(oqsjulia_kem_encaps_seed(k, ct, cn, ss1, xn, pk, pn, seed, encseed_len - 1) == -2);
        assert(oqsjulia_kem_encaps_seed(k, ct, cn, ss1, xn, pk, pn, seed, encseed_len) == 0);
        free(seed);
    }
    assert(oqsjulia_kem_decaps(k, ss2, xn, ct, cn - 1, sk, sn) == -2);
    assert(oqsjulia_kem_decaps(k, ss2, xn, ct, cn + 1, sk, sn) == -2);
    assert(oqsjulia_kem_decaps(k, ss2, xn, ct, cn, sk, sn) == 0);
    assert(oqsjulia_secret_equal(ss1, ss2, xn) == 1);
    oqsjulia_secret_free(sk, sn); oqsjulia_secret_free(ss1, xn); oqsjulia_secret_free(ss2, xn);
    free(pk); free(ct); oqsjulia_free(1, k);

    void *s = oqsjulia_new(2, "ML-DSA-65");
    assert(s != NULL);
    pn = oqsjulia_size(2, s, 1); sn = oqsjulia_size(2, s, 2);
    size_t maxsig = oqsjulia_size(2, s, 3), actual = 0;
    pk = malloc(pn); sk = oqsjulia_secret_new(sn);
    uint8_t *signature = malloc(maxsig);
    const uint8_t msg[] = {'h', 'e', 'l', 'l', 'o'};
    assert(pk && sk && signature);
    assert(oqsjulia_sig_keypair(s, pk, pn, sk, sn - 1) == -2);
    assert(oqsjulia_sig_keypair(s, pk, pn, sk, sn) == 0);
    assert(oqsjulia_sig_sign(s, signature, maxsig - 1, &actual, msg, sizeof(msg), sk, sn) == -2);
    assert(oqsjulia_sig_sign(s, signature, maxsig, &actual, msg, sizeof(msg), sk, sn) == 0);
    assert(actual > 0 && actual <= maxsig);
    assert(oqsjulia_sig_verify(s, msg, sizeof(msg), signature, actual, pk, pn) == 0);
    assert(oqsjulia_sig_verify(s, msg, sizeof(msg), signature, 0, pk, pn) == -4);
    assert(oqsjulia_flag(2, s, 4) == 1);
    const uint8_t ctx[] = {'a'};
    const uint8_t other_ctx[] = {'b'};
    assert(oqsjulia_sig_sign_ctx(s, signature, maxsig, &actual, msg, sizeof(msg), ctx, sizeof(ctx), sk, sn) == 0);
    assert(oqsjulia_sig_verify_ctx(s, msg, sizeof(msg), signature, actual, ctx, sizeof(ctx), pk, pn) == 0);
    assert(oqsjulia_sig_verify_ctx(s, msg, sizeof(msg), signature, actual, other_ctx, sizeof(other_ctx), pk, pn) == -4);
    assert(oqsjulia_sig_sign_ctx(s, signature, maxsig, &actual, msg, sizeof(msg), ctx, 256, sk, sn) == -2);
    assert(oqsjulia_sig_verify(s, msg, sizeof(msg) - 1, signature, actual, pk, pn) == -4);
    assert(oqsjulia_sig_verify(s, msg, sizeof(msg), signature, actual, pk, pn - 1) == -2);
    assert(oqsjulia_sig_verify(s, msg, sizeof(msg), signature, maxsig + 1, pk, pn) == -2);
    signature[0] ^= 1;
    assert(oqsjulia_sig_verify(s, msg, sizeof(msg), signature, actual, pk, pn) == -4);
    oqsjulia_secret_free(sk, sn); free(pk); free(signature); oqsjulia_free(2, s);
    if (oqsjulia_enabled(2, "ML-DSA-65-extmu")) {
        s = oqsjulia_new(2, "ML-DSA-65-extmu");
        assert(s != NULL);
        pn = oqsjulia_size(2, s, 1); sn = oqsjulia_size(2, s, 2);
        maxsig = oqsjulia_size(2, s, 3);
        pk = malloc(pn); sk = oqsjulia_secret_new(sn); signature = malloc(maxsig);
        assert(pk && sk && signature);
        assert(oqsjulia_sig_sign(s, signature, maxsig, &actual, msg, sizeof(msg), sk, sn) == -2);
        assert(oqsjulia_sig_verify(s, msg, sizeof(msg), signature, maxsig, pk, pn) == -2);
        oqsjulia_secret_free(sk, sn); free(pk); free(signature); oqsjulia_free(2, s);
    }
    puts("native shim tests passed");
    return 0;
}
