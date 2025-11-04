#!/bin/bash
echo "📦 Installation de SysWatch..."
echo "🔍 Vérification des dépendances..."
check_dep() {
    command -v "$1" >/dev/null 2>&1 || { echo "❌ $1 est requis. Installez-le avec '$2' ou équivalent."; exit 1; }
}
check_dep curl "sudo apt install curl"
check_dep top "sudo apt install procps"
check_dep gnuplot "sudo apt install gnuplot"
if ! command -v sensors >/dev/null 2>&1; then
    echo "⚠️ lm-sensors non installé (optionnel, pour température). Installez avec 'sudo apt install lm-sensors'."
fi
echo "🚀 Création de la structure du projet..."
mkdir -p bin bin/modules bin/utils config data data/graphs
echo "[]" > data/reports.json
cat > bin/monitor.sh <<'EOL'
#!/bin/bash
source "$(dirname "$0")/modules/cpu.sh"
source "$(dirname "$0")/modules/memory.sh"
source "$(dirname "$0")/modules/disk.sh"
source "$(dirname "$0")/modules/network.sh"
source "$(dirname "$0")/modules/temp.sh"
source "$(dirname "$0")/modules/alerts.sh"
source "$(dirname "$0")/modules/discord.sh"
source "$(dirname "$0")/modules/graph.sh"
source "$(dirname "$0")/modules/json_report.sh"
source "$(dirname "$0")/utils/config_loader.sh"
source "$(dirname "$0")/utils/colors.sh"
while true; do
    clear
    echo "${BLUE}=== SYSWATCH DASHBOARD ===${RESET}"
    echo "Machine : ${SYSTEM_NAME}"
    echo "Date : $(date)"
    echo ""
    CPU_INFO=$(get_cpu_usage)
    MEM_INFO=$(get_memory_usage)
    DISK_INFO=$(get_disk_usage)
    NET_INFO=$(get_network_info)
    TEMP_INFO=$(get_temperature)
    echo "CPU : $CPU_INFO"
    echo "RAM : $MEM_INFO"
    echo "DISQUE : $DISK_INFO"
    echo "IP : $NET_INFO"
    echo "TEMPÉRATURE : $TEMP_INFO"
    ALERT_MSG=$(check_disk_alert)
    MESSAGE="**${SYSTEM_NAME}** - Rapport système :
🧠 CPU : $CPU_INFO
💾 RAM : $MEM_INFO
📀 Disque : $DISK_INFO
🌐 IP : $NET_INFO
🌡️ Température : $TEMP_INFO
$ALERT_MSG"
    send_discord_message "$MESSAGE"
    generate_graph "$CPU_INFO" "$MEM_INFO" "$DISK_INFO"
    send_discord_graph "data/graphs/latest.png"
    save_json_report "$CPU_INFO" "$MEM_INFO" "$DISK_INFO" "$NET_INFO" "$TEMP_INFO" "$ALERT_MSG"
    sleep "${UPDATE_INTERVAL}"
done
EOL
cat > bin/modules/cpu.sh <<'EOL'
#!/bin/bash
get_cpu_usage() {
    top -bn1 | grep "Cpu(s)" | awk '{print $2 + $4 "%"}'
}
EOL
cat > bin/modules/memory.sh <<'EOL'
#!/bin/bash
get_memory_usage() {
    free -m | awk 'NR==2{printf "%.2f%%", $3*100/$2 }'
}
EOL
cat > bin/modules/disk.sh <<'EOL'
#!/bin/bash
get_disk_usage() {
    df -h / | awk 'NR==2{print $5}'
}
EOL
cat > bin/modules/network.sh <<'EOL'
#!/bin/bash
get_network_info() {
    hostname -I | awk '{print $1}'
}
EOL
cat > bin/modules/temp.sh <<'EOL'
#!/bin/bash
get_temperature() {
    if command -v sensors >/dev/null 2>&1; then
        sensors | grep -m 1 'Core 0' | awk '{print $3}' | tr -d '+°C' || echo "Non disponible"
    else
        echo "Non disponible"
    fi
}
EOL
cat > bin/modules/alerts.sh <<'EOL'
#!/bin/bash
check_disk_alert() {
    DISK_USAGE=$(df -h / | awk 'NR==2{print $5}' | tr -d '%')
    if [ "$DISK_USAGE" -gt 90 ]; then
        echo "⚠️ Attention : disque presque plein ($DISK_USAGE%)"
    else
        echo ""
    fi
}
EOL
cat > bin/modules/discord.sh <<'EOL'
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
EOL
cat > bin/modules/graph.sh <<'EOL'
#!/bin/bash
generate_graph() {
    local cpu="$1"
    local mem="$2"
    local disk="$3"
    if ! command -v gnuplot >/dev/null 2>&1; then
        echo "⚠️ gnuplot non installé, graphique non généré"
        return 1
    fi
    cpu_val=$(echo "$cpu" | tr -d '%')
    mem_val=$(echo "$mem" | tr -d '%')
    disk_val=$(echo "$disk" | tr -d '%')
    mkdir -p data/graphs
    cat <<EOL > /tmp/syswatch_plot.gnu
set terminal png size 600,400
set output 'data/graphs/latest.png'
set title "Rapport SysWatch - ${SYSTEM_NAME}"
set style data histograms
set style histogram cluster gap 1
set style fill solid
set boxwidth 0.3
set xtics ("CPU" 0, "RAM" 1, "Disque" 2)
set yrange [0:100]
set ylabel "Utilisation (%)"
plot '-' using 1:xtic(2) title "Métriques"
$cpu_val CPU
$mem_val RAM
$disk_val Disque
EOL
    gnuplot /tmp/syswatch_plot.gnu
    rm -f /tmp/syswatch_plot.gnu
}
EOL
cat > bin/modules/json_report.sh <<'EOL'
#!/bin/bash
save_json_report() {
    local cpu="$1"
    local mem="$2"
    local disk="$3"
    local net="$4"
    local temp="$5"
    local alert="$6"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    mkdir -p data
    report="{\"timestamp\":\"$timestamp\",\"cpu\":\"$cpu\",\"ram\":\"$mem\",\"disk\":\"$disk\",\"ip\":\"$net\",\"temperature\":\"$temp\",\"alert\":\"$alert\"}"
    if [ -f "data/reports.json" ] && [ -s "data/reports.json" ]; then
        sed -i '$ s/]$/,]/' data/reports.json
        echo "$report" >> data/reports.json
    else
        echo "[$report]" > data/reports.json
    fi
}
EOL
cat > bin/utils/colors.sh <<'EOL'
#!/bin/bash
BLUE='\033[0;34m'
RESET='\033[0m'
EOL
cat > bin/utils/os_detect.sh <<'EOL'
#!/bin/bash
detect_os() {
    uname -s | tr '[:upper:]' '[:lower:]'
}
EOL
cat > bin/utils/config_loader.sh <<'EOL'
#!/bin/bash
CONFIG_FILE="$(dirname "$0")/../../config/config.env"
if [ -f "$CONFIG_FILE" ]; then
    source "$CONFIG_FILE"
else
    echo "⚠️ Fichier de config introuvable : $CONFIG_FILE"
    exit 1
fi
EOL
cat > bin/utils/logger.sh <<'EOL'
#!/bin/bash
log() {
    local message="$1"
    echo "$(date '+%Y-%m-%d %H:%M:%S') - $message" >> syswatch.log
}
EOL
cat > .gitignore <<'EOL'
config/config.env
data/reports.json
data/graphs/*.png
*.log
*.tmp
EOL
cat > README.md <<'EOL'
# SysWatch
SysWatch est un outil de surveillance système léger écrit en Bash. Il collecte des métriques (CPU, RAM, disque, réseau, température) et les envoie à un salon Discord via un webhook, tout en générant des graphiques PNG et des rapports JSON.
## Fonctionnalités
- Surveillance CPU, RAM, disque, réseau, température.
- Envoi des rapports à Discord via webhook.
- Génération de graphiques PNG envoyés sur Discord.
- Sauvegarde des rapports en JSON.
- Configuration via un fichier sécurisé (`config.env`).
- Alertes pour disque presque plein (>90%).
- Installation interactive via `install.sh`.
## Prérequis
- Bash
- `curl` (envoi Discord)
- `procps` (commande `top`)
- `lm-sensors` (optionnel, pour température)
- `gnuplot` (graphiques)
## Installation
1. Clonez le dépôt ou dézippez l'archive.
2. Exécutez :
   ```bash
   chmod +x install.sh
   ./install.sh