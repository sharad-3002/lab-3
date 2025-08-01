#!/bin/bash

# Ignore termination signals
trap '' TERM HUP INT

verbose=false
desiredName=""
desiredIP=""
entryName=""
entryIP=""

# Log helper
log_change() {
    logger "$1"
    $verbose && echo "$1"
}

# Argument parser
while [[ "$1" != "" ]]; do
    case "$1" in
        -verbose)
            verbose=true
            ;;
        -name)
            shift
            desiredName="$1"
            ;;
        -ip)
            shift
            desiredIP="$1"
            ;;
        -hostentry)
            shift
            entryName="$1"
            shift
            entryIP="$1"
            ;;
    esac
    shift
done

# Change hostname
if [[ -n "$desiredName" ]]; then
    currentName=$(hostname)
    if [[ "$currentName" != "$desiredName" ]]; then
        echo "$desiredName" > /etc/hostname
        hostnamectl set-hostname "$desiredName"
        sed -i "/127.0.1.1/d" /etc/hosts
        echo "127.0.1.1 $desiredName" >> /etc/hosts
        log_change "Hostname changed to $desiredName"
    else
        $verbose && echo "Hostname already set to $desiredName"
    fi
fi

# Change IP using netplan
if [[ -n "$desiredIP" ]]; then
    interface=$(ip -o -4 route show to default | awk '{print $5}')
    currentIP=$(ip -4 addr show "$interface" | grep -oP '(?<=inet\s)\d+(\.\d+){3}')
    if [[ "$currentIP" != "$desiredIP" ]]; then
        netplanFile="/etc/netplan/01-netcfg.yaml"
        cat > "$netplanFile" <<EOF
network:
  version: 2
  ethernets:
    $interface:
      dhcp4: no
      addresses:
        - $desiredIP/24
      gateway4: 192.168.16.1
      nameservers:
        addresses: [8.8.8.8]
EOF
        netplan apply
        log_change "IP address changed to $desiredIP on $interface"
    else
        $verbose && echo "IP already set to $desiredIP"
    fi
fi

# Update /etc/hosts
if [[ -n "$entryName" && -n "$entryIP" ]]; then
    if grep -q "$entryName" /etc/hosts; then
        $verbose && echo "Entry for $entryName already in /etc/hosts"
    else
        echo "$entryIP $entryName" >> /etc/hosts
        log_change "Added $entryName with IP $entryIP to /etc/hosts"
    fi
fi
