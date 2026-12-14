# Launcher visibility — 2026-12-14

Baseline main: 563f677872c6c31d377b14cb959e57c16a3d6db3.

The approved 2048px RGB logo remains byte-identical. Android launcher derivatives
use less padding: legacy coverage 64% -> 92%, adaptive source coverage 42% -> 60%.
The circular identity frame, crown, pawns and lettering retain exact resized
full-color pixels inside the protected source disk. Only decorative background
outside the adaptive safe circle becomes transparent. This is launcher-only;
board, in-app logo, iOS AppIcon and splash resources are unchanged.

The adaptive derivative remains inside the 66/108 Android safe circle with a
64/108 antialias margin. Checks examine actual nonzero-alpha pixels, not a
bounding-square approximation, and compare protected badge pixels to the resized
canonical source. Monochrome uses the same larger safe-mask treatment.

Reproduce from apps/mobile:
```sh
python3 tool/generate_branding.py --generate
python3 -m unittest discover -s tool -p test_native_branding.py -v
```
Four branding checks passed locally and in hosted preparation. Strict analysis,
formatting and all 864 Flutter tests passed in hosted preparation run 49235972367.
The Cloud root/workspace became read-only (EROFS, including an escalated write
probe). Resources were reproducibly generated/committed by a manual hosted job
restricted to the isolated feature branch; main CI requirements were unchanged.

Current main installation package:
https://github.com/chandra0000/ludo-lovers-rebuild/actions/runs/49206210943/artifacts/16714764623
Extract the ZIP and choose app-arm64-v8a-release.apk for most modern Android phones.
This is test distribution, not production signing/store approval. iPhone
installation requires an approved signed distribution path; APKs are Android-only.

Fresh normal CI builds and installed-launcher captures are required for the final
branch. Asset/mask checks are not physical launcher acceptance or proof of
recognition/usability. Do not claim Ludo King parity from icon size alone.
