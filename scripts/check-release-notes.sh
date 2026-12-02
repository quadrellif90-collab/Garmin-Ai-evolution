#!/usr/bin/env bash
# Check that the hand-written release notes for a tag exist before the tag is pushed.
#
#   bash scripts/check-release-notes.sh v0.1.1
#   bash scripts/check-release-notes.sh                  # tag on HEAD, if any
#   bash scripts/check-release-notes.sh v0.1.0 --from-ref origin/main
#   NOTES_DIR=/tmp/notes bash scripts/check-release-notes.sh v0.1.1
#
# The beta workflow reads docs/releases/<tag>.md and fails the job, after the tag is
# already on GitHub, when that file is missing or empty. Run this first to catch the
# mistake locally. The file must be committed: the job checks out the tagged tree, so a
# file that is only written or staged never reaches that run.
#
# --from-ref REF is for a rerun of a Release that is already published: when the tag
# tree has no notes file and the worktree has none either, the notes are taken from REF
# and written to docs/releases/<tag>.md, so the release can use them. A tag pushed for
# the first time is always checked against its own tree, never against REF.
set -euo pipefail

cd "$(git rev-parse --show-toplevel)"

NOTES_DIR="${NOTES_DIR:-docs/releases}"
tag=""
from_ref=""

while [[ $# -gt 0 ]]; do
    case "$1" in
        --from-ref)
            if [[ $# -lt 2 ]]; then
                echo "--from-ref needs a ref (e.g. origin/main)" >&2
                exit 2
            fi
            from_ref="$2"
            shift 2
            ;;
        -*)
            echo "unknown option: $1" >&2
            echo "usage: bash scripts/check-release-notes.sh <tag> [--from-ref <ref>]" >&2
            exit 2
            ;;
        *)
            if [[ -n "$tag" ]]; then
                echo "only one tag can be checked: got $tag and $1" >&2
                exit 2
            fi
            tag="$1"
            shift
            ;;
    esac
done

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
rev="$tag"
if ! git rev-parse --verify --quiet "$rev^{commit}" >/dev/null; then
    rev="HEAD"
fi

if [[ -s "$notes" ]] && git cat-file -e "$rev:$notes" 2>/dev/null; then
    echo "ok: $notes ($(wc -c < "$notes" | tr -d ' ') bytes, committed)"
    exit 0
fi

if [[ ! -e "$notes" && -n "$from_ref" ]] && git cat-file -e "$from_ref:$notes" 2>/dev/null; then
    git show "$from_ref:$notes" > "$notes"
    if [[ -s "$notes" ]]; then
        echo "ok: $notes ($(wc -c < "$notes" | tr -d ' ') bytes, from $from_ref; the tag tree has no notes file)"
        exit 0
    fi
    rm -f "$notes"
fi

if [[ ! -s "$notes" ]]; then
    echo "missing release notes: $notes" >&2
    echo "write the notes, commit them, then push $tag" >&2
    echo "the beta workflow fails without this file, before it calls gh" >&2
    exit 1
fi

echo "release notes not committed: $notes" >&2
echo "the beta job checks out the tagged tree, so commit the file before pushing $tag" >&2
exit 1
