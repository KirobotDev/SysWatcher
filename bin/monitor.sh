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