# Automation

GitHub Actions shared by my projects, to build and deploy them the same way.

| Action | What it does |
|---|---|
| [`flutter-setup`](actions/flutter-setup/action.yml) | Installs Flutter stable, and Java or the Linux build tools on request, then gets the packages or generates the platform folders |
| [`android-signing`](actions/android-signing/action.yml) | Makes the Android signing key available to the build, or a throwaway key for the builds that are not published |

The inputs are described in the `action.yml` of each action.

## Use an action

Pin the commit of a version, with the version as a comment: a later change here then cannot break a project, and Dependabot proposes the updates.

```yaml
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
```

`platforms` is for the projects that do not commit their platform folders: it runs their script `tool/bootstrap_platforms.sh`, or the one given in `bootstrap-script`. Without `platforms`, no script is needed and the action only runs `flutter pub get`.

## Rules

- This repository is public: no secret and nothing specific to a project here. The secrets, environments and triggers stay in each project, which gives the values to the actions as inputs.
- One folder per action in `actions/`, with the scripts it needs. Reusable workflows go directly in `.github/workflows/`, the only place where GitHub accepts them.
- [`validate-actions.yml`](.github/workflows/validate-actions.yml) checks every pull request: static analysis, and a real run of each action that publishes nothing.
- Versions are tags `vX.Y.Z`. A change that breaks the inputs or outputs of an action raises the major number.
