#!/bin/bash

LOGFILE="/var/log/monitor.log"
ALERT_THRESHOLD_CPU=80
ALERT_THRESHOLD_RAM=80
ALERT_THRESHOLD_DISK=90

log() {
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $1" >> "$LOGFILE"
}

CPU_LOAD=$(top -bn1 | grep "Cpu(s)" | awk -F'id,' '{ split($1, vs, ","); v=vs[length(vs)]; sub("%","",v); print 100 - v }')
RAM_USED=$(LC_ALL=C free | awk '/Mem:/ {printf "%.2f", $3/$2 * 100}' | sed 's/,/./')
DISK_USED=$(df / | awk 'END{gsub("%","",$5); print $5}')

echo "CPU_LOAD=$CPU_LOAD"
echo "RAM_USED=$RAM_USED"
echo "DISK_USED=$DISK_USED"

if [ "$(echo "$CPU_LOAD > $ALERT_THRESHOLD_CPU" | bc -l)" -eq 1 ]; then
    log "⚠️ Alerte CPU élevée : $CPU_LOAD%"
fi

if [ "$(echo "$RAM_USED > $ALERT_THRESHOLD_RAM" | bc -l)" -eq 1 ]; then
    log "⚠️ Alerte RAM élevée : $RAM_USED%"
fi

if [ "$DISK_USED" -gt "$ALERT_THRESHOLD_DISK" ]; then
    log "⚠️ Alerte espace disque faible : $DISK_USED% utilisé"
fi

if systemctl is-active --quiet ssh; then
    log "Service SSH actif"
else
    log "⚠️ Service SSH inactif"
fi

log "Charge CPU : $CPU_LOAD%, RAM utilisée : $RAM_USED%, Disque / utilisé : $DISK_USED%"

exit 0
