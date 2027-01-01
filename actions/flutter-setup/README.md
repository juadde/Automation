# flutter-setup

Installs the latest stable Flutter, kept in the cache of GitHub, on Linux, Windows and macOS, then prepares the project. The inputs are listed in the [main README](../../README.md#flutter-setup).

Run `actions/checkout` first: the project must be at the root of the workspace.

## The platform folders are in the repository

When `android/`, `ios/` and the others are committed, leave `platforms` empty. The action runs `flutter pub get`, and no script is needed.

```yaml
- uses: juadde/automation/actions/flutter-setup@<commit> # vX.Y.Z
- run: flutter test
```

## The platform folders are generated

Set `platforms`. The action runs the script of the project **instead of** `flutter pub get`, so the script must get the packages itself. The job fails when the script does not exist.

| `platforms` | Command |
|---|---|
| `android` | `bash tool/bootstrap_platforms.sh android` |
| `web,linux` | `bash tool/bootstrap_platforms.sh web,linux` |
| `all` | `bash tool/bootstrap_platforms.sh` |

`bootstrap-script` gives another path, from the root of the project:

```yaml
- uses: juadde/automation/actions/flutter-setup@<commit> # vX.Y.Z
  with:
    linux-build-tools: 'true'
    platforms: linux
    bootstrap-script: scripts/generate.sh
- run: flutter build linux --release
```

A job that only runs the analysis or the tests does not need the platform folders: leave `platforms` empty there too.

## Build tools

- `java-version` installs Java from Temurin. Without it, the job keeps the Java of the runner.
- `linux-build-tools` uses `apt-get`: Ubuntu runners only.
