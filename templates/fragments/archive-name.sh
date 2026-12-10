# main: prints "ok <name>", the release archive's base name (the file is <name>.tar.gz, its top folder
# <name>/), or "error <why>". REPO is the repository (owner/name or name) and TAG the release tag.
# The name is the repository name without any leading dots, then "-" and the tag, so it never starts
# with a dot: a dotfile is skipped by a shell glob, and a repository named .github would otherwise
# produce an archive that dist/*.tar.gz does not match.
main() {
  local repo="${REPO#*/}"
  while [ "${repo#.}" != "$repo" ]; do repo="${repo#.}"; done
  [ -n "$repo" ] || { echo "error repository name is empty after removing leading dots"; return 0; }
  [ -n "${TAG:-}" ] || { echo "error the tag is empty"; return 0; }
  echo "ok $repo-$TAG"
}
