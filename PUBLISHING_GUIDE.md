# Publishing `distortion_wave_transition` to pub.dev

This is the maintainer guide. It is listed in `.pubignore`, so it is **not**
uploaded with the package. Readers on pub.dev never see it.

A local `flutter pub publish --dry-run` already completed with **0 warnings**.
What is left is your account, the GitHub links, a demo GIF, and the real
publish command.

Do the steps in order. The later ones assume the earlier ones are done.

---

## 1. What you need first

- A Google account. pub.dev logs in with Google. Use the account you want
  listed as the uploader.
- Flutter on your PATH. This package requires **Flutter 3.47 or newer**
  (Dart 3.13 or newer). Check with:

```bash
flutter --version
```

- A terminal opened in this directory (the folder that contains `pubspec.yaml`).
- About 15 minutes the first time. Updates after that are shorter.

You do **not** need to copy the shaders into apps yourself. They ship inside
the package (`shaders/wave_lens.frag` and `shaders/wave_band.frag`).

---

## 2. Put the code on GitHub

pub.dev shows the `repository` link on the package page, and the server can
reject a publish if that link does not exist. Create the repo before you
publish.

1. On GitHub, create an **empty** public repository named
   `distortion_wave_transition`. Do not add a README, license, or `.gitignore`
   there. This folder already has them.
2. From this directory:

```bash
git init
git add .
git status
```

3. Read `git status` before you commit. You should **not** see:

   - `pubspec.lock` at the root (it is gitignored on purpose)
   - `build/` or `.dart_tool/`
   - `PUBLISHING_GUIDE.md` is fine to commit. It is only excluded from the
     pub.dev archive, not from git.

   You **should** see `example/pubspec.lock`. App lockfiles are meant to be
   committed. The root lockfile is not, because this is a library.

4. Commit and push. The remote for this project is already
   `AzureBlaze-f3x/distortion_wave_transition`.

```bash
git commit -m "Prepare distortion_wave_transition 0.1.0 for pub.dev"
git branch -M main
git remote add origin git@github.com:AzureBlaze-f3x/distortion_wave_transition.git
git push -u origin main
```

If GitHub asks you to use HTTPS instead of SSH, the remote is:

```bash
git remote add origin https://github.com/AzureBlaze-f3x/distortion_wave_transition.git
```

---

## 3. Confirm the repository URLs

`pubspec.yaml` already points at this repo:

```yaml
homepage: https://github.com/AzureBlaze-f3x/distortion_wave_transition
repository: https://github.com/AzureBlaze-f3x/distortion_wave_transition
issue_tracker: https://github.com/AzureBlaze-f3x/distortion_wave_transition/issues
```

The GIF snippet in `README.md` uses the same account. If you move the repo,
change those four places together. `issue_tracker` is the GitHub issues URL
(`/issues` on the end).

While you are in `pubspec.yaml`, glance at `version: 0.1.0`. It must match
the heading in `CHANGELOG.md` (`## 0.1.0`). pub.dev refuses a version that
was already published, and it will not let you overwrite one.

---

## 4. Record a demo GIF

The README has a written placeholder where the animation should be. pub.dev
renders that README, so a GIF is the first thing people see.

1. Run the example on a phone or simulator:

```bash
cd example
flutter run
```

2. The demo is two placeholder screens (Checkout and Payment sent), a row of
   colour chips, and Up / Across / Ring. Tap **Pay $48.00**. Record one
   opening and one close. Five seconds is enough.
3. Save the recording as `example/demo.gif`. Keep it small (under about 2 MB).
   A 15 fps crop of the phone screen is plenty.
4. In `README.md`, delete the placeholder paragraph and put this in its place
   (with your real username):

```markdown
![Distortion wave transition](https://raw.githubusercontent.com/AzureBlaze-f3x/distortion_wave_transition/main/example/demo.gif)
```

5. Optional, but it puts a still on the pub.dev sidebar. Add this to
   `pubspec.yaml` only after the file exists. A missing file is a publish
   warning.

```yaml
screenshots:
  - description: A distortion wave opening between two screens.
    path: example/demo.gif
```

Commit the GIF and the README change, and push, before you publish. Otherwise
the image URL 404s on the package page.

---

## 5. Check the license

`LICENSE` is MIT. It names two copyright holders:

- Devansh (this package)
- Jakub Antalik (DistortionWavesKit, which the wave and the shaders are ported
  from)

The second line has to stay. The MIT grant requires it. You can add a surname
to the Devansh line if you want that on the license. Do not delete Jakub's
line, and do not move the words `MIT License` off the first line. pub.dev
detects the license from that text.

---

## 6. Final checklist

Run this from the package root. Every box should be true before you upload.

- [ ] `grep YOUR_GITHUB_USERNAME pubspec.yaml README.md` prints nothing
- [ ] `version` in `pubspec.yaml` equals the latest `CHANGELOG.md` heading
- [ ] `example/demo.gif` exists and the README image points at it
- [ ] `flutter analyze` prints `No issues found`
- [ ] `flutter test` prints `All tests passed`
- [ ] You are on the commit you actually want the world to download

```bash
flutter analyze
flutter test
```

`flutter analyze` inside `example/` should also be clean:

```bash
cd example && flutter analyze
```

---

## 7. Dry run

A dry run builds the exact archive pub.dev would receive and validates it.
It does **not** upload, and it does **not** need you to be logged in.

```bash
flutter pub publish --dry-run
```

You want the last lines to be:

```text
Package has 0 warnings.
```

Read the file list above that. It should contain `lib/`, `shaders/`,
`example/`, `README.md`, `CHANGELOG.md`, and `LICENSE`. It should **not**
contain `PUBLISHING_GUIDE.md`, `build/`, or the root `pubspec.lock`.

### Warnings you might see later, and the fix

| Warning | Fix |
| --- | --- |
| Description is too short or too long | `description` in `pubspec.yaml` must be 60 to 180 characters. |
| No LICENSE file, or license not detected | Keep a standard MIT `LICENSE`. The first line stays `MIT License`. |
| CHANGELOG missing | Keep `CHANGELOG.md`, with `## 0.1.0` matching `version`. |
| You must have a homepage or repository | The three URLs in `pubspec.yaml` must be real https links. |
| Package name already exists | Someone else owns `distortion_wave_transition`. Pick another `name:` (lowercase and underscores only), and change the shader paths in `lib/src/distortion_wave.dart` to `packages/<new_name>/shaders/...`. The asset key and the package name have to match. |
| Version already exists | Bump `version` and add a new `CHANGELOG.md` heading. You cannot replace a version. |
| `publish_to: none` | That line blocks publishing. The package pubspec must not have it. The example app should keep it, so the example is never published as its own package. |
| Git or path dependency | The package's own `dependencies` must be from pub.dev or the Flutter SDK. `example/pubspec.yaml` is allowed to use `path: ../`. |
| Screenshot file not found | The `screenshots:` path is wrong, or you have not committed the gif. |
| Homepage URL does not exist | The server checks links during the real publish. Push the GitHub repo first. |

Fix the warning, then run the dry run again. Do not publish while it still
prints warnings.

---

## 8. Check the pub points score locally

pub.dev scores packages with `pana`. The score is out of 160. This does not
block publishing. It is the number shown on the package page.

```bash
dart pub global activate pana
dart pub global run pana --no-warning .
```

`pana` prints a score and a list of what lost points. Typical losses and the
usual fix:

- **README** too thin, or no example: this repo already has both. A missing
  GIF does not lower the score, but add one anyway.
- **API docs**: public classes and fields need `///` comments. They are
  already on the exported API (`DistortionWave`, `DistortionWaveController`,
  `WaveStyle`, `WavePalette`, `WaveType`).
- **Analysis**: `flutter analyze` must be clean. Platform folders in
  `example/` are fine.
- **Conventions**: valid `pubspec.yaml`, SPDX license, changelog.

If `pana` is not on your PATH after `activate`, run it with the full path it
prints, or open a new terminal.

---

## 9. Publish

1. Make sure `main` on GitHub matches what you are about to upload. People
   will compare the package to the repo.
2. From the package root:

```bash
flutter pub publish
```

3. The first time, the CLI prints a URL and waits. Open it in a browser,
   sign in with Google, and approve the pub.dev consent screen. The CLI
   continues on its own once you approve. You only do this once per machine.
4. It then prints the same file list as the dry run and asks
   `Do you want to publish`. Type `y` and press Enter. There is no undo for
   the upload itself. You can retract a version afterwards (step 12), but you
   can never reuse that version number.
5. When it finishes, it prints a URL like
   `https://pub.dev/packages/distortion_wave_transition`. The page can take a
   few minutes to show the README and score. Reload if it still says the
   package is being analyzed.

If you are already logged in and you want to skip the `y` prompt (only when
you are sure):

```bash
flutter pub publish --force
```

Do not use `--force` for the first publish. Read the file list once with
your own eyes.

---

## 10. Tag the release

Tag the commit you published, so you can find it again. The tag version and
`pubspec.yaml` must be the same number.

```bash
git tag v0.1.0
git push origin v0.1.0
```

---

## 11. Optional: verified publisher

A verified publisher replaces your personal uploader name with a domain, for
example `pub.dev/publishers/yourdomain.dev`. You need a domain you control.
It is not required to publish.

1. Open <https://pub.dev/create-publisher> while logged in.
2. Enter the domain. pub.dev shows a DNS TXT record. Add that record at the
   domain, wait for DNS, and click verify. The exact record is shown in that
   form. Copy it from there rather than inventing one.
3. Open the package admin page
   (`https://pub.dev/packages/distortion_wave_transition/admin`) and transfer
   the package to the publisher.
4. In `pubspec.yaml` you can then set:

```yaml
publisher: yourdomain.dev
```

Leave `homepage` and `repository` as the GitHub URLs.

---

## 12. Optional: publish from GitHub Actions

pub.dev can accept publishes from GitHub Actions without a long-lived secret.
Set it up only after the first manual publish works, so you know the package
itself is valid.

1. On the package admin page, open **Automated publishing** and enable
   GitHub Actions. Point it at `AzureBlaze-f3x/distortion_wave_transition`
   and the tag pattern `v{{version}}` (so tag `v0.1.0` publishes version
   `0.1.0`). The admin page is the source of truth if the labels move.
2. Add `.github/workflows/publish.yml` in the repo:

```yaml
name: Publish to pub.dev

on:
  push:
    tags:
      - 'v[0-9]+.[0-9]+.[0-9]+*'

jobs:
  publish:
    runs-on: ubuntu-latest
    permissions:
      id-token: write
    steps:
      - uses: actions/checkout@v4
      - uses: subosito/flutter-action@v2
        with:
          channel: stable
      - run: flutter pub get
      - run: flutter test
      - run: flutter pub publish --force
```

3. Push the workflow to `main`. It does not publish until you push a tag.
4. Publishing is then:

```bash
# bump version and CHANGELOG first, commit, push
git tag v0.1.1
git push origin v0.1.1
```

The official write-up, including the screenshots of the admin toggles, is
<https://dart.dev/tools/pub/automated-publishing>.

---

## 13. Shipping an update

1. Change the code.
2. Bump `version` in `pubspec.yaml` using semver:

   - A fix: `0.1.0` to `0.1.1`.
   - A new feature that does not break callers: `0.1.0` to `0.2.0`.
   - A breaking API change after you have shipped `1.0.0`: bump the major
     number (`1.4.2` to `2.0.0`).

   While the version is still `0.x`, callers already expect that any release
   might break. Say so in the changelog when you do. Once you ship `1.0.0`,
   a breaking change must bump the major number. A new feature bumps the
   minor number. A fix bumps the patch number.
3. Add a new heading at the **top** of `CHANGELOG.md`:

```markdown
## 0.1.1

* What changed, in a sentence a user can act on.
```

4. Run `flutter analyze`, `flutter test`, and `flutter pub publish --dry-run`.
5. Commit, push, `flutter pub publish`, then `git tag v0.1.1` and push the tag.

You cannot edit a version after it is published. If something is wrong, publish
the next number. Do not delete the old heading from the changelog.

---

## 14. Retract a version, or discontinue the package

**Retract** when a version is broken and you do not want new apps to pick it
up. Anyone who already pinned it can still download it.

Open `https://pub.dev/packages/distortion_wave_transition/admin`, find the
version, and retract it. Write a short reason. This Flutter version has no
`pub retract` command. The admin page is where you do it.

Retracting does not free the version number. The next publish must be a new
number. Publish the fixed version first if you can, so users have something
to move to.

**Discontinue** when you are abandoning the package. On the same admin page,
mark it discontinued. You can name a replacement package. The page stays up,
with a warning, and you can reverse it later.

---

## Copy you can paste on release day

From a clean tree, with the GitHub URLs and the GIF already committed:

```bash
flutter analyze && flutter test && flutter pub publish --dry-run
flutter pub publish
git tag v0.1.0
git push origin v0.1.0
```
