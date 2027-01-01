# android-signing

Writes the Android signing key to a temporary file outside the workspace, and tells the next steps of the job where it is. The inputs and the output are listed in the [main README](../../README.md#android-signing).

The action signs nothing itself: the build of the project reads these environment variables.

| Variable | Value |
|---|---|
| `ANDROID_KEYSTORE_PATH` | Path of the keystore |
| `ANDROID_KEYSTORE_PASSWORD` | Password of the keystore |
| `ANDROID_KEY_ALIAS` | Alias of the key |
| `ANDROID_KEY_PASSWORD` | Password of the key |

## Modes

| `mode` | The key is set up | The key is not set up | Use it for |
|---|---|---|---|
| `required` | Key of the project | The job fails | Releases |
| `fallback` | Key of the project | Throwaway key, with a warning | Test builds |
| `throwaway` | Throwaway key | Throwaway key | Pull requests |

The key is set up when `keystore-base64`, `keystore-password` and `key-alias` all have a value.

An app signed with a throwaway key cannot update another one: never send it to a store. Making that key needs `keytool`, which comes with Java.

## Set up the key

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
