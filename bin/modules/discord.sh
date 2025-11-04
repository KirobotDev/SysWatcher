#!/bin/bash
source "$(dirname "$0")/../utils/config_loader.sh"
send_discord_message() {
    local content="$1"
    if [ -z "$DISCORD_WEBHOOK_URL" ]; then
        echo "❌ Webhook Discord non configuré"
        return 1
    fi
    curl -H "Content-Type: application/json" \
         -X POST \
         -d "{\"content\": \"$content\"}" \
         "$DISCORD_WEBHOOK_URL" >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        echo "✅ Message envoyé sur Discord"
    else
        echo "❌ Erreur lors de l'envoi du message"
    fi
}
send_discord_graph() {
    local file="$1"
    if [ -z "$DISCORD_WEBHOOK_URL" ] || [ ! -f "$file" ]; then
        echo "❌ Webhook ou fichier graphique manquant"
        return 1
    fi
    curl -F "file=@$file" "$DISCORD_WEBHOOK_URL" >/dev/null 2>&1
    if [ $? -eq 0 ]; then
        echo "✅ Graphique envoyé sur Discord"
    else
        echo "❌ Erreur lors de l'envoi du graphique"
    fi
}