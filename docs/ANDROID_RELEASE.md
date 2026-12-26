# Release B.O.D. for Android and publish it on Google Play

Instruction for an AI agent with write access to `github.com/zhitya/bod-game`. Written on 26 December 2026 for Godot 4.8.

**Your goal:** a signed Android build made by GitHub Actions, tested on the owner's phone, then published on Google Play.

Steps marked **[AGENT]** are yours. Steps marked **[OWNER]** need Sergii's Google account, money, phone or a decision. Ask him, then wait. Reply to him in Ukrainian.

## Rules
1. Never ask for a password, keystore file or service-account JSON in chat. The owner enters them in GitHub Secrets himself. Never print or commit them.
2. Never move or overwrite an existing tag, and never force-push. `v1.8.0` is already used.
3. Do not accept Google agreements, pay, answer declarations or press "Send for review" for the owner.
4. Do not weaken a failing check to make a build green. Read the log and fix the cause.
5. Follow `.agents/skills/*`: English code comments, all player texts in EN/DE/UK in `scripts/loc.gd`, documentation updated with the code.
6. The package name `com.zhitya.bod` can never change after the first upload to Play. Get the owner's confirmation in phase 3.

## What is already done (branch `android-controls`)
| Part | Where |
|---|---|
| Touch controls, settings, layout editor | `scripts/touch/` |
| Back button, pause and save when minimised, landscape | `touch_controls.gd`, `project.godot` |
| Export presets `Android` (APK) and `Android Play` (AAB) | `export_presets.cfg` |
| Launcher icons | `assets/sprites/android/` |
| Store texts, icon, feature graphic, 8 screenshots | `docs/store/` |
| Privacy policy, linked in the game under Credits | `docs/store/privacy-policy.md` |

Checked before handover: 34 scripted touch checks, all 40 sectors open, keyboard and mouse still work. A release APK was exported from the preset (target API 36, min API 24, only the `VIBRATE` permission, 16 KB aligned libraries).

**Not checked:** a real phone, real signing, the AAB (Gradle could not be downloaded there), and the new workflow on GitHub.

---

## Phase 1. Put the code on GitHub [AGENT]
1. The branch is in the owner's local folder `C:\Users\PC\googleprojects\firstsimplegame`. If it is not on GitHub yet, push it: `git push origin android-controls`.
2. Create `.github/workflows/android.yml` on that branch with the exact content from the appendix. Your token needs permission to change workflows. If GitHub refuses, ask the owner to add the file on the website.
3. Open a pull request `android-controls` → `main`.

**Done when:** the workflows `Build` and `Android` are both green on the pull request, and the run has the artifact `BOD-android-apk`.

If `Android` fails, look here first:
| Message | Cause |
|---|---|
| `JAVA_HOME_17_X64` is empty, or `apksigner` is missing | The GitHub image changed. Install JDK 17 with `actions/setup-java`, or the listed SDK packages with `sdkmanager`. |
| "ETC2/ASTC texture compression is required" | `textures/vram_compression/import_etc2_astc=true` is missing in `project.godot`. |
| Keystore or alias error | Wrong secret. Key password and store password must be the same. |
| Gradle error about SDK or NDK | Install the version it names with `sdkmanager`. Godot 4.8 uses build-tools 36.1.0, platform 36 and NDK 29.0.14206865. |

## Phase 2. Test on a phone [OWNER], fixes [AGENT]
1. The owner downloads `BOD-android-apk` from the run, unpacks the ZIP and installs `BOD.apk` on the phone. Android will ask to allow this source.
2. Until the signing secrets exist, every build has a different temporary key. The previous test version must be uninstalled first, and its progress is lost.
3. Ask the owner to go through this list and report phone model, Android version and result:
   - [ ] Game starts in landscape, full screen, with sound
   - [ ] Move and shoot at the same time; jump while shooting
   - [ ] Ladders, dropping through platforms, dash, jetpack, weapon change
   - [ ] **Controls** menu: drag a button, change its size, restart the game, the change is still there
   - [ ] All three aiming modes
   - [ ] Back button pauses the game; in the main menu it closes it
   - [ ] A phone call or the Home button: the game waits on pause and progress is kept
   - [ ] Texts are readable; shop buttons can be hit
   - [ ] Smooth play in Sectors 12, 26, 36 and 40; one boss beaten with touch controls
   - [ ] 20 minutes without a crash or strong heating
4. Fix what fails. Changes that move the game balance or the art need the owner's approval first.

Known limits, already in `docs/ROADMAP.md`: black bars on wide phones, small menu text.

**Done when:** the owner writes that the game is good enough to publish. Then merge the pull request.

## Phase 3. Decisions and the signing key [OWNER]
Ask all of these together:
1. **Package name** `com.zhitya.bod`: keep it?
2. **Real names.** The game mentions the SBU (enemies in Sector 17), and the upgrade "Коломойчик" resembles a real person's surname. This can cause complaints or a rejected review. Recommend neutral names for the Play version. If he agrees, change the texts in all three languages.
3. **Secret code `sguvno`** adds toilet humour. Keep it only if the content rating answers mention crude humour.
4. **Contact e-mail** that everyone will see on the Play page.

**The upload key.** The owner runs this on his own PC. `keytool` comes with any JDK (for example Temurin 17):

```powershell
keytool -genkeypair -v -keystore bod-upload.keystore -storetype PKCS12 -alias bod -keyalg RSA -keysize 4096 -validity 10000
[Convert]::ToBase64String([IO.File]::ReadAllBytes("$PWD\bod-upload.keystore")) | Set-Clipboard
```

The second command copies the key as text. In GitHub: **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | Value |
|---|---|
| `ANDROID_KEYSTORE_BASE64` | the copied text |
| `ANDROID_KEYSTORE_USER` | `bod` |
| `ANDROID_KEYSTORE_PASSWORD` | the password he typed |

He must keep the file and the password in two safe places outside the repository.

**Done when:** a new run of `Android` is green and its log has no notice about a temporary key.

## Phase 4. Google Play account [OWNER]
1. Register at <https://play.google.com/console/signup>. It costs 25 USD once and needs identity verification, which can take several days. Start early.
2. Explain the choice: a new **personal** account must run a closed test with at least 12 testers for 14 days in a row before the public release. An **organisation** account needs a registered legal entity and a D-U-N-S number.
3. The owner should start looking for testers now. Suggest 15 to 20 people, so the test survives if some leave.

## Phase 5. Release version [AGENT]
1. Choose the next version with the owner, for example `1.9.0`. On `main`, set it in:
   - `project.godot`: `config/version="1.9.0"`
   - `export_presets.cfg`, Windows preset: `application/file_version="1.9.0.0"` and `application/product_version="1.9.0.0"`
   - the version line in `README.md` and `docs/ARCHITECTURE.md`

   Do not edit `version/code`. The workflow sets it from the run number, so it always grows.
2. After `main` is green, tag it: `git tag v1.9.0 && git push origin v1.9.0`.
3. The tag also publishes the Web and Windows versions. Tell the owner before you push it.

**Done when:** the tag run of `Android` is green and has the artifact `BOD-android-aab`, and the GitHub release has `BOD.apk`.

To build an AAB without a tag: **Actions → Android → Run workflow → bundle**.

## Phase 6. Create the app in Play Console [OWNER], texts from [AGENT]
1. **Create app:** name `B.O.D. Bads Own Dimension`, default language English (United States), Game, Free. A free app can never become a paid one.
2. **Store listing:** copy everything from `docs/store/listing.md`, for English, German and Ukrainian. Upload `icon_512.png`, `feature_graphic.png` and the screenshots.
3. **App content.** Suggested answers. The owner checks and submits them, because he is responsible for them:

| Form | Answer |
|---|---|
| Privacy policy | `https://github.com/zhitya/bod-game/blob/main/docs/store/privacy-policy.md` (open it in a private window first) |
| Ads | No |
| App access | Everything is available without sign-in |
| Data safety | No data collected, no data shared |
| Target audience | 13 and older. Do not select younger groups: they bring the Families rules |
| Content rating | Fill in the questionnaire honestly: violence against monsters and infected humans, frightening scenes, crude humour if kept; no gambling, no purchases, no online contact |
| Government, financial, health, news | No |

## Phase 7. First upload and tests
1. **[OWNER]** **Testing → Internal testing → Create release.** Accept Play App Signing: Google keeps the final key, and the owner's key only proves uploads. Upload `BOD.aab` by hand. The first upload cannot be automatic.
2. **[AGENT]** Read the pre-launch report and the warnings with the owner. "No debug symbols" is only a hint. Fix real errors, then build again.
3. **[OWNER]** Install the game from the internal test link and check it once more.
4. **[OWNER]** **Closed testing:** create a track, add the testers' e-mails or a Google Group, choose the countries, upload the same AAB and send it for review. Send testers the join link.
5. The 14 days count only while at least 12 testers stay joined. Ask them to open the game several times and to write what they noticed. Collect this: Google asks about it later.

**Optional automatic uploads [AGENT + OWNER]:** in Google Cloud, enable "Google Play Android Developer API", create a service account and a JSON key. In Play Console → **Users and permissions**, invite the service account's e-mail and allow only releases to testing tracks for this app. The owner saves the JSON as the secret `PLAY_SERVICE_ACCOUNT_JSON`. Then **Run workflow** with `play_track` sends the AAB as a draft, and the owner publishes it in Play Console.

## Phase 8. Public release [OWNER]
1. After 14 days: **Dashboard → Apply for production.** Prepare answers from the real feedback: how testers were found, what they said, what was changed. Never invent feedback. Google usually replies within 7 days.
2. **Production → Create release** with the tested AAB. Release notes in three languages. Start with 20% of users if Play offers a staged rollout.
3. Watch **Android vitals** (crashes and freezes) and reviews for a week, then go to 100%.
4. **[AGENT]** Add the Play link to `README.md`, set the finished items in `docs/ROADMAP.md` to `[Implemented]`.

## Every later update
New version in the files from phase 5 → merge → tag → internal test → production. Two dates to remember: Google raises the required target API every August, and the 16 KB memory page rule is already fulfilled by Godot 4.8.

## Report to the owner after every phase
What is done, a link to the run or pull request, what is needed from him, and what could not be checked.

## Sources
- [Godot: Exporting for Android](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html), [Gradle builds](https://docs.godotengine.org/en/stable/tutorials/export/android_gradle_build.html)
- [Testing rules for new personal accounts](https://support.google.com/googleplay/android-developer/answer/14151465)
- [App content declarations](https://support.google.com/googleplay/android-developer/answer/9859455)
- [Store graphics](https://support.google.com/googleplay/android-developer/answer/9866151)
- [16 KB page size](https://developer.android.com/guide/practices/page-sizes)

---

## Appendix: `.github/workflows/android.yml`

```yaml
# Builds the Android version of B.O.D.
#
#  push to main, pull request   a test APK appears under "Artifacts" of the run (BOD-android-apk)
#  tag vX.Y.Z                   also builds the signed AAB for Google Play (BOD-android-aab) and adds the APK to the GitHub release
#  "Run workflow" button        tick "bundle" for the AAB, choose "play_track" to send it to Google Play
#
# Secrets (Settings > Secrets and variables > Actions):
#  ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_USER, ANDROID_KEYSTORE_PASSWORD   the upload key, needed for the AAB
#  PLAY_SERVICE_ACCOUNT_JSON                                                   optional, only for uploads to Google Play
name: Android

on:
  push:
    branches: [main]
    tags: ["v*"]
  pull_request:
  workflow_dispatch:
    inputs:
      bundle:
        description: "Build the AAB for Google Play"
        type: boolean
        default: false
      play_track:
        description: "Send the AAB to this Google Play track as a draft"
        type: choice
        options: ["none", "internal", "alpha"]
        default: "none"

permissions:
  contents: read

concurrency:
  group: android-${{ github.ref }}
  cancel-in-progress: ${{ !startsWith(github.ref, 'refs/tags/') }}

defaults:
  run:
    shell: bash

env:
  GODOT_VERSION: "4.8"
  PACKAGE_NAME: com.zhitya.bod

jobs:
  android:
    # This image ships JDK 17, build-tools 36.1.0 and platform 36, which Godot 4.8 needs.
    runs-on: ubuntu-24.04
    timeout-minutes: 45
    env:
      WANT_BUNDLE: ${{ startsWith(github.ref, 'refs/tags/v') || (github.event_name == 'workflow_dispatch' && (inputs.bundle || inputs.play_track != 'none')) }}
    steps:
      - uses: actions/checkout@v7

      - name: Check that the tag matches the game version
        if: startsWith(github.ref, 'refs/tags/v')
        run: |
          game="$(sed -n 's/^config\/version="\(.*\)"/\1/p' project.godot)"
          if [ "v$game" != "$GITHUB_REF_NAME" ]; then
            echo "::error::Tag $GITHUB_REF_NAME, but project.godot says '$game'"
            exit 1
          fi

      - name: Prepare Java, Android SDK and the version code
        run: |
          echo "JAVA_HOME=$JAVA_HOME_17_X64" >> "$GITHUB_ENV"
          test -x "$JAVA_HOME_17_X64/bin/java"
          for p in platform-tools/adb build-tools/36.1.0/apksigner platforms/android-36/android.jar; do
            if [ ! -e "$ANDROID_HOME/$p" ]; then
              yes | "$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" "platform-tools" "build-tools;36.1.0" "platforms;android-36" >/dev/null
              break
            fi
          done
          test -x "$ANDROID_HOME/build-tools/36.1.0/apksigner"
          # Google Play accepts every version code only once. The run number always grows.
          code=$((100 + GITHUB_RUN_NUMBER))
          sed -i "s/^version\/code=.*/version\/code=$code/" export_presets.cfg
          echo "VERSION_CODE=$code" >> "$GITHUB_ENV"

      - name: Prepare the signing key
        env:
          KEY_BASE64: ${{ secrets.ANDROID_KEYSTORE_BASE64 }}
          KEY_USER: ${{ secrets.ANDROID_KEYSTORE_USER }}
          KEY_PASSWORD: ${{ secrets.ANDROID_KEYSTORE_PASSWORD }}
        run: |
          key="$RUNNER_TEMP/upload.keystore"
          if [ -n "$KEY_BASE64" ]; then
            printf '%s' "$KEY_BASE64" | base64 --decode --ignore-garbage > "$key"
          elif [ "$WANT_BUNDLE" = "true" ]; then
            echo "::error::The AAB needs the secrets ANDROID_KEYSTORE_BASE64, ANDROID_KEYSTORE_USER and ANDROID_KEYSTORE_PASSWORD"
            exit 1
          else
            echo "::notice::No signing secrets: the test APK gets a temporary key. Uninstall the previous test version before installing it."
            KEY_USER=temporary
            KEY_PASSWORD=temporary
            keytool -genkeypair -keystore "$key" -alias "$KEY_USER" -storepass "$KEY_PASSWORD" -keypass "$KEY_PASSWORD" \
              -keyalg RSA -keysize 2048 -validity 30 -dname "CN=BOD temporary test key"
          fi
          keytool -list -keystore "$key" -alias "$KEY_USER" -storepass "$KEY_PASSWORD" >/dev/null
          {
            echo "GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$key"
            echo "GODOT_ANDROID_KEYSTORE_RELEASE_USER=$KEY_USER"
            echo "GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$KEY_PASSWORD"
          } >> "$GITHUB_ENV"

      - name: Cache Godot and the Android templates
        id: godot
        uses: actions/cache@v6
        with:
          path: |
            ~/godot
            ~/.local/share/godot/export_templates
          key: godot-${{ env.GODOT_VERSION }}-stable-android

      - name: Download Godot and the Android templates
        if: steps.godot.outputs.cache-hit != 'true'
        run: |
          url="https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable"
          engine="Godot_v${GODOT_VERSION}-stable_linux.x86_64"
          templates="Godot_v${GODOT_VERSION}-stable_export_templates.tpz"
          dest=~/.local/share/godot/export_templates/${GODOT_VERSION}.stable
          mkdir -p ~/godot "$dest"
          cd "$(mktemp -d)"
          for f in "$engine.zip" "$templates" SHA512-SUMS.txt; do
            curl -fsSL --retry 3 -O "$url/$f"
          done
          grep -F -e "  $engine.zip" -e "  $templates" SHA512-SUMS.txt | sha512sum --check --strict
          unzip -q "$engine.zip"
          mv "$engine" ~/godot/godot
          unzip -jqo "$templates" 'templates/version.txt' 'templates/android_*' -d "$dest"

      - name: Import assets
        run: |
          mkdir -p build/android
          touch build/.gdignore
          ~/godot/godot --headless --import --path . 2>&1 | tee "$RUNNER_TEMP/import.log"
          if grep -E "SCRIPT ERROR|Parse Error" "$RUNNER_TEMP/import.log"; then exit 1; fi

      - name: Export the APK
        run: |
          ~/godot/godot --headless --path . --export-release "Android" build/android/BOD.apk 2>&1 | tee "$RUNNER_TEMP/apk.log"
          if grep -E "SCRIPT ERROR|Parse Error" "$RUNNER_TEMP/apk.log"; then exit 1; fi
          tools="$ANDROID_HOME/build-tools/36.1.0"
          "$tools/apksigner" verify --verbose build/android/BOD.apk
          "$tools/zipalign" -c -P 16 4 build/android/BOD.apk
          "$tools/aapt2" dump badging build/android/BOD.apk | tee "$RUNNER_TEMP/badging.txt" | grep -E "^package|dkVersion|uses-permission"
          grep -q "name='$PACKAGE_NAME' versionCode='$VERSION_CODE'" "$RUNNER_TEMP/badging.txt"

      - uses: actions/upload-artifact@v7
        with:
          name: BOD-android-apk
          path: build/android/BOD.apk
          if-no-files-found: error

      - name: Export the AAB for Google Play
        if: env.WANT_BUNDLE == 'true'
        run: |
          ~/godot/godot --headless --path . --install-android-build-template --export-release "Android Play" build/android/BOD.aab 2>&1 | tee "$RUNNER_TEMP/aab.log"
          if grep -E "SCRIPT ERROR|Parse Error|BUILD FAILED" "$RUNNER_TEMP/aab.log"; then exit 1; fi
          test -s build/android/BOD.aab
          jarsigner -verify build/android/BOD.aab | tee "$RUNNER_TEMP/jar.txt"
          grep -q "jar verified" "$RUNNER_TEMP/jar.txt"
          unzip -l build/android/BOD.aab | grep -E "base/lib/(arm64-v8a|armeabi-v7a)/libgodot_android.so"

      - uses: actions/upload-artifact@v7
        if: env.WANT_BUNDLE == 'true'
        with:
          name: BOD-android-aab
          path: build/android/BOD.aab
          if-no-files-found: error

      # The very first AAB has to be uploaded by hand in Play Console. After that this step can do it.
      - name: Send the AAB to Google Play as a draft
        if: github.event_name == 'workflow_dispatch' && inputs.play_track != 'none'
        uses: r0adkll/upload-google-play@e738b9dd8f2476ea806d921b64aacd24f34515a5 # v1.1.5
        with:
          serviceAccountJsonPlainText: ${{ secrets.PLAY_SERVICE_ACCOUNT_JSON }}
          packageName: ${{ env.PACKAGE_NAME }}
          releaseFiles: build/android/BOD.aab
          track: ${{ inputs.play_track }}
          status: draft

      - name: Delete the signing key
        if: always()
        run: rm -f "$RUNNER_TEMP/upload.keystore"

  release-apk:
    needs: android
    if: startsWith(github.ref, 'refs/tags/v')
    runs-on: ubuntu-latest
    permissions:
      contents: write
    steps:
      - uses: actions/download-artifact@v8
        with:
          name: BOD-android-apk
      - name: Add the APK to the release
        env:
          GH_TOKEN: ${{ github.token }}
          GH_REPO: ${{ github.repository }}
        run: |
          # build.yml may be creating the same release at this moment.
          for _ in 1 2 3; do
            gh release view "$GITHUB_REF_NAME" >/dev/null 2>&1 && break
            gh release create "$GITHUB_REF_NAME" --title "B.O.D. $GITHUB_REF_NAME" --generate-notes && break
            sleep 10
          done
          gh release upload "$GITHUB_REF_NAME" BOD.apk --clobber
```
