# Third-party materials

## DROID

The [DROID robot platform](https://github.com/droid-dataset/droid/tree/33ae6a67274f36d2e29525b86f23a56616ef43a7) is an external dependency. This snapshot omits upstream source files and meshes. The installer reads the pinned Git objects and applies the local changes listed in `setup/droid_files.json`. It verifies the resulting SHA-256 digests and refuses to overwrite differing files. Keep generated files local.

We found no repository-wide license granting redistribution of the platform code or model assets at this revision. Dataset terms should not be assumed to cover software or meshes. Confirm permission for your intended use, including modifications, before distribution. This document grants no rights to upstream work.

## Project code

The snapshot does not assign a license to project contributions. Obtain clearance from the rights holders and choose a license for the material you own before public release. Check contributor permissions for local modifications and integration code. Dependencies installed separately remain subject to their own terms.

## Polymetis

The [Fairo Polymetis source](https://github.com/facebookresearch/fairo/tree/0a01a7fa7a7c65b2f9a3aebf5e79040940daf9d2/polymetis) is fetched separately. The local patch includes upstream context under the [Polymetis MIT license](patches/LICENSE-Polymetis). Keep this notice with the patch. The patch changes controller configuration, startup, gripper handling, and native code.

The installer obtains libfranka, Miniconda, and the Linux kernel separately. Review the corresponding upstream terms before redistributing any resulting build.
