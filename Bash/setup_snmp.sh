#!/bin/bash

# ========================================
# setup_snmp.sh - Configuration SNMP Agent
# Auteur : Hervé D - Infra-AutoSys-TSSR
# ========================================

set -e

GREEN="\e[32m"
RED="\e[31m"
RESET="\e[0m"

echo -e "${GREEN}🔧 Installation de SNMP (snmpd)...${RESET}"
sudo apt update -qq
sudo apt install -y snmpd

# Vérifie que le fichier de conf existe
SCRIPT_DIR="$(dirname "$0")"
CONF_FILE="$SCRIPT_DIR/snmpd.conf"

if [[ ! -f "$CONF_FILE" ]]; then
    echo -e "${RED}❌ Fichier snmpd.conf introuvable dans $SCRIPT_DIR !${RESET}"
    exit 1
fi

echo -e "${GREEN}📁 Copie de la configuration SNMP...${RESET}"
sudo cp "$CONF_FILE" /etc/snmp/snmpd.conf

echo -e "${GREEN}🔁 Redémarrage du service SNMP...${RESET}"
sudo systemctl restart snmpd
sudo systemctl enable snmpd

# Vérifie que le port 161 UDP est bien à l'écoute
echo -e "${GREEN}📡 Vérification du service SNMP...${RESET}"
if sudo ss -lnup | grep -q ':161'; then
    echo -e "${GREEN}✅ SNMP est actif sur le port 161/udp.${RESET}"
else
    echo -e "${RED}❌ SNMP ne semble pas actif ! Vérifie la config.${RESET}"
fi
