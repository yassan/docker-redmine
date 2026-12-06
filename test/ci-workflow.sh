#!/bin/bash
set -euo pipefail

ROOT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
WORKFLOW=${ROOT_DIR}/.github/workflows/build.yml
IMAGE_WORKFLOW=${ROOT_DIR}/.github/workflows/build-image.yml

grep -Fq 'IMAGE_REPO: ghcr.io/yassan/redmine' "${IMAGE_WORKFLOW}"
grep -Fq 'flavor: redmine' "${IMAGE_WORKFLOW}"
grep -Fq 'version: 7.0.4' "${IMAGE_WORKFLOW}"
grep -Fq 'flavor: redmica' "${IMAGE_WORKFLOW}"
grep -Fq 'version: 4.2.1' "${IMAGE_WORKFLOW}"
grep -Fq 'push: false' "${IMAGE_WORKFLOW}"
grep -Fq "github.event_name == 'push' && startsWith(github.ref, 'refs/tags/v')" "${WORKFLOW}"
grep -Fq 'needs: static-tests' "${WORKFLOW}"
grep -Fq 'packages: write' "${WORKFLOW}"
grep -Fq 'publish: true' "${WORKFLOW}"
grep -Fq 'default: false' "${IMAGE_WORKFLOW}"
grep -Fq 'registry: ghcr.io' "${IMAGE_WORKFLOW}"
grep -Fq 'password: ${{ secrets.GITHUB_TOKEN }}' "${IMAGE_WORKFLOW}"
grep -Fq 'make ci-smoke' "${IMAGE_WORKFLOW}"
grep -Fq 'CI_RUBY_VERSION:' "${IMAGE_WORKFLOW}"
grep -Fq 'steps.build.outputs.digest' "${IMAGE_WORKFLOW}"

# A partial re-run can start at a job that performs writes.
for condition in \
  "github.repository == 'yassan/docker-redmine' &&" \
  "github.actor == 'yassan' &&" \
  "github.triggering_actor == 'yassan' &&"; do
  if [[ $(grep -Fc -- "${condition}" "${WORKFLOW}") != 4 ]]; then
    echo "expected all CI jobs to check: ${condition}" >&2
    exit 1
  fi
done

for condition in \
  "(github.event_name != 'pull_request' ||" \
  "github.event.pull_request.head.repo.full_name == github.repository)"; do
  if [[ $(grep -Fc -- "${condition}" "${WORKFLOW}") != 2 ]]; then
    echo "expected both jobs that can run for PRs to check: ${condition}" >&2
    exit 1
  fi
done

if grep -Eq 'sameersbn/redmine|DOCKERHUB_(USERNAME|TOKEN)' "${WORKFLOW}" "${IMAGE_WORKFLOW}"; then
  echo 'old registry settings remain in CI workflows' >&2
  exit 1
fi

echo 'CI workflow contract tests passed'
