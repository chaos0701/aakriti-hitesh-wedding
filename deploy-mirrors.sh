#!/usr/bin/env bash
# Publishes the current commit to the extra GitHub Pages repos that serve the
# site's subdomains (invite. and card.thehiteshaakritiwedding.in). GitHub Pages
# allows one custom domain per repo, so each copy lives in its own repo and
# differs only in its CNAME file. The card copy also has the bride's family name
# taken out of index.html before it is published, so it appears nowhere on it.
# Run it after every push to the main site. Needs git and the GitHub CLI (gh).
#   ./deploy-mirrors.sh          # all subdomains
#   ./deploy-mirrors.sh card     # just one
set -euo pipefail
APEX="thehiteshaakritiwedding.in"
BASE="aakriti-hitesh-wedding"
SUBS=(invite card)
[ "$#" -gt 0 ] && SUBS=("$@")
cd "$(dirname "$0")"
OWNER="$(gh api user -q .login)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

mirror() {
  local SUB="$1" REPO="$BASE-$1" DOMAIN="$1.$APEX" NEW=0
  local URL="https://github.com/$OWNER/$REPO.git" BLOB TREE PARENT="" MSG COMMIT PAGE=""

  if ! gh repo view "$OWNER/$REPO" >/dev/null 2>&1; then
    gh repo create "$OWNER/$REPO" --public \
      --description "Mirror of the wedding site, served on $DOMAIN" >/dev/null
    NEW=1
  fi
  if git remote get-url "$SUB" >/dev/null 2>&1; then
    git remote set-url "$SUB" "$URL"
  else
    git remote add "$SUB" "$URL"
  fi

  # Build the tree of HEAD with only the CNAME swapped, without touching the
  # working folder or the real index.
  BLOB="$(printf '%s\n' "$DOMAIN" | git hash-object -w --stdin)"
  if [ "$SUB" = card ]; then
    # In visible text, in the page description and inside the calendar link.
    # The bride's-side RSVP contact is dropped too: that copy lists only the
    # groom's family, named as the family rather than as two people.
    git show HEAD:index.html | sed -e '/id="rsvp-bride"/d' \
      -e 's#<p class="side">Groom’s family</p><p class="who">[^<]*</p>#<p class="who">Raghuvanshi Family</p>#' \
      -e 's/RSVP%3A[^&"]*/RSVP%3A%20Raghuvanshi%20Family/' \
      -e 's/ Malik//g' -e 's/%20Malik//g' > "$TMP/index.html"
    if grep -qi malik "$TMP/index.html"; then
      echo "card: a mention of the family name is left in index.html; not publishing." >&2
      return 1
    fi
    if grep -q 'Bride’s family' "$TMP/index.html"; then
      echo "card: the bride's-side RSVP contact is still in index.html; not publishing." >&2
      return 1
    fi
    if ! grep -q '<p class="who">Raghuvanshi Family</p>' "$TMP/index.html" ||
       ! grep -q 'RSVP%3A%20Raghuvanshi%20Family&' "$TMP/index.html"; then
      echo "card: the RSVP contact was not renamed in index.html; not publishing." >&2
      return 1
    fi
    PAGE="$(git hash-object -w "$TMP/index.html")"
  fi
  TREE="$(
    export GIT_INDEX_FILE="$TMP/index-$SUB"
    git read-tree HEAD
    git update-index --add --cacheinfo "100644,$BLOB,CNAME"
    if [ -n "$PAGE" ]; then
      git update-index --add --cacheinfo "100644,$PAGE,index.html"
      # this script spells the name out, so it stays off that copy
      git update-index --force-remove deploy-mirrors.sh
    fi
    git write-tree
  )"

  # Stack on the mirror's last commit so only changed files are uploaded.
  if git fetch -q "$SUB" main 2>/dev/null; then
    PARENT="$(git rev-parse FETCH_HEAD)"
  fi
  if [ -n "$PARENT" ] && [ "$(git rev-parse "$PARENT^{tree}")" = "$TREE" ]; then
    echo "https://$DOMAIN is already up to date."
  else
    MSG="Mirror $(git rev-parse --short HEAD): $(git log -1 --format=%s HEAD)"
    COMMIT="$(git commit-tree "$TREE" ${PARENT:+-p "$PARENT"} -m "$MSG")"
    git push -q "$SUB" "$COMMIT:refs/heads/main"
    echo "Pushed $(git rev-parse --short HEAD) to $OWNER/$REPO."
  fi

  if [ "$NEW" = 1 ] || ! gh api "repos/$OWNER/$REPO/pages" >/dev/null 2>&1; then
    gh api -X POST "repos/$OWNER/$REPO/pages" -f "source[branch]=main" -f "source[path]=/" >/dev/null
    gh api -X PUT "repos/$OWNER/$REPO/pages" -f "cname=$DOMAIN" >/dev/null
    echo "Pages is on. Add this DNS record at your registrar:"
    echo "  CNAME   $SUB   $OWNER.github.io"
    echo "After GitHub issues the certificate, turn on HTTPS with:"
    echo "  gh api -X PUT repos/$OWNER/$REPO/pages -F https_enforced=true"
  fi
}

for SUB in "${SUBS[@]}"; do mirror "$SUB"; done
