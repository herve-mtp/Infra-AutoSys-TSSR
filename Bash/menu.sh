#!/bin/bash

# =======================================
# menu.sh - Menu Pro Bash - Infra-AutoSys-TSSR
# Auteur : Hervé D
# =======================================

# Couleurs
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
RESET="\e[0m"

# Dossier où se trouvent les scripts
SCRIPT_DIR="$(dirname "$0")"
LOG_FILE="/var/log/infra_menu.log"

run_script() {
    local script_name="$1"
    if [[ -x "$SCRIPT_DIR/$script_name" ]]; then
        echo -e "${YELLOW}📜 Exécution de $script_name...${RESET}"
        echo "=== [$(date '+%Y-%m-%d %H:%M:%S')] Lancement de $script_name ===" >> "$LOG_FILE"
        bash "$SCRIPT_DIR/$script_name" | tee -a "$LOG_FILE"
    else
        echo -e "${RED}❌ Script introuvable ou non exécutable : $script_name${RESET}"
    fi
    echo -e "${BLUE}✔ Terminé. Appuie sur Entrée pour continuer...${RESET}"
    read
}

# Affichage du menu
show_menu() {
    clear
    echo -e "${BLUE}"
    echo "╔════════════════════════════════════════════╗"
    echo "║     🛠️  Menu Infra-AutoSys-TSSR (Pro)      ║"
    echo "╠════════════════════════════════════════════╣"
    echo "║ 1️⃣  Sauvegarde système (backup.sh)          ║"
    echo "║ 2️⃣  Supervision ressources (monitor.sh)     ║"
    echo "║ 3️⃣  Configuration VLANs (install_vlan.sh)   ║"
    echo "║ 4️⃣  Activer routeur (vlan-router.sh)        ║"
    echo "║ 5️⃣  DHCP multi-VLAN (setup_dhcp.sh)         ║"
    echo "║ 6️⃣  Mini pare-feu interactif                ║"
	echo "║ 7️⃣  État réseau en direct                   ║"
	echo "║ 8️⃣  Installer SNMP sur Debian(setup_snmp.sh ║"
    echo "║ 9️⃣  Quitter                                 ║"
	echo "╚════════════════════════════════════════════╝"
    echo -e "${RESET}"
}

# Boucle principale
while true; do
    show_menu
    read -rp "👉 Choix (1-9) : " CHOICE
    case "$CHOICE" in
        1) run_script "backup.sh" ;;
        2) run_script "monitor.sh" ;;
        3) run_script "install_vlan.sh" ;;
        4) run_script "vlan-router.sh" ;;
        5) run_script "setup_dhcp.sh" ;;
        6) run_script "mini_firewall.sh" ;;
        7) run_script "network_status.sh" ;;
    	8) run_script "setup_snmp.sh" ;;

9)
    echo -e "${GREEN}👋 Merci d’avoir utilisé le menu TSSR.${RESET}"
    exit 0
    ;;

        *)
            echo -e "${RED}❌ Option invalide. Choisis entre 1 et 9.${RESET}"
            sleep 2
            ;;
    esac
done
