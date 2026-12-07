#!/bin/bash

# --- CONFIGURATION ---
# Chemin sur l'hôte AlmaLinux où sont stockés tes ISO (monté dans Podman)
ISO_DIR="storage/"

# Nom ou ID de ton conteneur Podman (optionnel : laisse vide si tu n'as pas besoin de relancer un scan)
CONTAINER_NAME="storage_arrera"

# UID:GID de l'utilisateur web dans le conteneur (33:33 pour www-data sur Debian/Ubuntu/Nextcloud, 48:48 pour Apache sur RHEL/Alma)
WEB_UID=33
WEB_GID=33
# ---------------------

if [ ! -d "$ISO_DIR" ]; then
    echo "Erreur : Le dossier $ISO_DIR n'existe pas."
    exit 1
fi

echo "1. Application des permissions POSIX (dossiers 755, fichiers 644)..."
find "$ISO_DIR" -type d -exec chmod 755 {} +
find "$ISO_DIR" -type f -exec chmod 644 {} +

echo "2. Attribution du propriétaire pour le conteneur..."
# Si tu tournes en Podman rootless, podman unshare permet de mapper l'UID interne du conteneur
if [ "$EUID" -ne 0 ]; then
    podman unshare chown -R ${WEB_UID}:${WEB_GID} "$ISO_DIR"
else
    chown -R ${WEB_UID}:${WEB_GID} "$ISO_DIR"
fi

echo "3. Restauration du contexte SELinux pour Podman (container_file_t)..."
if command -v chcon &> /dev/null && sestatus | grep -q "enabled"; then
    chcon -Rt container_file_t "$ISO_DIR"
    echo "Contexte SELinux appliqué avec succès."
else
    echo "SELinux non actif ou chcon introuvable, étape ignorée."
fi

echo "Droits mis a jour"
