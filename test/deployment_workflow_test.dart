import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final workflow = File('.github/workflows/deploy.yml')
      .readAsStringSync()
      .replaceAll('\r\n', '\n');

  test('Firebase deployment stays manual and release-SHA bound', () {
    expect(workflow, contains('workflow_dispatch:'));
    expect(workflow, isNot(contains('\n  push:')));
    expect(workflow, isNot(contains('\n  pull_request:')));
    expect(workflow, contains(r'ref: ${{ inputs.commit_sha }}'));
    expect(workflow, contains(r'actual_sha="$(git rev-parse HEAD)"'));
    expect(workflow, contains('git merge-base --is-ancestor'));
  });

  test('both jobs require the matching protected environment guard', () {
    expect(
      'PIPE_DEPLOY_ENVIRONMENT_GUARD:'.allMatches(workflow),
      hasLength(2),
    );
    expect(
      workflow,
      contains(r'${{ secrets.PIPE_DEPLOY_ENVIRONMENT_GUARD }}'),
    );
    expect(
      workflow,
      contains(
        'The protected deployment environment guard does not match '
        r'$PIPE_ENV.',
      ),
    );
    expect(
      workflow,
      contains(
        'The protected deployment environment guard does not match the '
        'selected environment.',
      ),
    );
  });

  test('deployment uses Firebase CI token and exact Firebase project guards',
      () {
    expect(workflow, contains('permissions:\n  contents: read'));
    expect(
        workflow, contains(r'FIREBASE_TOKEN: ${{ secrets.FIREBASE_TOKEN }}'));
    expect(workflow, isNot(contains('service_account_key')));
    expect(workflow, contains('flutter-flow-pipe'));
    expect(workflow, contains('Staging cannot deploy to the production'));
    expect(workflow,
        contains('App Check is disabled for this production release'));
  });

  test('web worker keeps release source clean and Flutter cache hashes exact',
      () {
    final generationIndex = workflow.indexOf(
      'node tool/configure_firebase_messaging_worker.mjs',
    );
    final webBuildIndex = workflow.indexOf('flutter build web');
    final restoreIndex =
        workflow.indexOf('restore_worker\n          trap - EXIT');
    final manifestIndex = workflow.indexOf('node tool/release_manifest.mjs');

    expect(generationIndex, greaterThan(-1));
    expect(webBuildIndex, greaterThan(generationIndex));
    expect(restoreIndex, greaterThan(webBuildIndex));
    expect(manifestIndex, greaterThan(restoreIndex));
    expect(
      workflow,
      contains('worker_path="web/firebase-messaging-sw.js"'),
    );
    expect(workflow, contains('trap restore_worker EXIT'));
    expect(
      workflow,
      contains(r'git restore --source=HEAD --worktree -- "$worker_path"'),
    );
    expect(workflow, contains('git status --porcelain'));
    expect(workflow, contains('test -s build/web/firebase-messaging-sw.js'));
  });

  test('production deploy pins complete mobile association documents', () {
    expect(
      workflow,
      contains(
        r'PIPE_ANDROID_APP_SIGNING_SHA256: '
        r'${{ vars.PIPE_ANDROID_APP_SIGNING_SHA256 }}',
      ),
    );
    expect(
      workflow,
      contains(
        r'if [[ "$PIPE_ENV" == "production" && '
        r'-z "${PIPE_ANDROID_APP_SIGNING_SHA256:-}" ]]',
      ),
    );
    final webBuildIndex = workflow.indexOf('flutter build web');
    final associationIndex = workflow.indexOf(
      'node tool/mobile_link_associations.mjs',
    );
    final manifestIndex = workflow.indexOf('node tool/release_manifest.mjs');
    final deployIndex = workflow.indexOf('firebase deploy \\');
    expect(associationIndex, greaterThan(webBuildIndex));
    expect(manifestIndex, greaterThan(associationIndex));
    expect(deployIndex, greaterThan(manifestIndex));
    expect(
      workflow,
      contains(r'--android-sha256 "$PIPE_ANDROID_APP_SIGNING_SHA256"'),
    );
    expect(
      workflow,
      contains('--output-dir build/web/.well-known'),
    );
    expect(
      workflow,
      contains('test -s build/web/.well-known/assetlinks.json'),
    );
    expect(
      workflow,
      contains(
        'test -s build/web/.well-known/apple-app-site-association',
      ),
    );

    final hostingDeployIndex = workflow.indexOf('firebase deploy \\');
    final hostedCheckIndex = workflow.indexOf(
      'name: Verify production mobile association documents',
    );
    final parityIndex = workflow.indexOf(
      'name: Prove deployed Function parity',
    );
    expect(hostedCheckIndex, greaterThan(hostingDeployIndex));
    expect(parityIndex, greaterThan(hostedCheckIndex));
    expect(
      workflow,
      contains(
        r"if: ${{ inputs.environment == 'production' && "
        r"inputs.deployment_scope == 'full' }}",
      ),
    );
    expect(workflow, contains('for host in pipebuyer.com www.pipebuyer.com'));
    expect(workflow, contains('--max-redirs 0'));
    expect(workflow, contains(r'[[ "$status" == "200" ]]'));
    expect(workflow, contains("! grep -Eiq '^Location:' \"\$headers\""));
    expect(workflow, isNot(contains('IGNORECASE')));
    expect(workflow, contains('tolower(\$0) ~ /^content-type:/'));
    expect(workflow, contains(r'[[ "$media_type" == "application/json" ]]'));
    expect(workflow, contains(r'cmp --silent "$expected" "$body"'));
  });

  test('deployment proves full-service parity and retains visual evidence', () {
    expect(
      workflow,
      contains(
        '--only auth,hosting,functions,firestore:rules,'
        'firestore:indexes,storage',
      ),
    );
    expect(
      workflow,
      contains('--only auth,firestore,functions,storage'),
    );
    expect(workflow, contains('firebase functions:list'));
    expect(workflow, contains('node tool/function_parity.mjs'));
    expect(workflow, contains('visual-acceptance:'));
    expect(workflow, contains('mobile-390x844.png'));
    expect(workflow, contains('desktop-1440x1000.png'));
    expect(workflow, contains('retention-days: 30'));
  });

  test('deletion rollout installs protections before opening the routes', () {
    final start = workflow.indexOf('Deploy account protections before opening');
    final end = workflow.indexOf('Verify production mobile association');
    final scope = workflow.substring(start, end);
    final rules = scope.indexOf('deploy "firestore:rules,storage"');
    final agent = scope.indexOf(r'deploy "$(targets agent)"');
    final protect =
        scope.indexOf(r'batch=("${callable_targets[@]:offset:20}")');
    final finalize = scope.indexOf(r'deploy "$(targets finalize)"');
    final entry = scope.indexOf(r'deploy "$(targets entry)"');
    final activate = scope.indexOf(r'deploy "$(targets activate)"');

    expect(scope,
        contains(r"inputs.deployment_scope == 'account-deletion' || "
            r"inputs.deployment_scope == 'account-privacy'"));
    expect(rules, greaterThan(-1));
    expect(agent, greaterThan(rules));
    expect(protect, greaterThan(agent));
    expect(finalize, greaterThan(protect));
    expect(entry, greaterThan(finalize));
    expect(activate, greaterThan(entry));
    expect(scope, isNot(contains('auth,hosting')));
    expect(scope, isNot(contains('--force')));
  });

  test('deployment retains exact-release machine-readable evidence', () {
    expect(
      workflow,
      contains(
        '--message "Pipe Buyer \$PIPE_ENV \$PIPE_RELEASE_SHA workflow '
        r'${{ github.run_id }}"',
      ),
    );
    expect(
      workflow,
      contains(
        '--force \\\n            --non-interactive 2>&1 | tee build/firebase-deploy.log',
      ),
    );
    expect(
      '            --force \\\n'.allMatches(workflow),
      hasLength(1),
    );
    expect(
      workflow,
      contains(
        'name: firebase-release-evidence-'
        r'${{ inputs.environment }}-${{ inputs.commit_sha }}-'
        r'${{ github.run_id }}',
      ),
    );
    for (final evidencePath in <String>[
      'build/release-manifest.json',
      'build/firebase-deploy.log',
      'build/deployed-functions.json',
      'build/function-parity-marketplace.json',
      'build/function-parity-agent.json',
    ]) {
      expect(workflow, contains(evidencePath));
    }
  });

  test('controlled web releases require a public support address', () {
    expect(
      workflow,
      contains(
          r'PIPE_PUBLIC_SUPPORT_EMAIL: ${{ vars.PIPE_PUBLIC_SUPPORT_EMAIL }}'),
    );
    expect(workflow, contains('PIPE_PUBLIC_SUPPORT_EMAIL\n'));
    expect(
      workflow,
      contains(
          '--dart-define=PIPE_PUBLIC_SUPPORT_EMAIL=\$PIPE_PUBLIC_SUPPORT_EMAIL'),
    );
  });
}
