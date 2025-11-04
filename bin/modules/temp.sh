#!/bin/bash
get_temperature() {
    if command -v sensors >/dev/null 2>&1; then
        sensors | grep -m 1 'Core 0' | awk '{print $3}' | tr -d '+°C' || echo "Non disponible"
    else
        echo "Non disponible"
    fi
}