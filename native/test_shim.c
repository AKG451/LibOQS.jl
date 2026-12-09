#include "oqsjulia.h"
#include <oqs/oqs.h>
#ifdef NDEBUG
#undef NDEBUG
#endif
#include <assert.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

struct stored_state {
    uint8_t *bytes;
    size_t length;
};
static void fixed_rng(uint8_t *out, size_t length) {
    memset(out, 0x5a, length);
}
static OQS_STATUS store_state(uint8_t *bytes, size_t length, void *context) {
    struct stored_state *state = context;
    uint8_t *replacement = OQS_MEM_malloc(length);
    if (!replacement) return OQS_ERROR;
    memcpy(replacement, bytes, length);
    OQS_MEM_secure_free(state->bytes, state->length);
    state->bytes = replacement;
    state->length = length;
    return OQS_SUCCESS;
}
static void save_blob(const char *directory, const char *name, const uint8_t *bytes, size_t length) {
    size_t path_length = strlen(directory) + strlen(name) + 2;
    char *path = malloc(path_length);
    assert(path != NULL);
    assert(snprintf(path, path_length, "%s/%s", directory, name) > 0);
    FILE *file = fopen(path, "wb");
    assert(file != NULL);
    assert(fwrite(bytes, 1, length, file) == length);
    assert(fclose(file) == 0);
    free(path);
}

int main(int argc, char **argv) {
    assert(oqsjulia_abi() == 8);
    assert(oqsjulia_count(3) > 0);
    assert(oqsjulia_identifier(3, (size_t) oqsjulia_count(3)) == NULL);
    uint8_t sensitive[] = {0x01, 0x02, 0x03};
    assert(oqsjulia_memcleanse(sensitive, sizeof(sensitive)) == 0);
    assert(sensitive[0] == 0 && sensitive[1] == 0 && sensitive[2] == 0);
    assert(oqsjulia_memcleanse(NULL, 1) == -2);
    assert(oqsjulia_init() == 0);
    uint8_t randomness[32];
    assert(oqsjulia_rng_switch("system") == 0);
    assert(oqsjulia_randombytes(randomness, sizeof(randomness)) == 0);
    assert(oqsjulia_randombytes(NULL, 1) == -2);
    assert(oqsjulia_rng_switch("invalid") == -3);
    assert(oqsjulia_rng_custom(NULL) == -2);
    assert(oqsjulia_rng_custom(fixed_rng) == 0);
    assert(oqsjulia_randombytes(randomness, sizeof(randomness)) == 0);
    for (size_t i = 0; i < sizeof(randomness); i++) assert(randomness[i] == 0x5a);
    assert(oqsjulia_rng_switch("system") == 0);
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
    assert(oqsjulia_sig_verify(s, msg, sizeof(msg), NULL, 0, pk, pn) == -4);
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
    if (OQS_SIG_STFL_keygen_and_sign_supported() && oqsjulia_enabled(3, "XMSS-SHA2_10_256")) {
        void *stateful = oqsjulia_new(3, "XMSS-SHA2_10_256");
        assert(stateful != NULL);
        assert(oqsjulia_flag(3, stateful, 3) == 1);
        pn = oqsjulia_size(3, stateful, 1);
        maxsig = oqsjulia_size(3, stateful, 3);
        pk = malloc(pn); signature = malloc(maxsig);
        assert(pk && signature);
        OQS_SIG_STFL_SECRET_KEY *stateful_sk = OQS_SIG_STFL_SECRET_KEY_new("XMSS-SHA2_10_256");
        assert(stateful_sk != NULL);
        struct stored_state persisted = {NULL, 0};
        OQS_SIG_STFL_SECRET_KEY_SET_store_cb(stateful_sk, store_state, &persisted);
        assert(OQS_SIG_STFL_keypair(stateful, pk, stateful_sk) == OQS_SUCCESS);
        assert(OQS_SIG_STFL_sign(stateful, signature, &actual, msg, sizeof(msg), stateful_sk) == OQS_SUCCESS);
        assert(persisted.bytes != NULL && persisted.length > 0);
        assert(oqsjulia_stfl_verify(stateful, msg, sizeof(msg), signature, actual, pk, pn) == 0);
        assert(oqsjulia_stfl_verify(stateful, msg, sizeof(msg) - 1, signature, actual, pk, pn) == -4);
        assert(oqsjulia_stfl_verify(stateful, msg, sizeof(msg), NULL, 0, pk, pn) == -4);
        assert(oqsjulia_stfl_verify(stateful, msg, sizeof(msg), signature, actual, pk, pn - 1) == -2);
        if (argc > 1) {
            save_blob(argv[1], "public_key.bin", pk, pn);
            save_blob(argv[1], "signature.bin", signature, actual);
            save_blob(argv[1], "message.bin", msg, sizeof(msg));
        }
        uint8_t *initial_state = NULL, *advanced_state = NULL;
        size_t initial_len = 0, advanced_len = 0;
        unsigned long long before = 0, after = 0;
        assert(oqsjulia_stfl_keypair(stateful, pk, pn - 1, &initial_state, &initial_len) == -2);
        assert(oqsjulia_stfl_keypair(stateful, pk, pn, &initial_state, &initial_len) == 0);
        assert(initial_state != NULL && initial_len > 0);
        assert(oqsjulia_stfl_sigs_remaining(stateful, initial_state, initial_len, &before) == 0);
        assert(oqsjulia_stfl_sign(stateful, signature, maxsig - 1, &actual, msg, sizeof(msg),
                                  initial_state, initial_len, &advanced_state, &advanced_len) == -2);
        assert(oqsjulia_stfl_sign(stateful, signature, maxsig, &actual, msg, sizeof(msg),
                                  initial_state, initial_len, &advanced_state, &advanced_len) == 0);
        assert(advanced_state != NULL && advanced_len > 0);
        assert(oqsjulia_stfl_verify(stateful, msg, sizeof(msg), signature, actual, pk, pn) == 0);
        assert(oqsjulia_stfl_sigs_remaining(stateful, advanced_state, advanced_len, &after) == 0);
        assert(before > 0 && after + 1 == before);
        OQS_MEM_secure_free(initial_state, initial_len);
        OQS_MEM_secure_free(advanced_state, advanced_len);
        OQS_MEM_secure_free(persisted.bytes, persisted.length);
        OQS_SIG_STFL_SECRET_KEY_free(stateful_sk);
        free(pk); free(signature); oqsjulia_free(3, stateful);
    }
    puts("native shim tests passed");
    return 0;
}
