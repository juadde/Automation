# Automation

GitHub Actions shared by my projects, to build and deploy them the same way.

| Action | What it does |
|---|---|
| [`flutter-setup`](#flutter-setup) | Installs Flutter, and Java or the Linux build tools on request, then prepares the project |
| [`android-signing`](#android-signing) | Gives the Android signing key to the build, or a throwaway key for the builds that are not published |

## Use an action

```yaml
- uses: juadde/automation/actions/<action>@<commit> # vX.Y.Z
```

Pin the commit of a [version](https://github.com/juadde/automation/tags), with the version as a comment: a later change here cannot break the project, and Dependabot opens a pull request for each new version. The project needs this in its `.github/dependabot.yml`:

```yaml
version: 2
updates:
  - package-ecosystem: github-actions
    directory: /
    schedule:
      interval: weekly
```

## flutter-setup

Installs the latest stable Flutter, kept in the cache of GitHub, on Linux, Windows and macOS. Run `actions/checkout` first: the project must be at the root of the workspace.

| Input | Default | Description |
|---|---|---|
| `java-version` | none | Java (Temurin) version to install, for the Android builds |
| `linux-build-tools` | `false` | `true` installs what `flutter build linux` needs (Ubuntu runners) |
| `platforms` | none | Platform folders to generate, see below |
| `bootstrap-script` | `tool/bootstrap_platforms.sh` | Script that generates them, from the root of the project |

**The platform folders are in the repository** (`android/`, `ios/`...): leave `platforms` empty. The action runs `flutter pub get`, and no script is needed.

```yaml
- uses: juadde/automation/actions/flutter-setup@<commit> # vX.Y.Z
- run: flutter test
```

**The platform folders are generated**: set `platforms`. The action runs the script of the project instead of `flutter pub get`, so the script must get the packages itself. The job fails when the script does not exist.

| `platforms` | Command |
|---|---|
| `android` | `bash tool/bootstrap_platforms.sh android` |
| `web,linux` | `bash tool/bootstrap_platforms.sh web,linux` |
| `all` | `bash tool/bootstrap_platforms.sh` |

```yaml
- uses: juadde/automation/actions/flutter-setup@<commit> # vX.Y.Z
  with:
    linux-build-tools: 'true'
    platforms: linux
    bootstrap-script: scripts/generate.sh # only when it is not tool/bootstrap_platforms.sh
- run: flutter build linux --release
```

## android-signing

Writes the signing key to a temporary file outside the workspace, and tells the next steps of the job where it is. It needs `keytool`, which comes with Java.

| Input | Default | Description |
|---|---|---|
| `mode` | `required` | Which key to use, see below |
| `keystore-base64` | none | Keystore (`.jks`), in base64 |
| `keystore-password` | none | Password of the keystore |
| `key-alias` | none | Alias of the key |
| `key-password` | the one of the keystore | Password of the key |

| `mode` | The key is set up | The key is not set up | Use it for |
|---|---|---|---|
| `required` | Key of the project | The job fails | Releases |
| `fallback` | Key of the project | Throwaway key, with a warning | Test builds |
| `throwaway` | Throwaway key | Throwaway key | Pull requests |

An app signed with a throwaway key cannot update another one: never send it to a store. The output `throwaway` is `true` when such a key was used, else `false`.

The next steps get these environment variables. The build of the project must read them, the action does not sign anything itself:

- `ANDROID_KEYSTORE_PATH`
- `ANDROID_KEYSTORE_PASSWORD`
- `ANDROID_KEY_ALIAS`
- `ANDROID_KEY_PASSWORD`

### Set up the key

In the project, Settings > Secrets and variables > Actions:

| Name | Kind | Value |
|---|---|---|
| `ANDROID_KEYSTORE_BASE64` | Secret | Output of `base64 -w0 upload-keystore.jks` (macOS: `base64 -i upload-keystore.jks`) |
| `ANDROID_KEYSTORE_PASSWORD` | Secret | Password of the keystore |
| `ANDROID_KEY_PASSWORD` | Secret | Password of the key, only when it is another one |
| `ANDROID_KEY_ALIAS` | Variable | Alias of the key. Not a secret: GitHub would mask that word everywhere in the logs |

## Example: signed Android build

```yaml
jobs:
  android:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@<commit> # vX.Y.Z
      - uses: juadde/automation/actions/flutter-setup@<commit> # vX.Y.Z
        with:
          java-version: '25'
          platforms: android
      - uses: juadde/automation/actions/android-signing@<commit> # vX.Y.Z
        with:
          mode: ${{ github.event_name == 'pull_request' && 'throwaway' || 'required' }}
          keystore-base64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
          keystore-password: ${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
          key-alias: ${{ vars.ANDROID_KEY_ALIAS }}
          key-password: ${{ secrets.ANDROID_KEY_PASSWORD }}
      # The project's own script: reads the ANDROID_* variables.
      - run: bash tool/build_android_release.sh
```

## Change an action

- This repository is public: no secret and nothing specific to a project here. The secrets, environments and triggers stay in each project, which gives the values to the actions as inputs.
- One folder per action in `actions/`, with the scripts it needs. Reusable workflows go directly in `.github/workflows/`, the only place where GitHub accepts them.
- [`validate-actions.yml`](.github/workflows/validate-actions.yml) checks every pull request: static analysis, and a real run of each action that publishes nothing.
- A new input or output is described here and in the `action.yml` of the action.
- Versions are tags `vX.Y.Z`. A change that breaks the inputs or outputs of an action raises the major number.
