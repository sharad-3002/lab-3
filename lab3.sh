#!/bin/bash

verboseFlag=""
if [[ "$1" == "-verbose" ]]; then
    verboseFlag="-verbose"
fi

# Deploy to server1
scp configure-host.sh remoteadmin@server1-mgmt:/root
ssh remoteadmin@server1-mgmt -- "/root/configure-host.sh $verboseFlag -name loghost -ip 192.168.16.3 -hostentry webhost 192.168.16.4"

# Deploy to server2
scp configure-host.sh remoteadmin@server2-mgmt:/root
ssh remoteadmin@server2-mgmt -- "/root/configure-host.sh $verboseFlag -name webhost -ip 192.168.16.4 -hostentry loghost 192.168.16.3"

# Update local VM host entries
./configure-host.sh $verboseFlag -hostentry loghost 192.168.16.3
./configure-host.sh $verboseFlag -hostentry webhost 192.168.16.4
