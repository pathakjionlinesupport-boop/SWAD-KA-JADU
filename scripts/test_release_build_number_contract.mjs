import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';

const workflow = await readFile(new URL('../.github/workflows/build.yml', import.meta.url), 'utf8');
const updater = await readFile(new URL('../lib/services/app_update_service.dart', import.meta.url), 'utf8');
const pubspec = await readFile(new URL('../pubspec.yaml', import.meta.url), 'utf8');

assert.match(workflow, /flutter build apk --release --build-number "\$\{\{ github\.run_number \}\}"/);
assert.match(workflow, /flutter build apk --release --split-per-abi --build-number "\$\{\{ github\.run_number \}\}"/);
assert.match(workflow, /flutter build appbundle --release --build-number "\$\{\{ github\.run_number \}\}"/);
assert.match(workflow, /tag_name: app-build-\$\{\{ github\.run_number \}\}/);
assert.match(workflow, /name: SEVA SANGAM build \$\{\{ github\.run_number \}\}/);
assert.match(updater, /RegExp\(r'\^app-build-\(\\d\+\)\$'\)/);
assert.match(updater, /final currentBuild = int\.tryParse\(info\.buildNumber\) \?\? 0/);
assert.match(updater, /if \(latestBuild <= currentBuild\)/);
assert.match(pubspec, /^version: \d+\.\d+\.\d+\+\d+$/m);
assert.match(workflow, /if: always\(\) && github\.event_name == 'push' && github\.ref == 'refs\/heads\/main' && needs\.build\.result == 'success'/);
assert.match(workflow, /needs\.deploy-firestore-rules\.result == 'success'.*needs\.verify-firebase-auth-email-sender\.result == 'success'.*needs\.deploy-firebase-hosting\.result == 'success'/);
console.log('PASS: APK, ABI APK, AAB and app-build release tag all use github.run_number; updater compares that tag to PackageInfo buildNumber; release gate runs despite skipped sandbox dependency and still requires every deployment job to succeed.');
