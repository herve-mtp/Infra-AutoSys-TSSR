#!/bin/bash

PHYS_IF="ens33"
VLAN_IDS=(10 20)
VLAN_IPS=("192.168.10.1/24" "192.168.20.1/24")

# Activer le routage IP (permanent)
if ! grep -q "net.ipv4.ip_forward=1" /etc/sysctl.conf; then
    echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
fi
sudo sysctl -w net.ipv4.ip_forward=1
sudo sysctl -p /etc/sysctl.conf

# Installer sans interaction
sudo DEBIAN_FRONTEND=noninteractive apt-get update
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y vlan iproute2 iptables-persistent

# Charger module VLAN maintenant
sudo modprobe 8021q

# Charger module VLAN au démarrage
if ! grep -q "^8021q$" /etc/modules-load.d/8021q.conf 2>/dev/null; then
    echo "8021q" | sudo tee /etc/modules-load.d/8021q.conf
fi

# Créer et configurer VLANs
for i in "${!VLAN_IDS[@]}"; do
    VLAN_ID=${VLAN_IDS[$i]}
    VLAN_IP=${VLAN_IPS[$i]}
    VLAN_IF="${PHYS_IF}.${VLAN_ID}"

    echo "🔧 Création de $VLAN_IF avec IP $VLAN_IP"

    if ! ip link show "$VLAN_IF" &> /dev/null; then
        sudo ip link add link "$PHYS_IF" name "$VLAN_IF" type vlan id "$VLAN_ID"
    fi

    # Vérifie si l'IP est déjà configurée, sinon ajoute-la
    if ! ip addr show dev "$VLAN_IF" | grep -qw "${VLAN_IP%/*}"; then
        sudo ip addr add "$VLAN_IP" dev "$VLAN_IF"
    else
        echo "L'adresse $VLAN_IP est déjà configurée sur $VLAN_IF"
    fi

    sudo ip link set dev "$VLAN_IF" up
done

# Flush règles iptables existantes
sudo iptables -F
sudo iptables -t nat -F

# Politique par défaut
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT

# Autoriser la boucle locale
sudo iptables -A INPUT -i lo -j ACCEPT

# Autoriser les paquets entrants liés/établis
sudo iptables -A INPUT -m state --state RELATED,ESTABLISHED -j ACCEPT

# NAT pour sortir sur interface physique
sudo iptables -t nat -A POSTROUTING -o "$PHYS_IF" -j MASQUERADE

# Autoriser forwarding entre VLANs
for i in "${!VLAN_IDS[@]}"; do
    for j in "${!VLAN_IDS[@]}"; do
        if [ "${VLAN_IDS[$i]}" != "${VLAN_IDS[$j]}" ]; then
            sudo iptables -A FORWARD -i "${PHYS_IF}.${VLAN_IDS[$i]}" -o "${PHYS_IF}.${VLAN_IDS[$j]}" -j ACCEPT
        fi
    done
done

# Autoriser forwarding des connexions établies
sudo iptables -A FORWARD -m state --state RELATED,ESTABLISHED -j ACCEPT

# Sauvegarder règles iptables pour iptables-persistent sans prompt
sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null
sudo ip6tables-save | sudo tee /etc/iptables/rules.v6 > /dev/null

echo "✅ Routeur VLAN opérationnel. Les règles iptables sont sauvegardées automatiquement."
