# security-scan

Reusable workflow that scans the project that calls it, in two jobs. Its inputs and an example are in the [main README](../README.md#security-scan).

| Job | Scanner | Fails on |
|---|---|---|
| Dependencies | [Syft](https://github.com/anchore/syft) lists them, [Grype](https://github.com/anchore/grype) looks for known vulnerabilities | A high or critical vulnerability that has a fix |
| Configuration | [actionlint](https://github.com/rhysd/actionlint): syntax of the workflows, and shellcheck on their scripts | Any finding |
| Configuration | [zizmor](https://docs.zizmor.sh): security of the workflows and actions | Any finding |
| Configuration | [Checkov](https://www.checkov.io): infrastructure code (OpenTofu, Dockerfile...) and workflows | Any finding |

The vulnerabilities that do not fail the job (lower severity, or no fix yet) are in the summary of the run. The list of the dependencies (SBOM) is kept for 7 days as an artifact of the run.

## Permissions

The workflow gets the permissions of the job that calls it, and needs no secret.

| Permission | When |
|---|---|
| `contents: read` | Always |
| `security-events: write` | Only with `code-scanning: true` |
| `contents: write` | Only with `dependency-graph: true`, instead of `contents: read` |

`contents: write` also lets the scanners change the repository: GitHub has no narrower permission for the dependency graph.

## Dependency graph

GitHub reads the lock files committed in the repository by itself. `dependency-graph: true` is for the dependencies that it cannot see there, such as those of an artifact: Dependabot then raises alerts for them too.

The dependency graph must be enabled in the settings of the project (Security). When GitHub refuses the dependencies, the run only shows a warning.

## Public and private repositories

`code-scanning: true` sends the results to the Security tab of the project, except for pull requests. GitHub only accepts them from public repositories, or from those of an organization that pays for GitHub Code Security: leave it out on a private repository of a personal account. The findings are in the run in both cases.

The minutes are billed to the project that calls the workflow: none for a public repository, two jobs rounded up to the minute for a private one.

## What to scan

By default, the dependencies are those of the lock files committed in the repository. When they are not enough, a first job uploads an artifact, and `artifact` gives its name:

- a project that does not commit its lock file: upload the one that the build makes;
- a project that ships a package (a Java archive...): upload its content, unzipped.

```yaml
jobs:
  package:
    runs-on: ubuntu-latest
    steps:
      # ... build the package and unzip it in scan/
      - uses: actions/upload-artifact@<commit> # vX.Y.Z
        with:
          name: package
          path: scan
          retention-days: 1
  security:
    needs: package
    permissions:
      contents: read
    uses: juadde/automation/.github/workflows/security-scan.yml@<commit> # vX.Y.Z
    with:
      artifact: package
```

The job fails when it finds no dependency at all, which usually means that the lock file or the artifact is missing.

## Accept a finding

The settings stay in the project, each exception with its reason. Each scanner finds its configuration file by itself when it has the default path, otherwise an input gives the path, from the root of the repository:

| Scanner | One place | Everywhere: default path | Input for another path |
|---|---|---|---|
| Grype | | `.grype.yaml` | `grype-config` |
| zizmor | `# zizmor: ignore[<audit>]` | `.github/zizmor.yml` | `zizmor-config` |
| Checkov | `# checkov:skip=<check>: <reason>` | `.checkov.yaml` | `checkov-config` |
| actionlint | | `.github/actionlint.yaml` | `actionlint-config` |

## Not included

- Secrets committed by mistake: GitHub looks for them in public repositories. A private project needs its own check, on every push rather than with these scans.
- CodeQL: only for public repositories, and it does not read Dart.
