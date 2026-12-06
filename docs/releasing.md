# Releasing vesper

Releases are published to [pub.dev](https://pub.dev) by the
`.github/workflows/publish.yml` GitHub Actions workflow, which runs when a
version tag is pushed. Authentication uses GitHub-signed OIDC tokens — no
long-lived secrets are stored anywhere.

## One-time setup

These steps must be done once by a human with the right accounts:

1. **Publish the first version manually.** pub.dev only allows automated
   publishing for packages that already exist:

   ```sh
   dart pub publish
   ```

   This requires `dart pub login` (a browser OAuth flow) with the Google
   account that should own the package.

2. **Enable automated publishing on pub.dev.** Go to
   `pub.dev/packages/vesper/admin`, find **Automated publishing**, and enable
   publishing from GitHub Actions with:

   - Repository: `louiss0/vesper`
   - Tag pattern: `v{{version}}`

3. *(Recommended)* **Add tag protection rules** on GitHub so only maintainers
   can push `v*` tags, since pushing a tag is what publishes.

## Cutting a release

1. Decide the new version number following [semantic versioning](https://semver.org).
2. Update `version` in `pubspec.yaml`.
3. In `CHANGELOG.md`, move the entries under `## Unreleased` into a new
   `## <version>` section (the workflow rejects releases without notes).
4. Commit the version bump, then tag and push:

   ```sh
   git tag v1.0.0
   git push origin v1.0.0
   ```

Prereleases work the same way: use a version like `1.1.0-beta.1` in
`pubspec.yaml` and tag `v1.1.0-beta.1`; the GitHub release is automatically
marked as a prerelease.

## What the workflow does

1. **Verify** — fails fast if anything is wrong:
   - the tag version must exactly match `version` in `pubspec.yaml`
   - `CHANGELOG.md` must have a non-empty `## <version>` section
   - `dart format --set-exit-if-changed`, `dart analyze`, `dart test`
   - the certified ambient theme audit
   - `dart pub publish --dry-run`
2. **Publish** — publishes to pub.dev using the Dart team's reusable
   publishing workflow (OIDC authentication).
3. **Release** — creates a GitHub release for the tag with the notes
   extracted from the version's CHANGELOG section.

If any step fails, nothing is published; fix the problem, delete or move the
tag, and push it again.
