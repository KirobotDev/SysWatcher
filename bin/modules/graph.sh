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