#!/bin/sh
# What CI runs: the format check, the build, the tests, the docs build and
# the snippet check. "make check" runs this script. The tests need the
# OpenSearch of scripts/search-up.sh.
set -eu

gleam format --check src test dev
gleam build --warnings-as-errors
gleam test
gleam docs build
gleam run -m dream_snippets

set -- --all --exceptions
if [ -n "${BRANCH:-}" ] && [ -n "${BASE:-}" ]; then
    set -- "$@" --branch="$BRANCH" --base="origin/$BASE"
fi
if [ "${EVENT:-}" = pull_request ]; then
    set -- "$@" --pull-request=build/pull_request.json
fi
gleam run -m our_standards -- check "$@"
