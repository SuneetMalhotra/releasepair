# Shared settings for the harness scripts. Source it: . "$(dirname "$0")/env.sh"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
[ -d /opt/homebrew/opt/openjdk@21 ] && { export JAVA_HOME=/opt/homebrew/opt/openjdk@21; export PATH="$JAVA_HOME/bin:$PATH"; }
CD="${CHROMEDRIVER:-$HOME/.cache/releasepair/chromedriver-mac-arm64/chromedriver}"   # must match the installed Chrome
export HEALGUARD="${HEALGUARD:-$HOME/Desktop/healguard}"
command -v timeout >/dev/null || timeout(){ perl -e 'alarm shift; exec @ARGV' "$@"; }
