#!/bin/bash

# =====================================
# network_status.sh - Affiche état réseau
# Auteur : Hervé D - Infra-AutoSys-TSSR
# =====================================

GREEN="\e[32m"
YELLOW="\e[33m"
RESET="\e[0m"

clear
echo -e "${GREEN}=== État des interfaces réseau ===${RESET}"
ip -br addr show | grep -v DOWN

echo -e "\n${GREEN}=== Table de routage ===${RESET}"
ip route show

echo -e "\n${GREEN}=== Ping vers 8.8.8.8 (Google DNS) ===${RESET}"
ping -c 4 8.8.8.8

echo -e "\n${GREEN}=== Statut VLANs (interfaces VLAN) ===${RESET}"
ip -br link show | grep -E 'eth0\.[0-9]+'

echo -e "\nAppuie sur Entrée pour revenir au menu..."
read
