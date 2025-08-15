#!/bin/bash

# =============================================
# install_vlan.sh - Script complet VLAN Debian
# Auteur : Hervé D - Infra-AutoSys-TSSR
# =============================================

set -e

IFACE="ens33"

declare -A VLAN_IPS=(
    [10]="192.168.10.1"
    [20]="192.168.20.1"
    [99]="192.168.99.1"
)

INTERFACES_FILE="/etc/network/interfaces"
BACKUP_FILE="/etc/network/interfaces.bak.$(date +%Y%m%d%H%M%S)"

echo "🔹 Sauvegarde du fichier interfaces : $BACKUP_FILE"
sudo cp "$INTERFACES_FILE" "$BACKUP_FILE"

echo "🔹 Chargement du module 8021q (si nécessaire)..."
if ! lsmod | grep -q 8021q; then
    sudo modprobe 8021q
    echo "Module 8021q chargé."
else
    echo "Module 8021q déjà chargé."
fi

# Assurer le chargement automatique du module 8021q au démarrage
if ! grep -q "^8021q$" /etc/modules-load.d/8021q.conf 2>/dev/null; then
    echo "8021q" | sudo tee /etc/modules-load.d/8021q.conf > /dev/null
    echo "Module 8021q configuré pour chargement au démarrage."
fi

# Nettoyer les anciennes configurations VLAN dans /etc/network/interfaces
echo "🔹 Nettoyage des anciennes interfaces VLAN dans $INTERFACES_FILE"
sudo sed -i "/^auto ${IFACE}\.[0-9]\+/d" "$INTERFACES_FILE"
sudo sed -i "/^iface ${IFACE}\.[0-9]\+/,+4d" "$INTERFACES_FILE"

# Ajout des VLANs dans /etc/network/interfaces
echo "🔹 Ajout des interfaces VLAN dans $INTERFACES_FILE"
for VLAN_ID in "${!VLAN_IPS[@]}"; do
    IP_ADDR=${VLAN_IPS[$VLAN_ID]}
    cat <<EOF | sudo tee -a "$INTERFACES_FILE" > /dev/null

auto ${IFACE}.${VLAN_ID}
iface ${IFACE}.${VLAN_ID} inet static
    address ${IP_ADDR}
    netmask 255.255.255.0
    vlan-raw-device ${IFACE}
EOF
    echo "Interface ${IFACE}.${VLAN_ID} configurée avec IP $IP_ADDR/24"
done

# Appliquer la configuration immédiatement
echo "🔹 Application de la configuration réseau"
for VLAN_ID in "${!VLAN_IPS[@]}"; do
    VLAN_IFACE="${IFACE}.${VLAN_ID}"
    # Supprimer si interface existe déjà
    if ip link show "$VLAN_IFACE" &> /dev/null; then
        echo "Suppression temporaire de $VLAN_IFACE pour reconfiguration"
        sudo ip link delete "$VLAN_IFACE"
    fi
done

sudo systemctl restart networking || {
    echo "⚠️ Échec du redémarrage du service networking, tentative manuelle"
    sudo ifdown --exclude=lo -a && sudo ifup --exclude=lo -a
}

echo "✅ VLANs configurés et persistants sur $IFACE"
