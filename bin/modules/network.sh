#!/bin/bash
get_network_info() {
    hostname -I | awk '{print $1}'
}