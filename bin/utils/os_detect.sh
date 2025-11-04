#!/bin/bash
detect_os() {
    uname -s | tr '[:upper:]' '[:lower:]'
}