#!/bin/bash

# =============================================
# mini_firewall.sh - Gestion interactive iptables
# Auteur : Hervé D - Infra-AutoSys-TSSR
# Version améliorée avec pauses automatiques + pause manuelle avant retour menu
# =============================================

GREEN="\e[32m"
RED="\e[31m"
YELLOW="\e[33m"
CYAN="\e[36m"
RESET="\e[0m"

function pause_auto() {
    echo -ne "${CYAN}⏳ Patientez...${RESET}"
    for i in {1..3}; do
        echo -n "."
        sleep 0.5
    done
    echo -e "\r${GREEN}✅ OK !           ${RESET}"
    sleep 1
}

function pause_read() {
    read -rp "Appuie sur Entrée pour continuer..." _
}

while true; do
    clear
    echo -e "${YELLOW}╔════════════════════════════════════╗"
    echo -e "║     🛡️ Mini Pare-feu interactif        ║"
    echo -e "╠════════════════════════════════════╣"
    echo -e "║ 1️⃣  Ouvrir un port                  ║"
    echo -e "║ 2️⃣  Fermer un port                  ║"
    echo -e "║ 3️⃣  Lister les règles iptables      ║"
    echo -e "║ 4️⃣  Sauvegarder les règles          ║"
    echo -e "║ 5️⃣  Recharger les règles enregistrées║"
    echo -e "║ 6️⃣  Quitter                         ║"
    echo -e "╚════════════════════════════════════╝${RESET}"
    read -rp "👉 Choix (1-6) : " CHOICE

    case "$CHOICE" in
        1)
            read -rp "➡️ Numéro du port à ouvrir : " PORT
            read -rp "➡️ Protocole (tcp/udp) [tcp] : " PROTO
            PROTO=${PROTO:-tcp}
            sudo iptables -A INPUT -p "$PROTO" --dport "$PORT" -j ACCEPT
            echo -e "${GREEN}✅ Port $PORT/$PROTO ouvert.${RESET}"
            pause_auto
            pause_read
            ;;
        2)
            read -rp "➡️ Numéro du port à fermer : " PORT
            read -rp "➡️ Protocole (tcp/udp) [tcp] : " PROTO
            PROTO=${PROTO:-tcp}
            sudo iptables -D INPUT -p "$PROTO" --dport "$PORT" -j ACCEPT
            echo -e "${RED}❌ Port $PORT/$PROTO fermé.${RESET}"
            pause_auto
            pause_read
            ;;
        3)
            echo -e "${YELLOW}📜 Règles iptables actuelles :${RESET}"
            sudo iptables -L -v --line-numbers
            pause_auto
            pause_read
            ;;
        4)
            echo "💾 Sauvegarde des règles dans /etc/iptables/rules.v4..."
            sudo iptables-save > /etc/iptables/rules.v4
            echo -e "${GREEN}✅ Sauvegarde réussie.${RESET}"
            pause_auto
            pause_read
            ;;
        5)
            echo "🔁 Rechargement depuis /etc/iptables/rules.v4..."
            sudo iptables-restore < /etc/iptables/rules.v4
            echo -e "${GREEN}✅ Règles restaurées.${RESET}"
            pause_auto
            pause_read
            ;;
        6)
            echo -e "${GREEN}👋 Fermeture du mini pare-feu.${RESET}"
            exit 0
            ;;
        *)
            echo -e "${RED}❌ Choix invalide.${RESET}"
            sleep 1
            ;;
    esac
done
