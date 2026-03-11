#ifndef SHA256_H
#define SHA256_H

#include <stdint.h>
#include <stddef.h>

/* Taille du hash SHA-256 en octets */
#define SHA256_DIGEST_SIZE 32
#define SHA256_BLOCK_SIZE 64

/* Contexte SHA-256 pour les opérations incrémentales */
typedef struct {
    uint8_t data[SHA256_BLOCK_SIZE];
    uint32_t datalen;
    uint64_t bitlen;
    uint32_t state[8];
} sha256_ctx_t;

/* Initialisation du contexte */
void sha256_init(sha256_ctx_t *ctx);

/* Mise à jour avec de nouvelles données */
void sha256_update(sha256_ctx_t *ctx, const uint8_t *data, size_t len);

/* Finalisation et obtention du hash */
void sha256_final(sha256_ctx_t *ctx, uint8_t *hash);

/* Fonction utilitaire pour calculer directement un hash */
void sha256_compute(uint8_t *hash, const uint8_t *data, size_t len);

#endif /* SHA256_H */
