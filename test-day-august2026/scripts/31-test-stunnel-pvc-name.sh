#!/usr/bin/env bash
# MTA-8259: compare two Crane releases or check a downstream mta-ops build.
set -euo pipefail

if [[ $# -ne 2 ]]; then
  printf 'Usage: bash %s <crane-v0.11.0> <crane-v0.11.1>\n       bash %s --mta-ops <binary>\n' "$0" "$0" >&2
  exit 2
fi

old=
fixed=$(realpath "$2")
if [[ $1 == --mta-ops ]]; then
  "$fixed" version
else
  old=$(realpath "$1")
  "$old" version | grep -Eq '^[[:space:]]*Version: v0\.11\.0$'
  "$fixed" version | grep -Eq '^[[:space:]]*Version: v0\.11\.1$'
fi

context=${KUBE_CONTEXT:-minikube}
storage_class=${STORAGE_CLASS:-standard}
ingress_class=${INGRESS_CLASS:-nginx}
subdomain=${SUBDOMAIN:-$(minikube -p "$context" ip).nip.io}
transfer_image=${TRANSFER_IMAGE:-quay.io/konveyor/rsync-transfer:latest}
k=(kubectl --context "$context")
work=$(mktemp -d "${TMPDIR:-/tmp}/mta-8259.XXXXXX")
printf 'Logs and transfer reports: %s\n' "$work"

short=smoke-data
long=persistence-rotation-test-2-urdmjod-nyi-server-0
invalid=stunnel-config-server-persistence-rotation-test-2-urdmjod-nyi-
marker=mta-8259-stunnel-regression
namespaces=()

cleanup() {
  if ((${#namespaces[@]})); then
    "${k[@]}" delete namespace "${namespaces[@]}" --ignore-not-found --wait=false
  fi
}
trap cleanup EXIT

new_namespace() {
  local -n result=$1
  result=$("${k[@]}" create -f - -o jsonpath='{.metadata.name}' <<'YAML'
apiVersion: v1
kind: Namespace
metadata:
  generateName: mta-8259-
YAML
  )
  namespaces+=("$result")
}

mount_pvc() {
  local ns=$1 claim=$2 pod=$3 command=$4
  "${k[@]}" -n "$ns" create -f - <<YAML || return 1
apiVersion: v1
kind: Pod
metadata:
  name: $pod
spec:
  restartPolicy: Never
  containers:
  - name: data
    image: docker.io/library/busybox:1.36
    command: [sh, -ec, "$command"]
    volumeMounts:
    - name: data
      mountPath: /data
  volumes:
  - name: data
    persistentVolumeClaim:
      claimName: $claim
YAML
  "${k[@]}" -n "$ns" wait --for=jsonpath='{.status.phase}'=Succeeded "pod/$pod" --timeout=90s
}

seed() {
  local claim=$1
  "${k[@]}" -n "$src" create -f - <<YAML
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: $claim
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: $storage_class
  resources:
    requests:
      storage: 1Gi
YAML
  mount_pvc "$src" "$claim" seed "printf '%s' '$marker' > /data/marker"
  "${k[@]}" -n "$src" delete pod seed --timeout=60s
}

transfer() {
  local binary=$1 case_name=$2 target=$3 source_claim=$4 dest_claim=$5
  timeout 180s "$binary" --audit-log "$work/$case_name.audit.log" transfer-pvc \
    --source-context "$context" --destination-context "$context" \
    --pvc-namespace "$src:$target" --pvc-name "$source_claim:$dest_claim" \
    --endpoint nginx-ingress --ingress-class "$ingress_class" --subdomain "$subdomain" \
    --dest-storage-class "$storage_class" --dest-storage-requests 1Gi \
    --source-image "$transfer_image" --destination-image "$transfer_image" \
    --verify --output "$work/$case_name.json" > "$work/$case_name.log" 2>&1
}

assert_fixed_transfer() {
  local case_name=$1 source_claim=$2 dest_claim=$3 rc=0
  transfer "$fixed" "$case_name" "$good_target" "$source_claim" "$dest_claim" || rc=$?
  if [[ $rc -ne 0 ]] || ! jq -e '.exitCode == 0' "$work/$case_name.json" >/dev/null; then
    printf 'FAIL: %s did not complete with rsync exit 0 (CLI exit %s). See %s/%s.log\n' "$case_name" "$rc" "$work" "$case_name" >&2
    return 1
  fi
  if ! mount_pvc "$good_target" "$dest_claim" "$case_name" 'cat /data/marker' ||
     [[ $("${k[@]}" -n "$good_target" logs "$case_name") != "$marker" ]]; then
    printf 'FAIL: %s did not return the seeded marker\n' "$case_name" >&2
    return 1
  fi
  printf 'PASS: %s copied the marker (rsync exit 0)\n' "$case_name"
}

new_namespace src
new_namespace good_target
seed "$short"
seed "$long"

if [[ -n $old ]]; then
  new_namespace bad_target
  rc=0
  transfer "$old" old-long-dest "$bad_target" "$short" "$long" || rc=$?
  if [[ $rc -eq 0 ]] || ! grep -Fq "ConfigMap \"$invalid\" is invalid: metadata.name" "$work/old-long-dest.log"; then
    printf 'FAIL: expected v0.11.0 to reject the exact ConfigMap name (exit %s). See %s/old-long-dest.log\n' "$rc" "$work" >&2
    exit 1
  fi
  printf 'PASS: v0.11.0 reproduced MTA-8259 with %s\n' "$invalid"
fi

failed=0
assert_fixed_transfer fixed-long-dest "$short" "$long" || failed=1
assert_fixed_transfer fixed-long-source "$long" renamed-pvc || failed=1
exit "$failed"
