# About this fork

This is a personal fork of [cryptomator/cryptomator](https://github.com/cryptomator/cryptomator).
It follows upstream's stable `main` branch and adds a few small patches. Only the Windows x64 installers are built.

## What is different from upstream

All changed lines are tagged with `[fork]`. List them with:

```sh
git grep -n "\[fork\]"
```

| File | Change |
|------|--------|
| `src/main/java/org/cryptomator/ui/fxapp/FxApplicationStyle.java` | The selected theme (light/dark/automatic) is used even without a supporter certificate (`if (false && ...)`). |
| `src/main/resources/fxml/preferences_interface.fxml` | The theme drop-down is always enabled and the "unlock themes" link is hidden. |
| `src/main/java/org/cryptomator/updater/UpdateChecker.java` | Update checks only *notify*. The app still checks upstream for new versions and shows "update available", but the update button just opens cryptomator.org/downloads in the browser. Upstream's auto-installer (`cryptomator.updateMechanism`, coming in 1.20) is never used, so an official build can't replace this one. |
| `.github/workflows/win-exe.yml` | The two GPG signing steps are skipped (`if: false`) because upstream's release key isn't available here. |
| `.github/workflows/fork-release-windows.yml` | New: builds the Windows x64 installers and publishes a GitHub release. |
| `.github/fork/check-patches.sh` | New: checks that all patches above are still in place (run by the release workflow; also runnable locally). |
| `FORK.md` | New: this file. |
| `CLAUDE.md` | New: step-by-step update instructions for Claude Code, which can do the whole sync, merge and release for you. |

Branches:

- `main`: upstream `main` (stable releases) plus the patches above. Releases are built from this branch, and it is the fork's default branch.
- `develop`: unpatched copy of upstream's development branch. Not used for builds.

## One-time setup on a new machine

```sh
git clone https://github.com/HNHomelab/cryptomator.git
cd cryptomator
git remote add upstream https://github.com/cryptomator/cryptomator.git
```

## Updating from upstream

When upstream publishes a new release (see https://github.com/cryptomator/cryptomator/releases):

```sh
git switch main
git fetch upstream
git merge upstream/main
# if there are conflicts, see "Resolving merge conflicts" below
git grep -n "\[fork\]"      # all patches still present?
git push origin main
```

Always **merge**; don't rebase. Merging never rewrites history that has already been pushed, and each conflict only has to be solved once.

The **Sync fork** button on GitHub does the same merge and is fine to use when it reports no conflicts. If it reports conflicts, **never click "Discard commits"**, because that deletes the fork's patches. Do the merge locally with the commands above instead.

### Resolving merge conflicts

Conflicts can only occur in the four upstream files the fork patches, and only when upstream edited the same lines.
For each conflicted file, keep upstream's new version and apply the fork's change to it again:

1. `git status` lists the conflicted files.
2. Open each one and find the `<<<<<<<`, `=======`, and `>>>>>>>` markers. The part above `=======` is the fork's version, the part below is upstream's.
3. Keep upstream's code and redo the fork change:
   - **FxApplicationStyle.java**: find the `if` that forces the light theme when `licenseHolder.isValidLicense()` is false, and make it never true. Prefix the condition with `false && ` and keep the `// [fork]` comment.
   - **preferences_interface.fxml**: remove the `disable="${!controller.licenseHolder.validLicense}"` attribute from `themeChoiceBox`, and set the "unlockThemes" hyperlink to `visible="false" managed="false"`.
   - **UpdateChecker.java**: wherever `updateMechanism` is set from `UpdateMechanism.get()`, use `fallbackUpdateMechanism` instead. Keep the `// [fork]` comment. No `UpdateMechanism.get(` may remain in `src/main/java`.
   - **win-exe.yml**: on the steps named "Create detached GPG signature ...", add `if: false # [fork] ...`. Take everything else from upstream.
4. Delete the conflict markers, then:
   ```sh
   git add <the files>
   git commit             # finishes the merge
   git grep -n "\[fork\]"
   git push origin main
   ```

If upstream rewrites one of these areas, the description in the table above tells you what to achieve.
`bash .github/fork/check-patches.sh` checks that all patches are in place. The release workflow runs it first and stops with an error if one is missing.

If a merge goes wrong, `git merge --abort` returns you to the state before the merge.

## Making a release

1. Open the fork on GitHub: **Actions** → **[fork] Release Windows x64** → **Run workflow**.
2. Choose branch `main` and leave the version empty (it's taken from `pom.xml`). Click **Run workflow**.
3. After about 20–30 minutes, a release named `Cryptomator <version> (fork build N)` appears under **Releases**, with:
   - `Cryptomator-<version>-x64.exe`: the installer to use; it includes WinFsp.
   - `Cryptomator-<version>-x64.msi`: app only.

Or from a terminal: `gh workflow run fork-release-windows.yml --ref main -R HNHomelab/cryptomator`

The installers aren't code-signed, so Windows SmartScreen will warn. Click **More info** → **Run anyway**.

The repository is public, so its releases can be downloaded by anyone.

## Installing

- **First time, switching from the official app:** uninstall the official Cryptomator under *Settings → Apps*, then run the fork's `.exe`.
  Vaults, settings and saved passwords are kept, because they live outside the install folder (`%APPDATA%\Cryptomator`).
- **Later updates:** run the newer fork `.exe`. It upgrades the installed version in place.
- Pick the theme under *Preferences → Interface → Theme*.

To be told about new upstream versions, enable *Preferences → Updates → Check for updates automatically*.
When upstream releases a new version, the app shows "update available". **Don't install the official download**: it doesn't have the fork's changes.
Sync and release as described above, then install the fork build.

## Upstream GitHub workflows

Upstream's own workflows (signing, macOS/Linux builds, scheduled jobs, ...) need upstream's secrets and would fail here, so they're disabled in **Actions** for this fork.
Only **[fork] Release Windows x64** and **Parse and Validate a version string or tag** are enabled. The second one only runs when the release workflow calls it.

Don't delete the disabled workflow files. The release workflow calls `win-exe.yml` ("Build Windows Installer"), and a disabled workflow can still be called by another workflow.
If a release ever fails with an error saying that workflow is disabled, re-enable it:
`gh workflow enable "Build Windows Installer" -R HNHomelab/cryptomator`.
The only side effect is a failing scheduled run once a month.

Workflows that upstream adds later are enabled automatically. After a sync, check the Actions tab, or run:

```sh
gh workflow list --all -R HNHomelab/cryptomator
gh workflow disable "<workflow name>" -R HNHomelab/cryptomator
```
