#!/bin/bash

# ---------------------------------------------------------
# setup_dhcp.sh - Installer et configurer DHCP multi-VLAN
# Auteur : Hervé D - Projet Infra-AutoSys-TSSR
# ---------------------------------------------------------

set -e  # Arrête le script en cas d’erreur

# Paramètres à adapter à ton environnement
INTERFACES=("ens33.10" "ens33.20")
SUBNETS=("192.168.10.0" "192.168.20.0")
GATEWAYS=("192.168.10.1" "192.168.20.1")
RANGES_START=("192.168.10.100" "192.168.20.100")
RANGES_END=("192.168.10.200" "192.168.20.200")
DOMAINS=("vlan10.local" "vlan20.local")
DNS="8.8.8.8"

# 🧱 Étape 1 : Installer isc-dhcp-server sans lancement automatique
if ! dpkg -l | grep -qw isc-dhcp-server; then
    echo "📦 Installation de isc-dhcp-server..."

    sudo systemctl mask isc-dhcp-server
    sudo apt update
    sudo apt install -y isc-dhcp-server
    sudo systemctl unmask isc-dhcp-server
fi

# 🕒 Étape 2 : Attente que toutes les interfaces VLAN soient UP
echo "🔍 Attente que toutes les interfaces soient UP..."
for iface in "${INTERFACES[@]}"; do
    for i in {1..20}; do
        if ip link show "$iface" > /dev/null 2>&1; then
            state=$(ip link show "$iface" | grep "state" | awk '{print $9}')
            if [[ "$state" == "UP" ]]; then
                echo "✅ Interface $iface est UP"
                break
            fi
        fi
        if [[ $i -eq 20 ]]; then
            echo "❌ Timeout : Interface $iface n’est pas UP après 20 secondes. Abandon."
            exit 1
        fi
        sleep 1
    done
done

# ⚙️ Étape 3 : Configuration du fichier /etc/default/isc-dhcp-server
echo "⚙️ Configuration des interfaces DHCP..."
INTERFACES_LINE="INTERFACESv4=\"${INTERFACES[*]}\""
echo "$INTERFACES_LINE" | sudo tee /etc/default/isc-dhcp-server > /dev/null

# 📝 Étape 4 : Génération du fichier /etc/dhcp/dhcpd.conf
echo "📝 Génération de /etc/dhcp/dhcpd.conf..."
sudo tee /etc/dhcp/dhcpd.conf > /dev/null <<EOF
# Configuration DHCP générée automatiquement
default-lease-time 600;
max-lease-time 7200;
authoritative;
EOF

for i in "${!SUBNETS[@]}"; do
  sudo tee -a /etc/dhcp/dhcpd.conf > /dev/null <<EOF

subnet ${SUBNETS[$i]} netmask 255.255.255.0 {
  range ${RANGES_START[$i]} ${RANGES_END[$i]};
  option routers ${GATEWAYS[$i]};
  option domain-name-servers $DNS;
  option domain-name "${DOMAINS[$i]}";
}
EOF
done

# 🔍 Étape 5 : Vérification de la syntaxe DHCP
echo "🔍 Vérification de la configuration DHCP..."
if ! sudo dhcpd -t -cf /etc/dhcp/dhcpd.conf; then
    echo "❌ Erreur de syntaxe dans /etc/dhcp/dhcpd.conf. Abandon."
    exit 1
fi

# 🔁 Étape 6 : Redémarrage manuel du service DHCP
echo "🔁 Redémarrage du service DHCP..."
sudo systemctl restart isc-dhcp-server
sudo systemctl enable isc-dhcp-server

# ✅ Terminé
echo "✅ Serveur DHCP configuré pour VLANs : ${INTERFACES[*]}"
