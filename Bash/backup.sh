#!/bin/bash

# --------------------------------------
# backup.sh - Script de sauvegarde automatique
# Auteur : Hervé D - Infra-AutoSys-TSSR
# --------------------------------------

# Variables de configuration
BACKUP_SRC="/home"                         # Répertoire source à sauvegarder
BACKUP_DEST="/backup"                      # Répertoire de destination de la sauvegarde
DATE=$(date +'%Y-%m-%d_%H-%M-%S')         # Date pour versionner les sauvegardes
LOGFILE="/var/log/backup.log"              # Fichier de log

# Fonction pour écrire dans le log avec timestamp
log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOGFILE"
}

# Vérifier si le répertoire de destination existe, sinon le créer
if [ ! -d "$BACKUP_DEST" ]; then
    mkdir -p "$BACKUP_DEST"
    log "Création du répertoire de sauvegarde $BACKUP_DEST"
fi

# Nom du fichier archive de sauvegarde
BACKUP_FILE="$BACKUP_DEST/backup_home_$DATE.tar.gz"

# Démarrer la sauvegarde
log "Début de la sauvegarde de $BACKUP_SRC vers $BACKUP_FILE"

# Commande de sauvegarde avec tar et gzip
tar -czf "$BACKUP_FILE" "$BACKUP_SRC"

# Vérifier si la sauvegarde a réussi
if [ $? -eq 0 ]; then
    log "Sauvegarde terminée avec succès : $BACKUP_FILE"
else
    log "Erreur lors de la sauvegarde"
    exit 1
fi

# Supprimer les sauvegardes de plus de 7 jours pour économiser l'espace disque
find "$BACKUP_DEST" -type f -name "*.tar.gz" -mtime +7 -exec rm -f {} \;
log "Suppression des sauvegardes de plus de 7 jours"

exit 0
