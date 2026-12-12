
name: Build APK

on:
  push:
    branches: ["main"]
  workflow_dispatch:

permissions:
  contents: read

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout Repository
        uses: actions/checkout@v4

      - name: Setup Java
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - name: Setup Flutter
        uses: subosito/flutter-action@v2
        with:
          flutter-version: "3.19.x"
          channel: stable
          cache: true

      - name: Cache Gradle Dependencies
        uses: actions/cache@v4
        with:
          path: |
            ~/.gradle/caches
            ~/.gradle/wrapper
          key: ${{ runner.os }}-gradle-${{ hashFiles('**/*.gradle*', '**/gradle-wrapper.properties') }}
          restore-keys: |
            ${{ runner.os }}-gradle-

      - name: Generate Flutter Project
        run: |
          cp lib/main.dart /tmp/main.dart
          flutter create --platforms=android --project-name swad_ka_jadu --org com.swadkajadu .
          cp /tmp/main.dart lib/main.dart

      - name: Install Dependencies
        run: flutter pub get

      - name: Build Release APK
        run: |
          for attempt in 1 2 3; do
            echo "Build attempt $attempt"
            if flutter build apk --release; then
              exit 0
            fi
            echo "Build failed. Waiting before retry..."
            sleep 30
          done
          exit 1

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: SWAD-KA-JADU-APK
          path: build/app/outputs/flutter-apk/app-release.apk
          if-no-files-found: error
            
