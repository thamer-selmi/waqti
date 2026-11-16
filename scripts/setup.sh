#!/usr/bin/env bash
# Run once after copying these files into a project created with `flutter create`.
set -euo pipefail

flutter pub add flutter_riverpod go_router shared_preferences intl:any
flutter pub add --dev flutter_lints
flutter pub get
flutter gen-l10n

# Never commit signing keys or secrets.
touch .gitignore
for line in key.properties '*.jks' '*.keystore' .env build/symbols/; do
  grep -qxF "$line" .gitignore || echo "$line" >> .gitignore
done

flutter analyze
flutter test
