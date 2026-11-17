#!/usr/bin/env bash
# publish-github.sh - upload this repo to GitHub in one command (create the repo if needed, commit, push, optional release).
#
#   scripts/publish-github.sh -n aether-os                 # public repo under your account
#   scripts/publish-github.sh -n aether-os -p              # private
#   scripts/publish-github.sh -n aether-os -o my-org -t v0.1.0 --iso   # org repo + tagged release with out/*.iso attached (needs gh)
#
# Login (either one):  gh auth login    |    export GITHUB_TOKEN=ghp_...  (classic: "repo" scope, fine-grained: Contents+Administration write)
# Works with bash 3.2+. The token is never written into the git remote or config.
set -euo pipefail

name=""; owner=""; visibility=public; msg=""; tag=""; iso=0; dry=0; tests=1; branch=main
die()  { echo "ERROR: $*" >&2; exit 1; }
say()  { echo "==> $*"; }
run()  { if [ "$dry" = 1 ]; then echo "   [dry-run] $*"; else "$@"; fi; }
usage(){ sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'; exit "${1:-0}"; }

while [ $# -gt 0 ]; do
  case $1 in
    -n|--name)    name=${2:?}; shift ;;
    -o|--owner)   owner=${2:?}; shift ;;
    -p|--private) visibility=private ;;
    -m|--message) msg=${2:?}; shift ;;
    -t|--tag)     tag=${2:?}; shift ;;
    -b|--branch)  branch=${2:?}; shift ;;
    --iso)        iso=1 ;;
    --skip-tests) tests=0 ;;
    --dry-run)    dry=1 ;;
    -h|--help)    usage 0 ;;
    *) echo "unknown option: $1" >&2; usage 1 ;;
  esac; shift
done

cd "$(dirname "$0")/.."
command -v git >/dev/null || die "git is not installed"
[[ -z $name || $name =~ ^[A-Za-z0-9._-]+$ ]] || die "repo name may only contain letters, digits, . _ -"
[[ -z $tag  || $tag  =~ ^[A-Za-z0-9._-]+$ ]] || die "bad tag '$tag'"

# --- auth -------------------------------------------------------------------------------------------------
use_gh=0; token=${GITHUB_TOKEN:-${GH_TOKEN:-}}
if command -v gh >/dev/null 2>&1 && gh auth status >/dev/null 2>&1; then use_gh=1
elif [ -z "$token" ]; then
  if [ -t 0 ]; then printf 'GitHub token (input hidden): '; read -rs token; echo; fi
  [ -n "$token" ] || die "not logged in: run 'gh auth login' or export GITHUB_TOKEN"
fi
api() {  # method path [json]
  curl -fsSL -X "$1" -H "Authorization: Bearer $token" -H "Accept: application/vnd.github+json" \
       ${3:+-d "$3"} "https://api.github.com$2"
}
if [ "$use_gh" = 1 ]; then login=$(gh api user --jq .login)
else login=$(api GET /user | sed -n 's/.*"login": *"\([^"]*\)".*/\1/p' | head -n1); fi
[ -n "$login" ] || die "could not read your GitHub login (bad token?)"
owner=${owner:-$login}
[ -n "$name" ] || name=$(basename "$PWD")
slug=$owner/$name
say "target: github.com/$slug ($visibility), signed in as $login"

# --- gate: tests ------------------------------------------------------------------------------------------
if [ "$tests" = 1 ] && [ -f tests/run-all.sh ]; then
  say "running tests/run-all.sh (skip with --skip-tests)"
  bash tests/run-all.sh >/tmp/aether-publish-tests.log 2>&1 || { tail -n 25 /tmp/aether-publish-tests.log; die "tests failed: not publishing"; }
fi

# --- git repo + commit ------------------------------------------------------------------------------------
[ -d .git ] || { say "git init"; run git init -q -b "$branch"; }
git config user.name  >/dev/null 2>&1 || run git config user.name  "$login"
git config user.email >/dev/null 2>&1 || run git config user.email "$login@users.noreply.github.com"
[ -f .gitignore ] || printf 'build/\nout/\nsnapshot\nrepo-url\n__pycache__/\n' > .gitignore
run git add -A

# never publish keys or tokens
if git diff --cached -U0 2>/dev/null | grep -qE 'BEGIN (RSA |EC |OPENSSH |PGP )?PRIVATE KEY|gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{30,}'; then
  die "a private key or token is in the staged files: remove it first (git diff --cached | less)"
fi
if git diff --cached --name-only 2>/dev/null | grep -qE '(^|/)(build|out)/|\.(iso|sfs|gpg-private|key)$'; then
  die "build output or key files are staged: check .gitignore"
fi
if [ "$dry" = 1 ] || ! git diff --cached --quiet 2>/dev/null; then
  run git commit -q -m "${msg:-Aether OS: $(date +%Y-%m-%d)}"
else say "nothing new to commit"; fi
run git branch -M "$branch"

# --- create the repo (skip if it exists) --------------------------------------------------------------------
exists=0
if [ "$use_gh" = 1 ]; then gh repo view "$slug" >/dev/null 2>&1 && exists=1
else api GET "/repos/$slug" >/dev/null 2>&1 && exists=1; fi
if [ "$exists" = 0 ]; then
  say "creating $slug"
  if [ "$dry" = 1 ]; then echo "   [dry-run] create repo $slug"
  elif [ "$use_gh" = 1 ]; then gh repo create "$slug" "--$visibility" --description "Aether OS: a flat, fast, secure-by-default Arch Linux desktop" >/dev/null
  else
    priv=false; [ "$visibility" = private ] && priv=true
    body="{\"name\":\"$name\",\"private\":$priv,\"description\":\"Aether OS: a flat, fast, secure-by-default Arch Linux desktop\"}"
    if [ "$owner" = "$login" ]; then api POST /user/repos "$body" >/dev/null; else api POST "/orgs/$owner/repos" "$body" >/dev/null; fi
  fi
else say "$slug already exists: pushing to it"; fi

# --- push ---------------------------------------------------------------------------------------------------
url=https://github.com/$slug.git
if git remote get-url origin >/dev/null 2>&1; then run git remote set-url origin "$url"; else run git remote add origin "$url"; fi
say "pushing $branch"
gpush() {
  if [ "$use_gh" = 1 ]; then git -c "credential.helper=" -c "credential.helper=!gh auth git-credential" push "$@"
  else
    hdr=$(printf 'x-access-token:%s' "$token" | base64 | tr -d '\n')
    git -c "http.extraheader=AUTHORIZATION: basic $hdr" push "$@"
  fi
}
if [ "$dry" = 1 ]; then echo "   [dry-run] git push -u origin $branch"; else gpush -u origin "$branch"; fi

# --- optional tag + release -----------------------------------------------------------------------------------
if [ -n "$tag" ]; then
  say "tagging $tag"
  git rev-parse -q --verify "refs/tags/$tag" >/dev/null 2>&1 || run git tag -a "$tag" -m "Aether OS $tag"
  if [ "$dry" = 1 ]; then echo "   [dry-run] git push origin $tag"; else gpush origin "$tag"; fi
  if [ "$use_gh" = 1 ]; then
    assets=()
    if [ "$iso" = 1 ]; then
      for f in out/*.iso; do
        [ -e "$f" ] || continue
        sz=$(wc -c < "$f"); [ "$sz" -le 2147483648 ] || { echo "   skipping $f: over GitHub's 2 GiB release-asset limit (host it elsewhere and link it)"; continue; }
        assets+=("$f")
      done
      [ "${#assets[@]}" -gt 0 ] || echo "   no ISO to attach (build one first: sudo scripts/build.sh)"
    fi
    run gh release create "$tag" --repo "$slug" --title "Aether OS $tag" --generate-notes ${assets[@]+"${assets[@]}"}
  else echo "   (a GitHub release needs the gh CLI: install it, or create the release on the website from tag $tag)"; fi
fi
say "done: https://github.com/$slug"
