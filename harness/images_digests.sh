#!/usr/bin/env bash
# Write IMAGES.md: the index digest of every image in images.txt. Keeps a digest already recorded if the registry does not answer.
cd "$(dirname "$0")"; tmp=$(mktemp)
{ echo "# Container images and digests"; echo
  echo "Index digests resolved with \`docker buildx imagetools inspect\` (first on 2026-12-16). Tags such as \`27-apache\`, \`6.2\`,"
  echo "\`3.11-management\`, \`version-v24.10\` and \`mariadb:10.11\` move over time; the digest is what was current when resolved."
  echo "The original runs of the first 17 pairs (15 Dec 2026, on another machine) did not record digests."; echo
  echo "| image | digest |"; echo "|---|---|"
  while read -r i; do old=$(grep -F "| \`$i\` |" IMAGES.md 2>/dev/null | grep -o 'sha256:[0-9a-f]*')
    d=${old:-$(docker buildx imagetools inspect "$i" --format '{{.Manifest.Digest}}' 2>/dev/null)}
    echo "| \`$i\` | \`${d:-could not be resolved}\` |"; done < images.txt; } > "$tmp" && mv "$tmp" IMAGES.md
grep -c "could not" IMAGES.md
