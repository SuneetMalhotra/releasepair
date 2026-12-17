# Sourced by build.sh and run.sh. Override any of these in the environment.
: "${JAVA_HOME:=/opt/homebrew/opt/openjdk@21}"
: "${SIMILO2_REPO:=$HOME/.cache/releasepair/similo2/Similo2}"
: "${SIMILO2_SRC:=$SIMILO2_REPO/WidgetLocator}"
: "${SIMILO2_BUILD:=$HOME/.cache/releasepair/similo2/build}"
: "${SIMILO2_COMMIT:=743ddede7df92814ddc3fb7f96e09bdb508e285a}"
: "${CHROMEDRIVER:=$HOME/.cache/releasepair/chromedriver-mac-arm64/chromedriver}"
export JAVA_HOME SIMILO2_REPO SIMILO2_SRC SIMILO2_BUILD SIMILO2_COMMIT CHROMEDRIVER
