#!/bin/bash
sudo ip netns exec c1 tc qdisc del dev veth-c1 root 2>/dev/null || true
