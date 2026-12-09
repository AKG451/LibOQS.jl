#include "oqsjulia.h"
#include <oqs/oqs.h>
#include <oqs/oqsconfig.h>
#include <string.h>

#define OQSJULIA_MAX_STATE_BYTES (64u * 1024u * 1024u)

int oqsjulia_abi(void) { return 8; }
int oqsjulia_memcleanse(uint8_t *bytes, size_t len) {
    if (!bytes && len) return -2;
    if (len) OQS_MEM_cleanse(bytes, len);
    return 0;
}
int oqsjulia_randombytes(uint8_t *out, size_t len) {
    if (!out && len) return -2;
    if (len) OQS_randombytes(out, len);
    return 0;
}
int oqsjulia_rng_switch(const char *name) {
    if (!name) return -2;
    return OQS_randombytes_switch_algorithm(name) == OQS_SUCCESS ? 0 : -3;
}
int oqsjulia_rng_custom(void (*callback)(uint8_t *, size_t)) {
    if (!callback) return -2;
    OQS_randombytes_custom_algorithm(callback);
    return 0;
}
const char *oqsjulia_header_version(void) { return OQS_VERSION_TEXT; }
const char *oqsjulia_runtime_version(void) { return OQS_version(); }
int oqsjulia_init(void) {
    if (strcmp(OQS_VERSION_TEXT, OQS_version()) != 0) return -3;
    OQS_init();
    return 0;
}
int oqsjulia_count(int kind) {
    if (kind == 1) return OQS_KEM_alg_count();
    if (kind == 2) return OQS_SIG_alg_count();
    if (kind == 3) return OQS_SIG_STFL_alg_count();
    return -1;
}
const char *oqsjulia_identifier(int kind, size_t index) {
    if (kind == 1 && index < (size_t) OQS_KEM_alg_count()) return OQS_KEM_alg_identifier(index);
    if (kind == 2 && index < (size_t) OQS_SIG_alg_count()) return OQS_SIG_alg_identifier(index);
    if (kind == 3 && index < (size_t) OQS_SIG_STFL_alg_count()) return OQS_SIG_STFL_alg_identifier(index);
    return NULL;
}
int oqsjulia_enabled(int kind, const char *name) {
    if (!name) return 0;
    if (kind == 1) return OQS_KEM_alg_is_enabled(name);
    if (kind == 2) return OQS_SIG_alg_is_enabled(name);
    if (kind == 3) return OQS_SIG_STFL_alg_is_enabled(name);
    return 0;
}
void *oqsjulia_new(int kind, const char *name) {
    if (!name) return NULL;
    if (kind == 1) return OQS_KEM_new(name);
    if (kind == 2) return OQS_SIG_new(name);
    if (kind == 3) return OQS_SIG_STFL_new(name);
    return NULL;
}
void oqsjulia_free(int kind, void *handle) {
    if (!handle) return;
    if (kind == 1) OQS_KEM_free((OQS_KEM *) handle);
    if (kind == 2) OQS_SIG_free((OQS_SIG *) handle);
    if (kind == 3) OQS_SIG_STFL_free((OQS_SIG_STFL *) handle);
}
size_t oqsjulia_size(int kind, const void *handle, int field) {
    if (!handle) return 0;
    if (kind == 1) {
        const OQS_KEM *k = handle;
        switch (field) {
            case 1: return k->length_public_key;
            case 2: return k->length_secret_key;
            case 3: return k->length_ciphertext;
            case 4: return k->length_shared_secret;
            case 5: return k->length_keypair_seed;
            case 6: return k->length_encaps_seed;
        }
    }
    if (kind == 2) {
        const OQS_SIG *s = handle;
        switch (field) {
            case 1: return s->length_public_key;
            case 2: return s->length_secret_key;
            case 3: return s->length_signature;
        }
    }
    if (kind == 3) {
        const OQS_SIG_STFL *s = handle;
        switch (field) {
            case 1: return s->length_public_key;
            case 2: return s->length_secret_key;
            case 3: return s->length_signature;
        }
    }
    return 0;
}
int oqsjulia_flag(int kind, const void *handle, int field) {
    if (!handle) return -1;
    if (kind == 1) {
        const OQS_KEM *k = handle;
        if (field == 1) return k->claimed_nist_level;
        if (field == 2) return k->ind_cca;
        if (field == 3) return k->keypair_derand != NULL;
        if (field == 4) return k->encaps_derand != NULL;
    }
    if (kind == 2) {
        const OQS_SIG *s = handle;
        if (field == 1) return s->claimed_nist_level;
        if (field == 2) return s->euf_cma;
        if (field == 3) return s->suf_cma;
        if (field == 4) return s->sig_with_ctx_support;
    }
    if (kind == 3) {
        const OQS_SIG_STFL *s = handle;
        if (field == 1) return s->euf_cma;
        if (field == 2) return s->suf_cma;
        if (field == 3) return OQS_SIG_STFL_keygen_and_sign_supported();
    }
    return -1;
}
const char *oqsjulia_alg_version(int kind, const void *handle) {
    if (!handle) return NULL;
    if (kind == 1) return ((const OQS_KEM *) handle)->alg_version;
    if (kind == 2) return ((const OQS_SIG *) handle)->alg_version;
    if (kind == 3) return ((const OQS_SIG_STFL *) handle)->alg_version;
    return NULL;
}
void *oqsjulia_secret_new(size_t len) {
    if (len == 0) return NULL;
    return OQS_MEM_calloc(len, 1);
}
void oqsjulia_secret_free(void *ptr, size_t len) { OQS_MEM_secure_free(ptr, len); }
int oqsjulia_secret_equal(const void *a, const void *b, size_t len) {
    if (!a || !b) return 0;
    return OQS_MEM_secure_bcmp(a, b, len) == 0;
}
static int exact(const void *p, size_t actual, size_t expected) {
    return p != NULL && actual == expected;
}
static int message_ok(const OQS_SIG *sig, const uint8_t *message, size_t length) {
    if (!message && length) return 0;
    const char *name = sig->method_name;
    const size_t name_len = strlen(name);
    const char suffix[] = "-extmu";
    if (name_len >= sizeof(suffix) - 1 &&
        strcmp(name + name_len - (sizeof(suffix) - 1), suffix) == 0)
        return length == 64;
    return 1;
}
int oqsjulia_kem_keypair(const void *handle, uint8_t *pk, size_t pklen, uint8_t *sk, size_t sklen) {
    if (!handle) return -1;
    const OQS_KEM *k = handle;
    if (!exact(pk, pklen, k->length_public_key) || !exact(sk, sklen, k->length_secret_key)) return -2;
    return OQS_KEM_keypair(k, pk, sk) == OQS_SUCCESS ? 0 : -3;
}
int oqsjulia_kem_keypair_seed(const void *handle, uint8_t *pk, size_t pklen, uint8_t *sk, size_t sklen, const uint8_t *seed, size_t seedlen) {
    if (!handle) return -1;
    const OQS_KEM *k = handle;
    if (!k->keypair_derand || !k->length_keypair_seed) return -6;
    if (!exact(pk, pklen, k->length_public_key) || !exact(sk, sklen, k->length_secret_key) ||
        !exact(seed, seedlen, k->length_keypair_seed)) return -2;
    return OQS_KEM_keypair_derand(k, pk, sk, seed) == OQS_SUCCESS ? 0 : -3;
}
int oqsjulia_kem_encaps(const void *handle, uint8_t *ct, size_t ctlen, uint8_t *ss, size_t sslen, const uint8_t *pk, size_t pklen) {
    if (!handle) return -1;
    const OQS_KEM *k = handle;
    if (!exact(ct, ctlen, k->length_ciphertext) || !exact(ss, sslen, k->length_shared_secret) || !exact(pk, pklen, k->length_public_key)) return -2;
    return OQS_KEM_encaps(k, ct, ss, pk) == OQS_SUCCESS ? 0 : -3;
}
int oqsjulia_kem_encaps_seed(const void *handle, uint8_t *ct, size_t ctlen, uint8_t *ss, size_t sslen, const uint8_t *pk, size_t pklen, const uint8_t *seed, size_t seedlen) {
    if (!handle) return -1;
    const OQS_KEM *k = handle;
    if (!k->encaps_derand || !k->length_encaps_seed) return -6;
    if (!exact(ct, ctlen, k->length_ciphertext) || !exact(ss, sslen, k->length_shared_secret) ||
        !exact(pk, pklen, k->length_public_key) || !exact(seed, seedlen, k->length_encaps_seed)) return -2;
    return OQS_KEM_encaps_derand(k, ct, ss, pk, seed) == OQS_SUCCESS ? 0 : -3;
}
int oqsjulia_kem_decaps(const void *handle, uint8_t *ss, size_t sslen, const uint8_t *ct, size_t ctlen, const uint8_t *sk, size_t sklen) {
    if (!handle) return -1;
    const OQS_KEM *k = handle;
    if (!exact(ss, sslen, k->length_shared_secret) || !exact(ct, ctlen, k->length_ciphertext) || !exact(sk, sklen, k->length_secret_key)) return -2;
    return OQS_KEM_decaps(k, ss, ct, sk) == OQS_SUCCESS ? 0 : -3;
}
int oqsjulia_sig_keypair(const void *handle, uint8_t *pk, size_t pklen, uint8_t *sk, size_t sklen) {
    if (!handle) return -1;
    const OQS_SIG *s = handle;
    if (!exact(pk, pklen, s->length_public_key) || !exact(sk, sklen, s->length_secret_key)) return -2;
    return OQS_SIG_keypair(s, pk, sk) == OQS_SUCCESS ? 0 : -3;
}
int oqsjulia_sig_sign(const void *handle, uint8_t *signature, size_t capacity, size_t *actual, const uint8_t *msg, size_t msglen, const uint8_t *sk, size_t sklen) {
    if (!handle) return -1;
    const OQS_SIG *s = handle;
    if (!exact(signature, capacity, s->length_signature) || !actual || !message_ok(s, msg, msglen) || !exact(sk, sklen, s->length_secret_key)) return -2;
    *actual = 0;
    const uint8_t empty_message = 0;
    if (OQS_SIG_sign(s, signature, actual, msg ? msg : &empty_message, msglen, sk) != OQS_SUCCESS) return -3;
    return *actual <= capacity ? 0 : -3;
}
int oqsjulia_sig_verify(const void *handle, const uint8_t *msg, size_t msglen, const uint8_t *signature, size_t siglen, const uint8_t *pk, size_t pklen) {
    if (!handle) return -1;
    const OQS_SIG *s = handle;
    if (!message_ok(s, msg, msglen) || (!signature && siglen) || siglen > s->length_signature || !exact(pk, pklen, s->length_public_key)) return -2;
    /* Some liboqs 0.16 algorithms inspect bytes past a short signature. Supply
       a padded readable buffer while preserving the caller's actual length. */
    uint8_t *padded = OQS_MEM_calloc(s->length_signature, 1);
    if (!padded) return -3;
    if (siglen) memcpy(padded, signature, siglen);
    const uint8_t empty_message = 0;
    OQS_STATUS result = OQS_SIG_verify(s, msg ? msg : &empty_message, msglen, padded, siglen, pk);
    OQS_MEM_insecure_free(padded);
    return result == OQS_SUCCESS ? 0 : -4;
}

int oqsjulia_sig_sign_ctx(const void *handle, uint8_t *signature, size_t capacity, size_t *actual, const uint8_t *msg, size_t msglen, const uint8_t *ctx, size_t ctxlen, const uint8_t *sk, size_t sklen) {
    if (!handle) return -1;
    const OQS_SIG *s = handle;
    if (!s->sig_with_ctx_support) return -5;
    if (!exact(signature, capacity, s->length_signature) || !actual || !message_ok(s, msg, msglen) ||
        (!ctx && ctxlen) || ctxlen > 255 || !exact(sk, sklen, s->length_secret_key)) return -2;
    *actual = 0;
    const uint8_t empty_byte = 0;
    if (OQS_SIG_sign_with_ctx_str(s, signature, actual, msg ? msg : &empty_byte, msglen,
                                  ctx ? ctx : &empty_byte, ctxlen, sk) != OQS_SUCCESS) return -3;
    return *actual <= capacity ? 0 : -3;
}

int oqsjulia_sig_verify_ctx(const void *handle, const uint8_t *msg, size_t msglen, const uint8_t *signature, size_t siglen, const uint8_t *ctx, size_t ctxlen, const uint8_t *pk, size_t pklen) {
    if (!handle) return -1;
    const OQS_SIG *s = handle;
    if (!s->sig_with_ctx_support) return -5;
    if (!message_ok(s, msg, msglen) || (!signature && siglen) || siglen > s->length_signature || (!ctx && ctxlen) || ctxlen > 255 ||
        !exact(pk, pklen, s->length_public_key)) return -2;
    uint8_t *padded = OQS_MEM_calloc(s->length_signature, 1);
    if (!padded) return -3;
    if (siglen) memcpy(padded, signature, siglen);
    const uint8_t empty_byte = 0;
    OQS_STATUS result = OQS_SIG_verify_with_ctx_str(s, msg ? msg : &empty_byte, msglen, padded, siglen,
                                                    ctx ? ctx : &empty_byte, ctxlen, pk);
    OQS_MEM_insecure_free(padded);
    return result == OQS_SUCCESS ? 0 : -4;
}

int oqsjulia_stfl_verify(const void *handle, const uint8_t *msg, size_t msglen, const uint8_t *signature, size_t siglen, const uint8_t *pk, size_t pklen) {
    if (!handle) return -1;
    const OQS_SIG_STFL *s = handle;
    if ((!msg && msglen) || (!signature && siglen) || siglen > s->length_signature || !exact(pk, pklen, s->length_public_key)) return -2;
    uint8_t *padded = OQS_MEM_calloc(s->length_signature, 1);
    if (!padded) return -3;
    if (siglen) memcpy(padded, signature, siglen);
    const uint8_t empty_message = 0;
    OQS_STATUS result = OQS_SIG_STFL_verify(s, msg ? msg : &empty_message, msglen, padded, siglen, pk);
    OQS_MEM_insecure_free(padded);
    return result == OQS_SUCCESS ? 0 : -4;
}

int oqsjulia_stfl_keypair(const void *handle, uint8_t *pk, size_t pklen, uint8_t **state, size_t *statelen) {
    if (!handle) return -1;
    const OQS_SIG_STFL *s = handle;
    if (!OQS_SIG_STFL_keygen_and_sign_supported()) return -3;
    if (!exact(pk, pklen, s->length_public_key) || !state || !statelen) return -2;
    *state = NULL;
    *statelen = 0;
    OQS_SIG_STFL_SECRET_KEY *key = OQS_SIG_STFL_SECRET_KEY_new(s->method_name);
    if (!key) return -3;
    OQS_STATUS status = OQS_SIG_STFL_keypair(s, pk, key);
    if (status == OQS_SUCCESS) status = OQS_SIG_STFL_SECRET_KEY_serialize(state, statelen, key);
    OQS_SIG_STFL_SECRET_KEY_free(key);
    if (status != OQS_SUCCESS || !*state || !*statelen || *statelen > OQSJULIA_MAX_STATE_BYTES) {
        if (*state) OQS_MEM_secure_free(*state, *statelen);
        *state = NULL;
        *statelen = 0;
        OQS_MEM_cleanse(pk, pklen);
        return -3;
    }
    return 0;
}

struct state_capture {
    uint8_t *bytes;
    size_t length;
    size_t maximum;
};
static OQS_STATUS capture_state(uint8_t *bytes, size_t length, void *context) {
    struct state_capture *capture = context;
    if (!capture || capture->bytes || !bytes || !length || length > capture->maximum) return OQS_ERROR;
    capture->bytes = OQS_MEM_malloc(length);
    if (!capture->bytes) return OQS_ERROR;
    memcpy(capture->bytes, bytes, length);
    capture->length = length;
    return OQS_SUCCESS;
}

int oqsjulia_stfl_sign(const void *handle, uint8_t *signature, size_t capacity, size_t *actual,
                       const uint8_t *msg, size_t msglen, const uint8_t *state, size_t statelen,
                       uint8_t **next_state, size_t *next_len) {
    if (!handle) return -1;
    const OQS_SIG_STFL *s = handle;
    if (!OQS_SIG_STFL_keygen_and_sign_supported()) return -3;
    if (!exact(signature, capacity, s->length_signature) || !actual || (!msg && msglen) ||
        !state || !statelen || statelen > OQSJULIA_MAX_STATE_BYTES || !next_state || !next_len) return -2;
    *actual = 0;
    *next_state = NULL;
    *next_len = 0;
    OQS_SIG_STFL_SECRET_KEY *key = OQS_SIG_STFL_SECRET_KEY_new(s->method_name);
    if (!key) return -3;
    OQS_STATUS status = OQS_SIG_STFL_SECRET_KEY_deserialize(key, state, statelen, NULL);
    struct state_capture capture = {NULL, 0, OQSJULIA_MAX_STATE_BYTES};
    if (status == OQS_SUCCESS) {
        OQS_SIG_STFL_SECRET_KEY_SET_store_cb(key, capture_state, &capture);
        const uint8_t empty_message = 0;
        status = OQS_SIG_STFL_sign(s, signature, actual, msg ? msg : &empty_message, msglen, key);
    }
    OQS_SIG_STFL_SECRET_KEY_free(key);
    if (status != OQS_SUCCESS || !capture.bytes || !capture.length || *actual > capacity) {
        if (capture.bytes) OQS_MEM_secure_free(capture.bytes, capture.length);
        OQS_MEM_cleanse(signature, capacity);
        *actual = 0;
        return -3;
    }
    *next_state = capture.bytes;
    *next_len = capture.length;
    return 0;
}

int oqsjulia_stfl_sigs_remaining(const void *handle, const uint8_t *state, size_t statelen,
                                 unsigned long long *remaining) {
    if (!handle) return -1;
    const OQS_SIG_STFL *s = handle;
    if (!OQS_SIG_STFL_keygen_and_sign_supported()) return -3;
    if (!state || !statelen || statelen > OQSJULIA_MAX_STATE_BYTES || !remaining) return -2;
    OQS_SIG_STFL_SECRET_KEY *key = OQS_SIG_STFL_SECRET_KEY_new(s->method_name);
    if (!key) return -3;
    OQS_STATUS status = OQS_SIG_STFL_SECRET_KEY_deserialize(key, state, statelen, NULL);
    if (status == OQS_SUCCESS) status = OQS_SIG_STFL_sigs_remaining(s, remaining, key);
    OQS_SIG_STFL_SECRET_KEY_free(key);
    return status == OQS_SUCCESS ? 0 : -3;
}

int oqsjulia_stfl_sigs_total(const void *handle, const uint8_t *state, size_t statelen,
                             unsigned long long *total) {
    if (!handle) return -1;
    const OQS_SIG_STFL *s = handle;
    if (!OQS_SIG_STFL_keygen_and_sign_supported()) return -3;
    if (!state || !statelen || statelen > OQSJULIA_MAX_STATE_BYTES || !total) return -2;
    OQS_SIG_STFL_SECRET_KEY *key = OQS_SIG_STFL_SECRET_KEY_new(s->method_name);
    if (!key) return -3;
    OQS_STATUS status = OQS_SIG_STFL_SECRET_KEY_deserialize(key, state, statelen, NULL);
    if (status == OQS_SUCCESS) status = OQS_SIG_STFL_sigs_total(s, total, key);
    OQS_SIG_STFL_SECRET_KEY_free(key);
    return status == OQS_SUCCESS ? 0 : -3;
}
