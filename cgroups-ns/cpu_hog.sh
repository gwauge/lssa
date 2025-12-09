#!/bin/bash

set -e

yes > /dev/null &

echo "CPU hog process started."

read -n 1 -s -r -p "Press any key to continue"

pkill yes
echo -e "\nCPU hog process terminated."
