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