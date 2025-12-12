#!/bin/bash

sudo ip netns exec c1 tc qdisc add dev veth-c1 root tbf rate 1mbit burst 32kbit latency 400ms
