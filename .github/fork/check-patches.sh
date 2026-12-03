#!/usr/bin/env bash
# [fork] Checks that the fork's patches survived the latest upstream merge.
# Run from the repo root: bash .github/fork/check-patches.sh
# Also run as the first job of .github/workflows/fork-release-windows.yml. See CLAUDE.md for the invariants.
set -uo pipefail

ERRORS=0
fail() {
  echo "::error file=$1::$2"
  ERRORS=1
}

# 1. Dark mode: the light theme must not be forced when no license is present
if ! grep -qF 'if (false && !licenseHolder.isValidLicense())' src/main/java/org/cryptomator/ui/fxapp/FxApplicationStyle.java; then
  fail src/main/java/org/cryptomator/ui/fxapp/FxApplicationStyle.java "Theme unlock patch is missing (the light theme would be forced without a license)."
fi

# 2. Theme picker must be enabled
if grep -F 'fx:id="themeChoiceBox"' src/main/resources/fxml/preferences_interface.fxml | grep -qF 'disable='; then
  fail src/main/resources/fxml/preferences_interface.fxml "The theme ChoiceBox is disabled again (disable= attribute is back)."
fi

# 3. Updates: only the notify-only FallbackUpdateMechanism may be used; UpdateMechanism.get() would pick upstream's auto-installer
if grep -rnF --include=*.java 'UpdateMechanism.get(' src/main/java; then
  fail src/main/java/org/cryptomator/updater/UpdateChecker.java "Notify-only update patch is missing (the app could install official builds over this one)."
fi

# 4. win-exe.yml: every GPG signing step must be skipped (the line after its name must be 'if: false')
if ! awk '/- name: Create detached GPG signature/ { getline nextline; if (nextline !~ /^[[:space:]]+if: false/) bad = 1 } END { exit bad }' .github/workflows/win-exe.yml; then
  fail .github/workflows/win-exe.yml "A 'Create detached GPG signature' step is no longer skipped with 'if: false'."
fi

if [ "$ERRORS" -ne 0 ]; then
  echo "One or more fork patches got lost, probably while resolving a merge conflict. See FORK.md." >&2
  exit 1
fi
echo "All fork patches present."
