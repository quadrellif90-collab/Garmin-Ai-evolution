#!/usr/bin/env bash
# Check that the hand-written release notes for a tag exist before the tag is pushed.
#
#   bash scripts/check-release-notes.sh v0.1.1
#   bash scripts/check-release-notes.sh                  # tag on HEAD, if any
#   NOTES_DIR=/tmp/notes bash scripts/check-release-notes.sh v0.1.1
#
# The beta workflow reads docs/releases/<tag>.md and fails the job, after the tag is
# already on GitHub, when that file is missing or empty. Run this first to catch the
# mistake locally. The file must be committed: the job checks out the tagged tree, so a
# file that is only written or staged never reaches that run.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

NOTES_DIR="${NOTES_DIR:-docs/releases}"
tag="${1:-}"

if [[ -z "$tag" ]]; then
    tag="$(git describe --tags --exact-match 2>/dev/null || true)"
    if [[ -z "$tag" ]]; then
        echo "usage: bash scripts/check-release-notes.sh <tag>   (e.g. v0.1.1)" >&2
        echo "no tag on HEAD: pass the tag you are about to push" >&2
        exit 2
    fi
fi

if [[ ! "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.]+)?$ ]]; then
    echo "not a release tag: $tag (expected vX.Y.Z)" >&2
    exit 2
fi

notes="$NOTES_DIR/$tag.md"
if [[ ! -s "$notes" ]]; then
    echo "missing release notes: $notes" >&2
    echo "write the notes, commit them, then push $tag" >&2
    echo "the beta workflow fails without this file, before it calls gh" >&2
    exit 1
fi

rev="$tag"
if ! git rev-parse --verify --quiet "$rev^{commit}" >/dev/null; then
    rev="HEAD"
fi
if ! git cat-file -e "$rev:$notes" 2>/dev/null; then
    echo "release notes not committed: $notes" >&2
    echo "the beta job checks out the tagged tree, so commit the file before pushing $tag" >&2
    exit 1
fi

echo "ok: $notes ($(wc -c < "$notes" | tr -d ' ') bytes, committed)"
