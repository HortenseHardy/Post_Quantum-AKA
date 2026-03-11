CONTIKI_PROJECT = aka-protocol
all: $(CONTIKI_PROJECT)

TARGET = sky
PROJECT_SOURCEFILES += sha256.c

# Optimisations
CFLAGS += -Os
CFLAGS += -ffunction-sections -fdata-sections
LDFLAGS += -Wl,--gc-sections

# Configuration
CFLAGS += -DPROJECT_CONF_H=\"project-conf.h\"
CFLAGS += -Wno-error
CFLAGS += -I.

# Supprimer les avertissements
MAKEFLAGS += --no-print-directory

CONTIKI = ../..
include $(CONTIKI)/Makefile.include

# ============ OUTILS ============
BIN = build/$(TARGET)/$(CONTIKI_PROJECT).$(TARGET)
OBJDUMP = msp430-objdump
NM = msp430-nm
SIZE = msp430-size

# ============ CIBLES PRINCIPALES ============
build: $(CONTIKI_PROJECT).$(TARGET)
	@true

# ============ ANALYSE MÉMOIRE SIMPLE ============
size: build
	@echo "\n=== TAILLE DU BINAIRE ==="
	@$(SIZE) $(BIN) 2>/dev/null || echo "msp430-size non trouvé"

sections: build
	@echo "\n=== SECTIONS MÉMOIRE ==="
	@$(OBJDUMP) -h $(BIN) 2>/dev/null | grep -E "\.text|\.data|\.bss" || \
	 echo "Impossible de lire les sections"

# ============ ANALYSE DÉTAILLÉE AVEC AWK SIMPLE ============
meminfo: build
	@echo "\n=== INFORMATIONS MÉMOIRE ==="
	@$(OBJDUMP) -t $(BIN) 2>/dev/null > /tmp/symbols.txt
	@TEXT=$$(grep "\.text" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 DATA=$$(grep "\.data" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 BSS=$$(grep "\.bss" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 if [ -n "$$TEXT" ] && [ -n "$$DATA" ] && [ -n "$$BSS" ]; then \
	     TEXT_VAL=$$(printf "%d" $$TEXT); \
	     DATA_VAL=$$(printf "%d" $$DATA); \
	     BSS_VAL=$$(printf "%d" $$BSS); \
	     ROM=$$((TEXT_VAL + DATA_VAL)); \
	     RAM=$$((DATA_VAL + BSS_VAL)); \
	     echo "text:  $$TEXT_VAL bytes"; \
	     echo "data:  $$DATA_VAL bytes"; \
	     echo "bss:   $$BSS_VAL bytes"; \
	     echo "ROM:   $$ROM bytes (text+data)"; \
	     echo "RAM:   $$RAM bytes (data+bss)"; \
	 else \
	     echo "Impossible d'extraire les informations mémoire"; \
	 fi
	@rm -f /tmp/symbols.txt

# ============ GRAPHIQUE SIMPLE ============
memgraph: build
	@echo "\n=== GRAPHIQUE MÉMOIRE ==="
	@# Extraire les tailles des sections directement avec objdump -h
	@$(OBJDUMP) -h $(BIN) 2>/dev/null > /tmp/sections.txt
	@TEXT_SIZE=$$(grep "\.text" /tmp/sections.txt | head -1 | awk '{print $$3}'); \
	 DATA_SIZE=$$(grep "\.data" /tmp/sections.txt | head -1 | awk '{print $$3}'); \
	 BSS_SIZE=$$(grep "\.bss" /tmp/sections.txt | head -1 | awk '{print $$3}'); \
	 echo "Tailles brutes (hexadécimal):"; \
	 echo "  .text: $$TEXT_SIZE"; \
	 echo "  .data: $$DATA_SIZE"; \
	 echo "  .bss:  $$BSS_SIZE"; \
	 if [ -n "$$TEXT_SIZE" ] && [ -n "$$DATA_SIZE" ] && [ -n "$$BSS_SIZE" ]; then \
	     TEXT_VAL=$$((0x$$TEXT_SIZE)); \
	     DATA_VAL=$$((0x$$DATA_SIZE)); \
	     BSS_VAL=$$((0x$$BSS_SIZE)); \
	     ROM=$$((TEXT_VAL + DATA_VAL)); \
	     RAM=$$((DATA_VAL + BSS_VAL)); \
	     ROM_LIMIT=49152; \
	     RAM_LIMIT=10240; \
	     echo "\nValeurs décimale:"; \
	     echo "  text: $$TEXT_VAL bytes"; \
	     echo "  data: $$DATA_VAL bytes"; \
	     echo "  bss:  $$BSS_VAL bytes"; \
	     echo "  ROM:  $$ROM bytes (text+data)"; \
	     echo "  RAM:  $$RAM bytes (data+bss)"; \
	     echo "\nROM utilisé: $$ROM / $$ROM_LIMIT"; \
	     echo -n "ROM ["; \
	     PERCENT_ROM=$$((ROM * 100 / ROM_LIMIT)); \
	     for i in $$(seq 1 50); do \
	         if [ $$i -le $$((PERCENT_ROM / 2)) ]; then \
	             echo -n "#"; \
	         else \
	             echo -n "."; \
	         fi; \
	     done; \
	     echo "] $$PERCENT_ROM%"; \
	     echo ""; \
	     echo "RAM utilisé: $$RAM / $$RAM_LIMIT"; \
	     echo -n "RAM ["; \
	     PERCENT_RAM=$$((RAM * 100 / RAM_LIMIT)); \
	     for i in $$(seq 1 50); do \
	         if [ $$i -le $$((PERCENT_RAM / 2)) ]; then \
	             echo -n "#"; \
	         else \
	             echo -n "."; \
	         fi; \
	     done; \
	     echo "] $$PERCENT_RAM%"; \
	 else \
	     echo "\nErreur: Impossible d'extraire les tailles des sections"; \
	     echo "Contenu de /tmp/sections.txt:"; \
	     cat /tmp/sections.txt; \
	 fi
	@rm -f /tmp/sections.txt

memgraph-simple: build
	@echo "\n=== INFORMATIONS MÉMOIRE (méthode simple) ==="
	@# Utiliser size directement
	@$(SIZE) $(BIN) 2>/dev/null || $(SIZE) $(BIN)
	
	@echo "\n=== DÉTAIL DES SECTIONS ==="
	@$(OBJDUMP) -h $(BIN) 2>/dev/null | grep -E "\.text|\.data|\.bss" | \
	 awk '{print $$2 ": " $$3 " (" $$3 " hex)"}'
	
	@echo "\n=== CALCUL MANUEL ==="
	@TEXT=$$($(OBJDUMP) -h $(BIN) 2>/dev/null | grep "\.text" | head -1 | awk '{print $$3}'); \
	 DATA=$$($(OBJDUMP) -h $(BIN) 2>/dev/null | grep "\.data" | head -1 | awk '{print $$3}'); \
	 BSS=$$($(OBJDUMP) -h $(BIN) 2>/dev/null | grep "\.bss" | head -1 | awk '{print $$3}'); \
	 if [ -n "$$TEXT" ] && [ -n "$$DATA" ] && [ -n "$$BSS" ]; then \
	     TEXT_VAL=$$((0x$$TEXT)); \
	     DATA_VAL=$$((0x$$DATA)); \
	     BSS_VAL=$$((0x$$BSS)); \
	     ROM=$$((TEXT_VAL + DATA_VAL)); \
	     RAM=$$((DATA_VAL + BSS_VAL)); \
	     echo "text: $$TEXT_VAL bytes (0x$$TEXT)"; \
	     echo "data: $$DATA_VAL bytes (0x$$DATA)"; \
	     echo "bss:  $$BSS_VAL bytes (0x$$BSS)"; \
	     echo "ROM:  $$ROM bytes"; \
	     echo "RAM:  $$RAM bytes"; \
	     ROM_LIMIT=49152; \
	     RAM_LIMIT=10240; \
	     echo "\nROM: $$ROM / $$ROM_LIMIT ($$((ROM * 100 / ROM_LIMIT))%)"; \
	     echo "RAM: $$RAM / $$RAM_LIMIT ($$((RAM * 100 / RAM_LIMIT))%)"; \
	 else \
	     echo "Impossible d'extraire les tailles"; \
	 fi

memgraph-debug: build
	@echo "\n=== DÉBOGAGE MÉMOIRE ==="
	@echo "1. Contenu de objdump -h:"
	@$(OBJDUMP) -h $(BIN) 2>/dev/null || echo "objdump échoué"

	@echo "\n2. Extraction .text:"
	@$(OBJDUMP) -h $(BIN) 2>/dev/null | grep "\.text" | head -1

	@echo "\n3. Extraction .data:"
	@$(OBJDUMP) -h $(BIN) 2>/dev/null | grep "\.data" | head -1

	@echo "\n4. Extraction .bss:"
	@$(OBJDUMP) -h $(BIN) 2>/dev/null | grep "\.bss" | head -1

	@echo "\n5. Sortie complète de size:"
	@$(SIZE) $(BIN) 2>/dev/null || echo "size non disponible"



# ============ VÉRIFICATION LIMITES ============
check-limits: build
	@echo "\n=== VÉRIFICATION LIMITES TELOSB ==="
	@$(OBJDUMP) -t $(BIN) 2>/dev/null > /tmp/symbols.txt
	@TEXT=$$(grep "\.text" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 DATA=$$(grep "\.data" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 BSS=$$(grep "\.bss" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 if [ -n "$$TEXT" ] && [ -n "$$DATA" ] && [ -n "$$BSS" ]; then \
	     TEXT_VAL=$$(printf "%d" $$TEXT); \
	     DATA_VAL=$$(printf "%d" $$DATA); \
	     BSS_VAL=$$(printf "%d" $$BSS); \
	     ROM=$$((TEXT_VAL + DATA_VAL)); \
	     RAM=$$((DATA_VAL + BSS_VAL)); \
	     ROM_LIMIT=49152; \
	     RAM_LIMIT=10240; \
	     echo "ROM: $$ROM / $$ROM_LIMIT ($$((ROM * 100 / ROM_LIMIT))%)"; \
	     if [ $$ROM -gt $$ROM_LIMIT ]; then \
	         echo "  ⚠️ DÉPASSEMENT ROM"; \
	     else \
	         echo "  ✓ OK"; \
	     fi; \
	     echo "RAM: $$RAM / $$RAM_LIMIT ($$((RAM * 100 / RAM_LIMIT))%)"; \
	     if [ $$RAM -gt $$RAM_LIMIT ]; then \
	         echo "  ⚠️ DÉPASSEMENT RAM"; \
	     else \
	         echo "  ✓ OK"; \
	     fi; \
	 else \
	     echo "Impossible de vérifier les limites"; \
	 fi
	@rm -f /tmp/symbols.txt

# ============ HOTSPOTS ============
hotspots: build
	@echo "\n=== FONCTIONS LES PLUS GOURMANDES ==="
	@$(NM) --size-sort $(BIN) 2>/dev/null | grep ' [Tt] ' | tail -10 | \
	 while read addr size name; do \
	     size_val=$$((0x$$size)); \
	     printf "%5d bytes  %s\n" $$size_val $$name; \
	 done || echo "nm non disponible"

# ============ RAPPORT COMPLET ============
memreport: build
	@echo "\n=== RAPPORT MÉMOIRE COMPLET ==="
	@echo "Projet: $(CONTIKI_PROJECT)"
	@echo "Target: $(TARGET)"
	@date
	@$(MAKE) meminfo --no-print-directory
	@$(MAKE) memgraph --no-print-directory
	@$(MAKE) check-limits --no-print-directory

# ============ SAUVEGARDE ============
save-memreport: memreport
	@mkdir -p reports
	@$(OBJDUMP) -t $(BIN) 2>/dev/null > /tmp/symbols.txt
	@TEXT=$$(grep "\.text" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 DATA=$$(grep "\.data" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 BSS=$$(grep "\.bss" /tmp/symbols.txt | head -1 | awk '{print $$5}'); \
	 if [ -n "$$TEXT" ] && [ -n "$$DATA" ] && [ -n "$$BSS" ]; then \
	     TEXT_VAL=$$(printf "%d" $$TEXT); \
	     DATA_VAL=$$(printf "%d" $$DATA); \
	     BSS_VAL=$$(printf "%d" $$BSS); \
	     ROM=$$((TEXT_VAL + DATA_VAL)); \
	     RAM=$$((DATA_VAL + BSS_VAL)); \
	     echo "ROM: $$ROM" > reports/memory-$(shell date +%Y%m%d-%H%M%S).txt; \
	     echo "RAM: $$RAM" >> reports/memory-$(shell date +%Y%m%d-%H%M%S).txt; \
	     echo "Rapport sauvegardé dans reports/"; \
	 fi
	@rm -f /tmp/symbols.txt

# ============ NETTOYAGE ============
clean:
	@rm -rf build/$(TARGET) 2>/dev/null || true
	@rm -f *.$(TARGET) *.$(TARGET).map 2>/dev/null || true
	@rm -f /tmp/symbols.txt 2>/dev/null || true
	@find . -name "*.o" -type f -delete 2>/dev/null || true
	@find . -name "*.d" -type f -delete 2>/dev/null || true
	@find . -name "*~" -type f -delete 2>/dev/null || true
	@echo "Nettoyage terminé"

clean-mem:
	@rm -rf reports 2>/dev/null || true
	@echo "Rapports supprimés"

# ============ AIDE ============
help:
	@echo "\n=== COMMANDES DISPONIBLES ==="
	@echo "make            : Compiler"
	@echo "make size       : Taille du binaire"
	@echo "make sections   : Afficher les sections"
	@echo "make meminfo    : Informations mémoire détaillées"
	@echo "make memgraph   : Graphique d'occupation"
	@echo "make hotspots   : Fonctions les plus gourmandes"
	@echo "make check-limits : Vérifier limites TelosB"
	@echo "make memreport  : Rapport complet"
	@echo "make save-memreport : Sauvegarder rapport"
	@echo "make clean      : Nettoyer"
	@echo ""

.PHONY: build size sections meminfo memgraph hotspots check-limits memreport save-memreport clean clean-mem help
