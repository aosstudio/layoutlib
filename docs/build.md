# Building Layoutlib

Use a disk-backed checkout with the `build-common` submodule initialized. The build uses the Temurin JDK 25 archives in `locks/jdk.tsv`. Run `bash scripts/fetch-jdk.sh` once per checkout before compiling. No Studio build is required.

## Linux and Windows ARM64

Use Linux x86-64 with Docker, Git, Python 3, patch and Zstandard. Source preparation runs on the host. Compilation and packaging run in a digest-pinned Debian container. Bubblewrap isolates Soong from the network. Allow about 18 GiB for the exported x86-64 glibc sources and another 5.1 GiB for its build directory. Each component needs a separate source tree.

```sh
version=$(cat locks/version)
mkdir -p out/dist
bash scripts/prepare-layoutlib-source.sh native out/source-native
bash ci/run-debian.sh bash scripts/build-layoutlib.sh native out/source-native out/build-native out/jdk
bash ci/run-debian.sh bash scripts/package.sh native out/build-native "out/dist/aosstudio-layoutlib-$version-x86_64-linux-gnu.tar.zst"
```

Use `x86_64-linux-musl`, `aarch64-linux-gnu` or `aarch64-linux-musl` in place of `native` and the corresponding archive suffix for the other Linux targets. The `windows-arm64` cross-build produces the `aarch64-windows` archive. Studio obtains Windows x64 directly from Google Maven.

## Shared Java and framework resources

The host-independent Java and resource build uses the additional source selections in `locks/layoutlib-common-source.tsv`. Its input check also covers the public, system, and module-library API compatibility targets that generate the framework stubs. Prepare the published Kotlin 2.2.0 and Accessibility Test Framework (ATF) 4.1.1 dependencies and the pinned AOSStudio Lint binaries before starting the offline build.

```sh
bash scripts/prepare-layoutlib-source.sh common out/source-common
PYTHONPATH=build-common/python python3 scripts/prepare-layoutlib-java.py out/source-common out/inputs
bash ci/run-debian.sh bash scripts/build-layoutlib.sh common out/source-common out/build-common out/jdk
bash ci/run-debian.sh bash scripts/package.sh common out/build-common "out/dist/aosstudio-layoutlib-$(cat locks/version)-common.tar.zst"
```

The ATF host JAR includes `BuildCompat` from its AndroidX Core dependency. The validator uses the public `View` hierarchy builder. The combined `View` and `AccessibilityNodeInfo` hierarchy is unavailable with this release. Packaging preserves the locked upstream Layoutlib notice and adds the source notices for Conscrypt, Cronet, Perfetto, public ATF, and the framework resource JAR. When updating the source locks, compare the shipped Layoutlib dependency notices with the upstream notice again. The component archives and framework resource JAR use `locks/layoutlib-source-date-epoch`, the commit time of the pinned AOSP Layoutlib source.

## macOS

Use Apple Silicon with Xcode 27.2, GNU coreutils, GNU tar and Zstandard. Set `DEVELOPER_DIR` to the Xcode developer directory. The source tree needs case-sensitive APFS. The Build workflow mounts a disk-backed sparse bundle for this purpose. Soong builds universal libraries using the Rust tools and standard libraries in `locks/layoutlib-rust-macos.tsv`. The script signs each slice and checks its deployment target.

```sh
export PATH="$(brew --prefix coreutils)/libexec/gnubin:$PATH"
mkdir -p out/dist out/layoutlib-macos
bash scripts/prepare-layoutlib-source.sh macos /Volumes/StudioLayoutlib/source
bash scripts/build-macos-layoutlib.sh /Volumes/StudioLayoutlib/source out/jdk/Contents/Home out/layoutlib-macos
bash scripts/package.sh macos out/layoutlib-macos "out/dist/aosstudio-layoutlib-$(cat locks/version)-macos.tar.zst"
```

## Updating the source locks

The Linux x86-64 glibc Layoutlib build uses the AOSP 17 r2 sources in `locks/layoutlib-native-x86_64-linux-gnu.tsv`. Source preparation uses shallow Git fetches and retries individual transfers. On GitHub runners, native and common jobs share Git object packs in the repository's GHCR download cache when the URL, commit and path selection match. GitHub origins are fetched directly. The exporter rebuilds pack indexes and uses the locked commit to recreate the source tree on a cache hit. Soong resolves host dependencies inside a network namespace. The build checks the source input set against the full AOSP reference graph and runs a Ninja dry run before compiling either library.

When updating the AOSP revision, regenerate the reference with the full manifest, the same DNG-removal patch, `aosp_arm64` / `aosp_current` / `userdebug`, and `SOONG_PARTIAL_ANALYSIS=layoutlib_jni`. Set `ALLOW_MISSING_DEPENDENCIES=false` for this reference. Hash the sorted, unique `ninja -t inputs` paths for the two installed host libraries after removing the output directories and source-root prefix. Check that the sparse build produces the same list before updating the digest lock.

## Publishing

Set `locks/version` to the AOSP tag without the `android-` prefix. In Build, select `all` or any combination of `common`, the four Linux ABIs, Windows ARM64 and `macos`. The macOS archive contains both architectures. To retry macOS while Linux builds are still running, start another Build with only `macos` selected. Clear the default Linux x86-64 glibc selection first.

Each component is uploaded and verified independently. On `main`, each verified archive updates its own Nightly asset and preserves the others. On Linux, run `bash scripts/verify.sh out/dist <archive-filename>` to check one archive, or omit the filename to check all seven.

Run Release on `main` with the build revision to copy all seven Nightly archives to a versioned release. Release requires the complete set for the selected AOSP version. Studio pins the tag and archive digests after publication.
