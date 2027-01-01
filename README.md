# Automation

GitHub Actions shared by my projects, to build and deploy them the same way.

| Action | What it does | Details |
|---|---|---|
| [`flutter-setup`](#flutter-setup) | Installs Flutter, and Java or the Linux build tools on request, then prepares the project | [README](actions/flutter-setup/README.md) |
| [`android-signing-setup`](#android-signing-setup) | Makes the Android signing key available to the build, or a throwaway key for the builds that are not published | [README](actions/android-signing-setup/README.md) |

| Reusable workflow | What it does | Details |
|---|---|---|
| [`security-scan`](#security-scan) | Looks for known vulnerabilities in the dependencies, and for mistakes in the infrastructure code and the workflows | [docs](docs/security-scan.md) |

## Choose a version

| Reference | What it follows | Use it for |
|---|---|---|
| `@<commit> # vX.Y.Z` | Nothing: a later change here cannot break the project, and [Dependabot](#updates) proposes each new [version](https://github.com/juadde/automation/tags) | The projects |
| `@v1` | The newest `v1.Y.Z`, without the breaking changes of a `v2` | A quick try |
| `@v1.0` | The newest `v1.0.Z`: fixes only, no new feature | A quick try |
| `@latest` | The newest version of all, breaking changes included | A quick try |

## flutter-setup

| Input | Default | Description |
|---|---|---|
| `java-version` | none | Java version to install, for the Android builds |
| `linux-build-tools` | `false` | `true` installs what `flutter build linux` needs |
| `platforms` | none | Platform folders to generate, for the projects that do not commit them |
| `bootstrap-script` | `tool/bootstrap_platforms.sh` | Script of the project that generates them |

No output.

```yaml
- uses: actions/checkout@<commit> # vX.Y.Z
- uses: juadde/automation/actions/flutter-setup@<commit> # vX.Y.Z
  with:
    java-version: '25'
- run: flutter build apk
```

[More about `flutter-setup`](actions/flutter-setup/README.md): projects with or without a bootstrap script.

## android-signing-setup

| Input | Default | Description |
|---|---|---|
| `mode` | `required` | `required`, `fallback` or `throwaway`: which key to use |
| `keystore-base64` | none | Keystore (`.jks`), in base64 |
| `keystore-password` | none | Password of the keystore |
| `key-alias` | none | Alias of the key |
| `key-password` | the one of the keystore | Password of the key |

| Output | Description |
|---|---|
| `throwaway` | `true` when a throwaway key was used, else `false` |

The next steps also get the variables `ANDROID_KEYSTORE_PATH`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`.

```yaml
- uses: juadde/automation/actions/android-signing-setup@<commit> # vX.Y.Z
  with:
    mode: ${{ github.event_name == 'pull_request' && 'throwaway' || 'required' }}
    keystore-base64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
    keystore-password: ${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
    key-alias: ${{ vars.ANDROID_KEY_ALIAS }}
    key-password: ${{ secrets.ANDROID_KEY_PASSWORD }}
```

[More about `android-signing-setup`](actions/android-signing-setup/README.md): the modes, and the secrets to set up.

## security-scan

A reusable workflow: it is called by a job, not by a step.

| Input | Default | Description |
|---|---|---|
| `artifact` | none | Artifact of the same run in which to look for the dependencies, instead of the repository |
| `code-scanning` | `false` | `true` sends the results to the Security tab, except for pull requests. Public repositories only |
| `dependency-graph` | `false` | `true` sends the dependencies to the dependency graph, for the Dependabot alerts, except for pull requests. Needs `contents: write` |
| `checkov-config` | `.checkov.yaml` | Configuration file of Checkov |
| `zizmor-config` | `.github/zizmor.yml` | Configuration file of zizmor |
| `grype-config` | `.grype.yaml` | Configuration file of Grype |
| `actionlint-config` | `.github/actionlint.yaml` | Configuration file of actionlint |

No output, no secret.

```yaml
name: Security
on:
  pull_request:
  schedule:
    - cron: '17 5 * * 1' # new vulnerabilities appear without any change
permissions: {}
jobs:
  security:
    permissions:
      contents: read
      security-events: write # only with code-scanning
    uses: juadde/automation/.github/workflows/security-scan.yml@<commit> # vX.Y.Z
    with:
      code-scanning: true
```

[More about `security-scan`](docs/security-scan.md): what each scanner checks, private repositories, accepted findings.

## Updates

For Dependabot to propose the new versions, the project needs this in its `.github/dependabot.yml`:

```yaml
version: 2
updates:
  - package-ecosystem: github-actions
    directory: /
    schedule:
      interval: weekly
```

## Maintaining this repository

For changes to the actions themselves, not for the projects that use them.

- This repository is public: no secret and nothing specific to a project here. The secrets, environments and triggers stay in each project, which gives the values to the actions as inputs.
- One folder per action in `actions/`, with its README and the scripts it needs. Reusable workflows go directly in `.github/workflows/`, the only place where GitHub accepts them, and their details in `docs/`.
- The inputs, the outputs and an example go in this file, everything else in the README of the action, or in `docs/` for a reusable workflow.
- [`validate-actions.yml`](.github/workflows/validate-actions.yml) checks every pull request: static analysis, and a real run of each action that publishes nothing, and `security-scan` on this repository.
- To publish a version, [create a release](https://github.com/juadde/automation/releases/new) with a new tag `vX.Y.Z` on `main`. A change that breaks the inputs or outputs of an action raises the major number.
- [`update-version-tags.yml`](.github/workflows/update-version-tags.yml) then moves the tags `vX`, `vX.Y` and `latest`. Never move a `vX.Y.Z` tag.
