#!/usr/bin/env bash
set -euo pipefail

chart_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/../../charts/viptt" && pwd)"
test_chart="$(mktemp -d "${TMPDIR:-/tmp}/viptt-helper-test.XXXXXX")"

cleanup() {
  rm -f "$test_chart/Chart.yaml" "$test_chart/values.yaml" \
    "$test_chart/templates/_helpers.tpl" "$test_chart/templates/app-name.yaml" \
    "$test_chart/tests/app-name_test.yaml"
  [ ! -d "$test_chart/templates" ] || rmdir "$test_chart/templates"
  [ ! -d "$test_chart/tests/__snapshot__" ] || rmdir "$test_chart/tests/__snapshot__"
  [ ! -d "$test_chart/tests" ] || rmdir "$test_chart/tests"
  rmdir "$test_chart"
}
trap cleanup EXIT

mkdir "$test_chart/templates" "$test_chart/tests"
cp "$chart_dir/Chart.yaml" "$chart_dir/values.yaml" "$test_chart/"
ln -s "$chart_dir/templates/_helpers.tpl" "$test_chart/templates/_helpers.tpl"

cat > "$test_chart/templates/app-name.yaml" <<'EOF'
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ include "viptt-app.appName" . | quote }}
EOF

cat > "$test_chart/tests/app-name_test.yaml" <<'EOF'
suite: app name helper
templates:
  - app-name.yaml
tests:
  - it: uses the default app name when branch configuration is absent
    asserts:
      - equal:
          path: metadata.name
          value: viptt-app
  - it: uses the configured app name when branches are disabled
    set:
      app.name: custom-app
      branch.enabled: false
    asserts:
      - equal:
          path: metadata.name
          value: custom-app
  - it: appends the branch name when branches are enabled
    set:
      app.name: custom-app
      branch.enabled: true
      branch.name: feature
    asserts:
      - equal:
          path: metadata.name
          value: custom-app-feature
EOF

helm unittest "$test_chart"
