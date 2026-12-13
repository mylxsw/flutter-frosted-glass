#!/bin/sh
# Run from the repository root after building the pilot for Web. Chrome's
# widget test server serves test/, not build/unit_test_assets (native shaders).
set -eu
shader=example/build/web/assets/packages/frosted_glass/shaders/liquid_lens.frag
test -f "$shader" || { echo 'Build example/lib/liquid_pilot.dart for Web first.' >&2; exit 1; }
mkdir -p test/assets/shaders
target=test/assets/shaders/liquid_lens.frag
ln -s "../../../$shader" "$target"
trap 'rm -f "$target"; rmdir test/assets/shaders test/assets 2>/dev/null || true' EXIT
flutter test --platform chrome --no-pub --reporter expanded \
  --name 'GlassButton|GlassSlideToConfirm' \
  test/liquid_pilot_test.dart test/frosted_glass_test.dart test/quality_regression_test.dart
