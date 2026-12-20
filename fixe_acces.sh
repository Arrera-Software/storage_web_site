#!/bin/bash
# Remet les droits du dossier des ISO :
#  - ton utilisateur reste propriétaire, pour pouvoir envoyer des fichiers
#  - Apache (dans le conteneur) a seulement besoin de lire (755 / 644)
# A lancer avec ton utilisateur normal, sans sudo.

set -e

# Chemin relatif au script, pour pouvoir le lancer depuis n'importe où
ISO_DIR="$(cd "$(dirname "$0")" && pwd)/storage"

if [ "$EUID" -eq 0 ]; then
    echo "Erreur : lance ce script sans sudo."
    exit 1
fi

if [ ! -d "$ISO_DIR" ]; then
    echo "Erreur : Le dossier $ISO_DIR n'existe pas."
    exit 1
fi

echo "1. Attribution du propriétaire ($(id -un))..."
# En Podman rootless, 0:0 dans "podman unshare" correspond à ton utilisateur sur l'hôte
podman unshare chown -R 0:0 "$ISO_DIR"

echo "2. Application des permissions (dossiers 755, fichiers 644)..."
find "$ISO_DIR" -type d -exec chmod 755 {} +
find "$ISO_DIR" -type f -exec chmod 644 {} +

echo "3. Contexte SELinux pour Podman (container_file_t)..."
if command -v getenforce &> /dev/null && [ "$(getenforce)" != "Disabled" ]; then
    chcon -R -t container_file_t "$ISO_DIR"
else
    echo "SELinux non actif, étape ignorée."
fi

echo "Droits mis a jour"
