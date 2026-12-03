# Instructions for Claude: maintaining this fork

This repo is the owner's personal fork of `cryptomator/cryptomator`. `FORK.md` is the human-readable guide; read it first.
In short, `main` = upstream's stable `main` + small patches tagged `[fork]`. Only Windows x64 installers are built, via the manually started workflow `.github/workflows/fork-release-windows.yml`.

The owner isn't a developer. When they say a new upstream version is out (or ask to "update"), do the **whole** update yourself:
sync, resolve conflicts, verify, push `main`, run the release workflow, and report the release URL.
Don't hand merge conflicts back to them. Ask only if upstream changed something so much that an invariant below can't be kept.

## What the fork must keep (invariants)

1. **Dark mode unlocked**: `FxApplicationStyle` never forces the light theme because of a missing license (`if (false && !licenseHolder.isValidLicense())`).
2. **Theme picker usable**: in `preferences_interface.fxml`, `themeChoiceBox` has no `disable=` binding, and the "unlockThemes" hyperlink is `visible="false" managed="false"`.
3. **Updates: notify only, never install**: `UpdateChecker` always uses `fallbackUpdateMechanism`, which only opens the download page. No `UpdateMechanism.get(` may remain anywhere in `src/main/java`, because that would select upstream's auto-installer (`-Dcryptomator.updateMechanism=...` in `win-exe.yml`, from 1.20 on).
   Update *checks* must stay **enabled**: the owner wants the "update available" notification. Don't touch `disableUpdateCheck`.
4. **`win-exe.yml` equals upstream** except that the two "Create detached GPG signature" steps have `if: false # [fork] ...` (no upstream GPG key here).

`.github/fork/check-patches.sh` checks all four. The release workflow runs it first, and you run it locally before every push.
If upstream restructures code and a patch has to move, rewrite it to satisfy the invariant, mark it `[fork]`, and update the script and the table in `FORK.md`.

## Update procedure

```sh
git remote add upstream https://github.com/cryptomator/cryptomator.git 2>/dev/null   # fresh clones lack it
git switch main && git pull --ff-only origin main
git fetch upstream --tags
git describe --tags upstream/main            # new release? compare with the latest release on the fork
git merge-tree --write-tree --name-only main upstream/main   # preview conflicts
git merge upstream/main                      # always merge, never rebase: main is published
```

- Resolve conflicts by taking upstream's side and re-applying the `[fork]` change (see FORK.md, "Resolving merge conflicts"). Afterwards, `git grep -n "\[fork\]"` must show the patches in all four files: FxApplicationStyle.java, preferences_interface.fxml, UpdateChecker.java and win-exe.yml.
- Build from `upstream/main` only (stable). Never merge `upstream/develop` or feature branches into `main`.
- Upstream's `main` pom version should be a plain release version like `1.20.0`. If it ends in `-SNAPSHOT`, stop and ask.

### Verify locally before pushing

1. Patch check (same script as CI): `bash .github/fork/check-patches.sh`
2. Compile: `JAVA_HOME=<jdk> ./mvnw -B -q compile`. The JDK must be at least `project.jdk.version` in `pom.xml`. If no JDK is installed, download Temurin into its own dir under `/tmp`:
   `https://api.adoptium.net/v3/binary/latest/<version>/ga/linux/x64/jdk/hotspot/normal/eclipse`
3. If `win-exe.yml` changed upstream, check that its `workflow_call` inputs (`semVerNum`, `revisionNum`, `semVerSuffix`, `sign`, `upload-to-draft`) and artifact names (`msi-x64`, `exe-x64`) still match what `fork-release-windows.yml` uses. Same for the outputs of `get-version.yml`.

### Push and release

```sh
git push origin main
gh workflow list --all -R HNHomelab/cryptomator     # see below
gh workflow run fork-release-windows.yml --ref main -R HNHomelab/cryptomator
gh run watch <run-id> -R HNHomelab/cryptomator --exit-status      # ~5 min
gh release list -R HNHomelab/cryptomator -L 1
```

- All of upstream's workflows are **disabled** in the fork's Actions settings, except `[fork] Release Windows x64` and `Parse and Validate a version string or tag` (the latter only runs when called).
  Workflows that upstream adds are registered as **active** on push. After pushing, disable any new upstream workflow with `gh workflow disable <id>` and cancel runs it started.
  Never delete upstream workflow files: the release calls `win-exe.yml` and `get-version.yml`, and disabled workflows can still be called.
- If upstream's "Build" workflow ever runs, it fails at the SonarQube step (missing upstream token). That's expected and not a code problem.
- Releases are tagged `<version>-fork.<run number>` and created with `GITHUB_TOKEN`, so they don't trigger other workflows. The release notes come from the workflow.
- Report the release URL to the owner, plus anything notable from the merge (conflicts and how they were resolved, new workflows disabled).

## If upstream adds its own CLAUDE.md

On an add/add conflict for this file, keep both: put upstream's content first, then this section under a `# Fork` heading.
