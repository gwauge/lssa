#!/bin/bash

set -e

# 1. Create a bridge that will act like docker0
sudo ip link add br0 type bridge
sudo ip addr add 10.10.0.1/24 dev br0
sudo ip link set br0 up

# 2. Create net namespaces for 2 containers
sudo ip netns add c1
sudo ip netns add c2

########## Container 1 ##########
# veth pair: one end in c1, one end in host namespace attached to br0
sudo ip link add veth-c1 type veth peer name veth-c1-br
sudo ip link set veth-c1 netns c1
sudo ip link set veth-c1-br master br0
sudo ip link set veth-c1-br up

sudo ip netns exec c1 ip addr add 10.10.0.2/24 dev veth-c1
sudo ip netns exec c1 ip link set veth-c1 up
sudo ip netns exec c1 ip link set lo up

########## Container 2 ##########
sudo ip link add veth-c2 type veth peer name veth-c2-br
sudo ip link set veth-c2 netns c2
sudo ip link set veth-c2-br master br0
sudo ip link set veth-c2-br up

sudo ip netns exec c2 ip addr add 10.10.0.3/24 dev veth-c2
sudo ip netns exec c2 ip link set veth-c2 up
sudo ip netns exec c2 ip link set lo up

# 3. Test connectivity between the two containers
# sudo ip netns exec c1 ping -c 2 10.10.0.3
# sudo ip netns exec c2 ping -c 2 10.10.0.2
