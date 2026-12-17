#!/bin/bash

set -e
set -o nounset
set -o pipefail

THIS_SCRIPT_DIR=$(dirname "$0")
KIND_CONFIG_FILE="$THIS_SCRIPT_DIR/kind_config.yaml"
KIND_CLUSTER_NAME="${KIND_CLUSTER_NAME:-osparc-cluster}"

if ! command -v kind &> /dev/null; then
    echo "Error: kind is not installed. Run 'make -f local-k8s.Makefile install-k8s-tools' in charts/ (requires mise)."
    exit 1
fi

if ! command -v kubectl &> /dev/null; then
    echo "Error: kubectl is not installed. Run 'make -f local-k8s.Makefile install-k8s-tools' in charts/ (requires mise)."
    exit 1
fi

if kind get clusters | grep -q "^$KIND_CLUSTER_NAME$"; then
        echo "A cluster '$KIND_CLUSTER_NAME' is already up."
        exit 0
fi

if [[ ! -f "$KIND_CONFIG_FILE" ]]; then
    echo "Error: Configuration file $KIND_CONFIG_FILE not found."
    exit 1
fi

#
# create a k8s cluster
#

echo "Creating a local Kubernetes cluster named '$KIND_CLUSTER_NAME' using configuration from '$KIND_CONFIG_FILE'..."

kind create cluster --config "$KIND_CONFIG_FILE" --name "$KIND_CLUSTER_NAME"

#
# apply node-role labels
#

# node-role.kubernetes.io/* labels cannot be self-assigned by the kubelet
# (NodeRestriction admission), so they must be set via the API after creation.
# see https://github.com/kubernetes-sigs/kind/issues/3536

echo "Applying node-role labels ..."

kubectl label node --all \
    node-role.kubernetes.io/ops="" \
    node-role.kubernetes.io/simcore=""

#
#
# install Calico network CNI
#

# https://docs.tigera.io/calico/3.30/getting-started/kubernetes/kind

echo "Installing Calico network CNI ..."

kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.30.2/manifests/operator-crds.yaml
kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.30.2/manifests/tigera-operator.yaml

kubectl create -f https://raw.githubusercontent.com/projectcalico/calico/v3.30.2/manifests/custom-resources.yaml

while ! kubectl get pods -A -l k8s-app=calico-node 2>/dev/null | grep --quiet "Running"; do
    echo "[$(date)] Waiting for Calico pods to start...";
    sleep 1;
done

while ! kubectl api-resources --api-group=projectcalico.org | grep --ignore-case networkpolicy >/dev/null 2>&1; do
    echo "[$(date)] Waiting for Calico API resources to be available (e.g. NetworkPolicy)..."
    sleep 1
done

#
# network policies for kind-only namespaces (local-path-storage, calico-system, tigera-operator)
#

echo "Applying local cluster network policies ..."

kubectl apply -f "$THIS_SCRIPT_DIR/local_k8s_cluster_network_policies.yaml"
