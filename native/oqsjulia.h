#ifndef OQSJULIA_H
#define OQSJULIA_H
#include <stddef.h>
#include <stdint.h>

/* ABI 8. Status: 0 success, -1 invalid handle, -2 invalid length or buffer,
 * -3 liboqs failure, -4 signature mismatch, -5 unsupported context,
 * -6 unsupported seeded KEM operation. */
int oqsjulia_abi(void);
int oqsjulia_memcleanse(uint8_t *bytes, size_t len);
int oqsjulia_randombytes(uint8_t *out, size_t len);
int oqsjulia_rng_switch(const char *name);
int oqsjulia_rng_custom(void (*callback)(uint8_t *, size_t));
const char *oqsjulia_header_version(void);
const char *oqsjulia_runtime_version(void);
int oqsjulia_init(void);
int oqsjulia_count(int kind);
const char *oqsjulia_identifier(int kind, size_t index);
int oqsjulia_enabled(int kind, const char *name);
void *oqsjulia_new(int kind, const char *name);
void oqsjulia_free(int kind, void *handle);
size_t oqsjulia_size(int kind, const void *handle, int field);
int oqsjulia_flag(int kind, const void *handle, int field);
const char *oqsjulia_alg_version(int kind, const void *handle);
void *oqsjulia_secret_new(size_t len);
void oqsjulia_secret_free(void *ptr, size_t len);
int oqsjulia_secret_equal(const void *a, const void *b, size_t len);
int oqsjulia_kem_keypair(const void *handle, uint8_t *pk, size_t pklen, uint8_t *sk, size_t sklen);
int oqsjulia_kem_keypair_seed(const void *handle, uint8_t *pk, size_t pklen, uint8_t *sk, size_t sklen, const uint8_t *seed, size_t seedlen);
int oqsjulia_kem_encaps(const void *handle, uint8_t *ct, size_t ctlen, uint8_t *ss, size_t sslen, const uint8_t *pk, size_t pklen);
int oqsjulia_kem_encaps_seed(const void *handle, uint8_t *ct, size_t ctlen, uint8_t *ss, size_t sslen, const uint8_t *pk, size_t pklen, const uint8_t *seed, size_t seedlen);
int oqsjulia_kem_decaps(const void *handle, uint8_t *ss, size_t sslen, const uint8_t *ct, size_t ctlen, const uint8_t *sk, size_t sklen);
int oqsjulia_sig_keypair(const void *handle, uint8_t *pk, size_t pklen, uint8_t *sk, size_t sklen);
int oqsjulia_sig_sign(const void *handle, uint8_t *signature, size_t capacity, size_t *actual, const uint8_t *msg, size_t msglen, const uint8_t *sk, size_t sklen);
int oqsjulia_sig_verify(const void *handle, const uint8_t *msg, size_t msglen, const uint8_t *signature, size_t siglen, const uint8_t *pk, size_t pklen);
int oqsjulia_sig_sign_ctx(const void *handle, uint8_t *signature, size_t capacity, size_t *actual, const uint8_t *msg, size_t msglen, const uint8_t *ctx, size_t ctxlen, const uint8_t *sk, size_t sklen);
int oqsjulia_sig_verify_ctx(const void *handle, const uint8_t *msg, size_t msglen, const uint8_t *signature, size_t siglen, const uint8_t *ctx, size_t ctxlen, const uint8_t *pk, size_t pklen);
int oqsjulia_stfl_verify(const void *handle, const uint8_t *msg, size_t msglen, const uint8_t *signature, size_t siglen, const uint8_t *pk, size_t pklen);
int oqsjulia_stfl_keypair(const void *handle, uint8_t *pk, size_t pklen, uint8_t **state, size_t *statelen);
int oqsjulia_stfl_sign(const void *handle, uint8_t *signature, size_t capacity, size_t *actual, const uint8_t *msg, size_t msglen, const uint8_t *state, size_t statelen, uint8_t **next_state, size_t *next_len);
int oqsjulia_stfl_sigs_remaining(const void *handle, const uint8_t *state, size_t statelen, unsigned long long *remaining);
int oqsjulia_stfl_sigs_total(const void *handle, const uint8_t *state, size_t statelen, unsigned long long *total);
#endif
