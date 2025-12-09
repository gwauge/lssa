# !/bin/bash
set -e

# Delete qdisc from container 1
sudo ip netns exec c1 tc qdisc del dev veth-c1 root 2>/dev/null || true

# Delete namespaces
sudo ip netns del c1 2>/dev/null || true
sudo ip netns del c2 2>/dev/null || true

# Delete bridge
sudo ip link set br0 down 2>/dev/null || true
sudo ip link del br0 2>/dev/null || true

# Delete cgroups
for ns in c1 c2; do
  CG="/sys/fs/cgroup/containers/$ns"
  if [ -d "$CG" ]; then
    # should be empty (no cgroup.procs, no child cgroups)
    sudo rmdir "$CG" 2>/dev/null || true
  fi
done

# Optionally remove the parent directory if you’re done with the whole demo
sudo rmdir /sys/fs/cgroup/containers 2>/dev/null || true
