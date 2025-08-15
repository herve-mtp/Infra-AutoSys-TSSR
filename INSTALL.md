# Guide d’installation Infra-AutoSys-TSSR

---

## 1. Prérequis matériels et logiciels

- PC hôte avec VirtualBox ou Proxmox installé  
- Images ISO Windows Server 2022 et Debian 12 disponibles  
- Connexion internet stable pour télécharger les modules nécessaires  
- Compte administrateur local sur la machine Windows  
- PowerShell 7+ recommandé sur Windows

---

## 2. Préparation des machines virtuelles

### 2.1 Création des VM

- Créer une VM Windows Server 2022  
  - RAM : 4 Go minimum  
  - Disque : 60 Go minimum  
  - Carte réseau : configurée en mode bridge ou NAT selon besoin  

- Créer une VM Debian 12  
  - RAM : 2 Go minimum  
  - Disque : 30 Go minimum  
  - Carte réseau : identique à la VM Windows pour communication interne

---

## 3. Installation et configuration initiale

### 3.1 Windows Server 2022

- Installer Windows Server 2022 sur la VM  
- Mettre à jour le système (Windows Update)  
- Installer les rôles AD DS et DNS si nécessaire (ou utiliser `infra-init.ps1`)  
- Installer PowerShell 7+ (https://github.com/PowerShell/PowerShell)

### 3.2 Debian 12

- Installer Debian 12 sur la VM  
- Mettre à jour (`sudo apt update && sudo apt upgrade`)  
- Installer les paquets nécessaires (`snmpd`, `rsyslog`, `isc-dhcp-server`...)

---

## 4. Déploiement du projet

### 4.1 Clonage du dépôt GitHub

Sur la VM Windows Server, ouvrir PowerShell en administrateur et :

```powershell
git clone https://github.com/ton-utilisateur/Infra-AutoSys-TSSR.git
cd Infra-AutoSys-TSSR

_____________________________________________________
Exécution des scripts PowerShell
Lancer le menu principal :
	.\powershell\menu.ps1

_____________________________________________________
Configuration Debian
    Copier les scripts Bash dans la VM Debian
    Rendre les scripts exécutables :
	sudo apt update && sudo apt install dos2unix
	chmod +x *.sh
	dos2unix *.sh
	sudo ./menu.sh

_____________________________________________________
Consulter les logs dans C:\Scripts\logs (Windows) ou /var/log (Debian)
______________________________________________________

Utilisation backup.sh

    Copier ce script sur ta machine Debian dans /usr/local/bin/backup.sh par exemple.
    Rendre exécutable :
	chmod +x /usr/local/bin/backup.sh

Lancer manuellement :
/usr/local/bin/backup.sh

Automatiser via une tâche cron (exemple : tous les jours à 2h du matin) :
0 2 * * * /usr/local/bin/backup.sh

_______________________________________________________

Utilisation monitor.sh
      
	  toutes les alertes dans /var/log/monitor.log
automatiser l’exécution tous les 5 minutes.	
	sudo crontab -e
	*/5 * * * * /chemin/complet/vers/monitor.sh
    
chmod +x /chemin/complet/vers/monitor.sh

________________________________________________________

Vérifie les VLANs,routage et pare-feu:
           ip a      # pour voir les interfaces
           ip r      # pour voir les routes
           sudo iptables -L -v  # pour voir les règles pare-feu
           sudo iptables -t nat -L -v  # Vérifier règles NAT
           cat /etc/iptables/rules.v4  # Vérifier sauvegarde iptables

_________________________________________________________

Log de chaque exécution dans /var/log/infra_menu.log

_________________________________________________________

pare-feu mini_firewall:

chmod +x mini_firewall.sh
sudo ./mini_firewall.sh

🔐 Vérification:
sudo iptables -L -v
sudo iptables -t nat -L -v

cat /etc/iptables/rules.v4

______________________________________________________________

🔍 Test de fonctionnement SNMP:

Une fois le script lancé :
sudo bash bash/setup_snmp.sh

Teste ensuite SNMP localement :
snmpwalk -v2c -c public localhost


________________________________________________

CSV:
Copie ce contenu dans ton fichier Infra-AutoSys-TSSR/data/users.csv


































