#!/usr/bin/env bash
# One quality stage over this repository's tooling, scripts and workflows; the exit code is the result.
#   quality.sh lint      ruff check over tooling/ (rules in pyproject.toml)
#   quality.sh format    ruff format --check over tooling/
#   quality.sh types     mypy over tooling/
#   quality.sh coverage  the tooling unit tests under coverage.py with a floor (quality.coverageFloor)
#   quality.sh shell     shellcheck, warning and above, over every *.sh outside selftest/fixtures
#   quality.sh actions   actionlint over the workflows, this repository's and the consumer kit's
# The tools come from PATH: the quality job installs them from the pins in policy/constants.json (tools).
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$root"
constants=policy/constants.json
stage="${1:-}"

case "$stage" in
  lint) ruff check --no-cache tooling ;;
  format) ruff format --no-cache --check tooling ;;
  types) mypy --cache-dir=/dev/null tooling ;;
  coverage)
    floor="$(jq -er '.quality.coverageFloor' "$constants")"
    work="$(mktemp -d)"
    trap 'rm -rf "$work"' EXIT
    export COVERAGE_FILE="$work/data"
    coverage run --branch --source=tooling/practice_ci -m unittest discover -s tooling/tests -t .
    measured="$(coverage report --precision=2 | awk '$1 == "TOTAL" { gsub("%", "", $NF); print $NF }')"
    echo "quality: coverage $measured floor $floor"
    awk -v m="$measured" -v f="$floor" 'BEGIN { exit !(m + 0 >= f + 0) }'
    ;;
  shell)
    find . -name '*.sh' -not -path './.git/*' -not -path './selftest/fixtures/*' -print0 | sort -z \
      | xargs -0 shellcheck --shell=bash --severity=warning
    ;;
  actions)
    actionlint \
      -ignore 'property "workflow_repository" is not defined' \
      -ignore 'property "workflow_sha" is not defined' \
      -ignore 'shellcheck reported issue in this script: SC[0-9]+:info:' \
      .github/workflows/*.yml consumer/.github/workflows/*.yml
    ;;
  *) echo "usage: quality.sh lint|format|types|coverage|shell|actions" >&2; exit 2 ;;
esac
