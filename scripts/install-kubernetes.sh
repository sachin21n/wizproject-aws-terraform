
#!/bin/bash
set -Eeuo pipefail

# ============================================================
# Kubernetes Installation Script
# OS: Ubuntu 24.04 LTS
# Kubernetes: v1.38
# Container Runtime: containerd
# CNI: Flannel
# Pod Network: 10.244.0.0/16
# ============================================================

K8S_VERSION="v1.38"
POD_CIDR="10.244.0.0/16"
CONTAINERD_CONFIG="/etc/containerd/config.toml"
FLANNEL_URL="https://github.com/flannel-io/flannel/releases/latest/download/kube-flannel.yml"

log() {
    echo
    echo "============================================================"
    echo "$1"
    echo "============================================================"
}

error_exit() {
    echo "ERROR: $1" >&2
    exit 1
}

if [[ "$EUID" -ne 0 ]]; then
    error_exit "Run this script with sudo."
fi

if ! grep -q "Ubuntu 24.04" /etc/os-release; then
    error_exit "This script is intended for Ubuntu 24.04 LTS."
fi

ACTUAL_USER="${SUDO_USER:-ubuntu}"

if ! id "$ACTUAL_USER" >/dev/null 2>&1; then
    error_exit "Could not identify the normal Linux user."
fi

log "STEP 1: Updating Ubuntu"

apt-get update
DEBIAN_FRONTEND=noninteractive apt-get upgrade -y

log "STEP 2: Installing required packages"

apt-get install -y \
    apt-transport-https \
    ca-certificates \
    curl \
    gpg \
    socat \
    conntrack

log "STEP 3: Configuring Linux kernel modules"

cat > /etc/modules-load.d/k8s.conf <<EOF
overlay
br_netfilter
EOF

modprobe overlay
modprobe br_netfilter

log "STEP 4: Configuring Kubernetes network settings"

cat > /etc/sysctl.d/k8s.conf <<EOF
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF

sysctl --system

log "STEP 5: Disabling swap"

swapoff -a

if grep -qE '^[^#].*\sswap\s' /etc/fstab; then
    sed -i -E '/^[^#].*\sswap\s/s/^/#/' /etc/fstab
fi

log "STEP 6: Installing containerd"

if ! command -v containerd >/dev/null 2>&1; then
    apt-get install -y containerd
else
    echo "containerd is already installed."
fi

log "STEP 7: Configuring containerd"

mkdir -p /etc/containerd

if [[ ! -f "$CONTAINERD_CONFIG" ]]; then
    containerd config default > "$CONTAINERD_CONFIG"
fi

if grep -q 'SystemdCgroup = false' "$CONTAINERD_CONFIG"; then
    sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' "$CONTAINERD_CONFIG"
fi

if ! grep -q 'SystemdCgroup = true' "$CONTAINERD_CONFIG"; then
    error_exit "Could not configure SystemdCgroup. Check containerd config."
fi

systemctl enable containerd
systemctl restart containerd

systemctl is-active --quiet containerd || error_exit "containerd failed to start."

log "STEP 8: Adding the official Kubernetes package repository"

mkdir -p -m 755 /etc/apt/keyrings

curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/Release.key" \
    | gpg --dearmor --yes -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

chmod 644 /etc/apt/keyrings/kubernetes-apt-keyring.gpg

cat > /etc/apt/sources.list.d/kubernetes.list <<EOF
deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_VERSION}/deb/ /
EOF

apt-get update

log "STEP 9: Installing Kubernetes components"

apt-get install -y kubelet kubeadm kubectl

apt-mark hold kubelet kubeadm kubectl

systemctl enable kubelet

log "STEP 10: Detecting Kubernetes cluster"

if [[ -f /etc/kubernetes/admin.conf ]]; then
    echo "Existing Kubernetes cluster detected."
    echo "Skipping kubeadm init to protect the existing cluster."
else
    log "STEP 11: Initializing Kubernetes control plane"

    NODE_IP=$(ip -4 route get 1.1.1.1 | awk '{for(i=1;i<=NF;i++) if($i=="src") {print $(i+1); exit}}')

    if [[ -z "$NODE_IP" ]]; then
        error_exit "Could not detect the EC2 private IP address."
    fi

    echo "Using node IP: $NODE_IP"

    kubeadm init \
        --apiserver-advertise-address="$NODE_IP" \
        --pod-network-cidr="$POD_CIDR"
fi

log "STEP 12: Configuring kubectl for the normal Linux user"

USER_HOME=$(getent passwd "$ACTUAL_USER" | cut -d: -f6)

mkdir -p "$USER_HOME/.kube"

cp -f /etc/kubernetes/admin.conf "$USER_HOME/.kube/config"

chown -R "$ACTUAL_USER":"$ACTUAL_USER" "$USER_HOME/.kube"

log "STEP 13: Installing Flannel CNI"

runuser -u "$ACTUAL_USER" -- kubectl apply -f "$FLANNEL_URL"

log "STEP 14: Waiting for Flannel to become ready"

runuser -u "$ACTUAL_USER" -- kubectl rollout status \
    daemonset/kube-flannel-ds \
    -n kube-flannel \
    --timeout=180s

log "STEP 15: Allowing application workloads on control-plane"

runuser -u "$ACTUAL_USER" -- kubectl taint nodes --all \
    node-role.kubernetes.io/control-plane- 2>/dev/null || true

log "STEP 16: Verifying Kubernetes installation"

runuser -u "$ACTUAL_USER" -- kubectl get nodes -o wide

echo
runuser -u "$ACTUAL_USER" -- kubectl get pods -A

log "KUBERNETES INSTALLATION / VERIFICATION COMPLETED"

echo "Kubernetes version:"
kubeadm version -o short

echo
echo "Containerd status:"
systemctl is-active containerd

echo
echo "Kubectl is configured for user: $ACTUAL_USER"

