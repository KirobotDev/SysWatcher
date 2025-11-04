#!/bin/bash
check_disk_alert() {
    DISK_USAGE=$(df -h / | awk 'NR==2{print $5}' | tr -d '%')
    if [ "$DISK_USAGE" -gt 90 ]; then
        echo "⚠️ Attention : disque presque plein ($DISK_USAGE%)"
    else
        echo ""
    fi
}