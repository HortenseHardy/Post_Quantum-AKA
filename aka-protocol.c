#include "contiki.h"
#include "sha256.h"
#include <string.h>
#include <stdio.h>
#include <stdlib.h>

/* Définitions des paramètres du protocole */
#define KEY_LEN 16         // Taille de la clé réseau Ki
#define NONCE_LEN 8        // Taille des nonces Nu, Nv
#define LPN_THRESHOLD 4    // Seuil η.m pour le bruit LPN
#define VECTOR_M 32        // Taille du vecteur pour le test LPN

/* Structure de session pour respecter la limite de ~280 octets de RAM */
static struct {
    uint8_t ki[KEY_LEN];
    uint8_t nu[NONCE_LEN];
    uint8_t nv[NONCE_LEN];
    uint8_t sk_x[SHA256_DIGEST_SIZE];  // Clé dérivée SKx
    uint8_t sk_y[SHA256_DIGEST_SIZE];  // Clé dérivée SKy
    uint8_t id_u[8];       // Identifiant du nœud U
} session;

/* Fonction pour calculer le poids de Hamming (Hwt) */
static uint8_t calculate_hamming_weight(uint8_t *data, int len) {
    uint8_t weight = 0;
    for(int i = 0; i < len; i++) {
        uint8_t b = data[i];
        while (b) {
            b &= (b - 1);
            weight++;
        }
    }
    return weight;
}

/* Oracle de hachage modélisant H1, H2, H3, H4 */
static void hash_oracle(uint8_t *out, uint8_t prefix, uint8_t *n1, uint8_t *n2) {
    uint8_t buffer[NONCE_LEN * 2 + 1];
    
    /* Construction du buffer : Prefix || N1 || N2 */
    buffer[0] = prefix;
    memcpy(buffer + 1, n1, NONCE_LEN);
    memcpy(buffer + 1 + NONCE_LEN, n2, NONCE_LEN);
    
    /* Calcul du hash SHA-256 */
    sha256_compute(out, buffer, sizeof(buffer));
}

/* Processus principal du protocole AKA */
PROCESS(aka_protocol_process, "AKA Hybrid ECC-LPN");
AUTOSTART_PROCESSES(&aka_protocol_process);

PROCESS_THREAD(aka_protocol_process, ev, data) {
    PROCESS_BEGIN();

    printf("\n=== Démarrage du protocole AKA (Hybride ECC-LPN) ===\n");
    printf("Configuration: KEY_LEN=%d, NONCE_LEN=%d, LPN_THRESHOLD=%d, VECTOR_M=%d\n",
           KEY_LEN, NONCE_LEN, LPN_THRESHOLD, VECTOR_M);

    /* 1. Phase d'initialisation */
    memset(session.ki, 0xAA, KEY_LEN);
    memset(session.id_u, 0x01, 8);
    
    printf("[Init] Ki=0xAA..., ID_U=0x01...\n");

    /* 2. Génération du nonce Nu par le nœud U */
    for(int i = 0; i < NONCE_LEN; i++) {
        session.nu[i] = (uint8_t)rand();
    }
    printf("[U] Nonce Nu généré: ");
    for(int i = 0; i < NONCE_LEN; i++) printf("%02X", session.nu[i]);
    printf("\n");

    /* 3. Simulation de la réception du nonce Nv du nœud V */
    for(int i = 0; i < NONCE_LEN; i++) {
        session.nv[i] = (uint8_t)rand();
    }
    printf("[V] Nonce Nv reçu: ");
    for(int i = 0; i < NONCE_LEN; i++) printf("%02X", session.nv[i]);
    printf("\n");

    /* 4. Dérivation des clés de session SKx et SKy */
    printf("[Hash] Calcul des clés de session via oracles H2 et H3...\n");
    hash_oracle(session.sk_x, 0x02, session.nu, session.nv);
    hash_oracle(session.sk_y, 0x03, session.nu, session.nv);
    
    printf("[Hash] SKx calculé\n");
    printf("[Hash] SKy calculé\n");

    /* 5. Vérification de l'authentification LPN */
    uint8_t lpn_result_vector[VECTOR_M];
    memset(lpn_result_vector, 0, VECTOR_M);
    
    /* Simulation: pour tester un échec, décommentez la ligne suivante */
    /* lpn_result_vector[0] = 0xFF; */
    
    uint8_t weight = calculate_hamming_weight(lpn_result_vector, VECTOR_M);
    
    if(weight <= LPN_THRESHOLD) {
        printf("[LPN] ✓ Authentification mutuelle validée (Hwt=%u <= %d)\n", 
               weight, LPN_THRESHOLD);
        
        /* 6. Mise à jour de la clé de session globale Ki */
        uint8_t next_ki[SHA256_DIGEST_SIZE];
        hash_oracle(next_ki, 0xFF, session.ki, session.nu); 
        memcpy(session.ki, next_ki, KEY_LEN);
        
        printf("[Update] Clé réseau Ki mise à jour: ");
        for(int i = 0; i < KEY_LEN; i++) {
            printf("%02X", session.ki[i]);
            if(i < KEY_LEN - 1) printf(":");
        }
        printf("\n");
    } else {
        printf("[LPN] ✗ Échec de l'authentification LPN (Hwt=%u > %d)\n", 
               weight, LPN_THRESHOLD);
    }

    printf("=== Protocole AKA terminé ===\n\n");

    PROCESS_END();
}
