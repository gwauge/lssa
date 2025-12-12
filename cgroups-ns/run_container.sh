#!/usr/bin/env bash
set -e

usage() {
  cat <<EOF
Usage: $0 [-c cpu_percent] [-m memory_mb] <ns-name> <hostname>
  Example: $0 -c 60 -m 300 c1 container1

Options:
  -c    CPU quota in percent of a single CPU (default: 20)
  -m    Memory limit in MiB (default: 100)
  -h    Show this help message
EOF
}

CPU_PERCENT=20
MEMORY_LIMIT_MB=100
CPU_PERIOD_US=100000

while getopts ":c:m:h" opt; do
  case "$opt" in
    c)
      if ! [[ "$OPTARG" =~ ^[0-9]+$ ]]; then
        echo "Invalid CPU percent: $OPTARG" >&2
        usage
        exit 1
      fi
      if [ "$OPTARG" -le 0 ]; then
        echo "CPU percent must be greater than 0." >&2
        usage
        exit 1
      fi
      CPU_PERCENT="$OPTARG"
      ;;
    m)
      if ! [[ "$OPTARG" =~ ^[0-9]+$ ]]; then
        echo "Invalid memory value: $OPTARG" >&2
        usage
        exit 1
      fi
      if [ "$OPTARG" -le 0 ]; then
        echo "Memory limit must be greater than 0." >&2
        usage
        exit 1
      fi
      MEMORY_LIMIT_MB="$OPTARG"
      ;;
    h)
      usage
      exit 0
      ;;
    :)
      echo "Option -$OPTARG requires an argument." >&2
      usage
      exit 1
      ;;
    *)
      usage
      exit 1
      ;;
  esac
done

shift $((OPTIND - 1))

NS="$1"          # c1 or c2
HOSTNAME="$2"    # pretty name inside the container

if [ -z "$NS" ] || [ -z "$HOSTNAME" ]; then
  usage
  exit 1
fi

CG_ROOT="/sys/fs/cgroup"
CONTAINER_CG="$CG_ROOT/containers/$NS"

setup_cgroup() {
  # cgroup v2 check (simple heuristic)
  if [ ! -f "$CG_ROOT/cgroup.controllers" ]; then
    echo "cgroup v2 not found at $CG_ROOT (this script assumes v2)."
    exit 1
  fi

  # Create per-container cgroup
  sudo mkdir -p "$CONTAINER_CG"

  # Enable controllers in the parent cgroup
  sudo sh -c 'echo "+cpu +memory +pids" > /sys/fs/cgroup/containers/cgroup.subtree_control'

  # === Configure resource limits ===

  # CPU: derive quota for cpu.max based on requested percentage and fixed period.
  local quota_us=$((CPU_PERCENT * CPU_PERIOD_US / 100))
  if [ "$quota_us" -le 0 ]; then
    echo "Computed CPU quota is invalid (CPU_PERCENT=$CPU_PERCENT)." >&2
    exit 1
  fi
  printf "%d %d\n" "$quota_us" "$CPU_PERIOD_US" | sudo tee "$CONTAINER_CG/cpu.max" > /dev/null

  # alternative: set CPU cores
  # echo "0-1" | sudo tee "$CONTAINER_CG/cpuset.cpus" > /dev/null  # CPU cores
  # echo "0" | sudo tee "$CONTAINER_CG/cpuset.mems" > /dev/null  # NUMA node

  # Memory: convert MiB to bytes for memory.max.
  local memory_bytes=$((MEMORY_LIMIT_MB * 1024 * 1024))
  if [ "$memory_bytes" -le 0 ]; then
    echo "Computed memory limit is invalid (MEMORY_LIMIT_MB=$MEMORY_LIMIT_MB)." >&2
    exit 1
  fi
  printf "%d\n" "$memory_bytes" | sudo tee "$CONTAINER_CG/memory.max" > /dev/null

  # (optional) limit number of processes (PIDs)
  # echo 128 | sudo tee "$CONTAINER_CG/pids.max" > /dev/null

  # Move this script (and future children) into the cgroup
  # $$ is the current shell's PID
  echo $$ | sudo tee "$CONTAINER_CG/cgroup.procs" > /dev/null
}

setup_cgroup

# Now start the container inside its net namespace + new PID/mount/UTS/IPC namespaces.
# The process will automatically inherit the cgroup we just joined.
sudo ip netns exec "$NS" \
  unshare --fork --pid --mount-proc --uts --ipc --mount \
  bash -c "
    hostname '$HOSTNAME'
    echo '--- Inside container $HOSTNAME (netns=$NS) ---'
    echo 'PID namespace view:'
    ps aux
    echo
    echo 'Cgroup path from inside:'
    cat /proc/self/cgroup || true
    echo
    bash
  "
echo "Exited container $HOSTNAME."
echo "Usage stats:"
cat "$CONTAINER_CG/cpu.stat"

