#!/bin/bash
CONFIG_FILE="$(dirname "$0")/../../config/config.env"
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
else
    echo "⚠️ Fichier de config introuvable : $CONFIG_FILE"
    exit 1
fi