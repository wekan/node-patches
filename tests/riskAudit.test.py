import contextlib
import hashlib
import importlib.util
import io
import json
from pathlib import Path
import subprocess
import tempfile
import unittest
ROOT=Path(__file__).resolve().parent.parent
spec=importlib.util.spec_from_file_location('risk',ROOT/'releases/risk-audit.py')
r=importlib.util.module_from_spec(spec);spec.loader.exec_module(r)
class RiskAudit(unittest.TestCase):
    def setUp(self):
        (ROOT/'.tools/tmp').mkdir(parents=True,exist_ok=True)
        self.tmp=tempfile.TemporaryDirectory(dir=ROOT/'.tools/tmp')
        self.root=Path(self.tmp.name)
        self.file=self.root/'main.js'
        self.file.write_text('console.log("local diagnostics"); fetch("https://service.example/api");')
        self.policy={'roots':['.'],'initialized':True,'files':r.collect(self.root,{'roots':['.']})}
    def tearDown(self):self.tmp.cleanup()
    def test_reviewed_patch_reference_is_info_and_new_urls_still_fail(self):
        self.file.unlink()
        patch = self.root/'fix.patch'
        patch.write_text('+// Reference: https://github.com/example/project/issues/123\n')
        policy = {'roots':['.'], 'initialized':True, 'files':r.collect(self.root, {'roots':['.']})}
        policy['files']['fix.patch']['reason'] = 'Issue reference in a comment; no network call.'
        with contextlib.redirect_stdout(io.StringIO()) as output:
            r.inspect(self.root, policy)
        self.assertIn('known reference', output.getvalue())
        self.assertIn('Known baseline URL matches: 1', output.getvalue())
        patch.write_text(patch.read_text()+'+fetch("https://new.example/report");\n')
        with self.assertRaisesRegex(ValueError, 'new URL'): r.inspect(self.root, policy)

    def test_node_upstream_baseline_is_initialized_and_rejects_new_url(self):
        policy = json.loads((ROOT/'releases/upstream-risk-baseline.json').read_text())
        self.assertTrue(policy['initialized'])
        # The baseline is re-recorded for each new upstream release, so the
        # exact number moves; what must hold is that it is a release of the
        # major this repo builds and that its source link names that release.
        major = (ROOT/'node-major.txt').read_text().strip()
        version = policy['provenance']['version']
        self.assertRegex(version, r'^v' + major + r'\.\d+\.\d+$')
        self.assertEqual(policy['provenance']['source'], 'https://github.com/nodejs/node/tree/' + version)
        self.assertIn('lib/internal/bootstrap/node.js', policy['files'])
        self.file.write_text('fetch("https://new-telemetry.invalid/report")')
        with self.assertRaisesRegex(ValueError, 'new URL'): r.inspect(self.root, policy)

    def test_netbsd_build_downloads_are_allowed_only_at_reviewed_paths(self):
        policy = json.loads((ROOT/'releases/risk-baseline.json').read_text())
        script = self.root/'releases/build-netbsd.sh'
        script.parent.mkdir()
        original = (ROOT/'releases/build-netbsd.sh').read_text()
        script.write_text(original)
        self.file.write_text('')
        r.inspect(self.root, policy)

        self.file.write_text('fetch("https://unexpected.example/report")')
        with self.assertRaisesRegex(ValueError, 'main.js: new URL origin'):
            r.inspect(self.root, policy)
        self.file.write_text('')
        script.write_text(original.replace('/10.1/All', '/10.1/Other'))
        with self.assertRaisesRegex(ValueError, 'releases/build-netbsd.sh: new URL origin'):
            r.inspect(self.root, policy)

    def test_cancellation_run_link_is_allowed_only_in_stop_builds(self):
        policy = json.loads((ROOT/'releases/risk-baseline.json').read_text())
        script = self.root/'releases/stop-builds.sh'
        script.parent.mkdir()
        original = (ROOT/'releases/stop-builds.sh').read_text()
        self.file.write_text('')
        url_sample = 'RUN_URL="https://github.com/$repo/actions/runs/$id"\n'
        script.write_text(url_sample + original)
        r.inspect(self.root, policy)

        self.file.write_text('fetch("https://unexpected.example/report")')
        with self.assertRaisesRegex(ValueError, 'main.js: new URL origin'):
            r.inspect(self.root, policy)
        self.file.write_text('')
        script.write_text(url_sample.replace('/actions/runs/', '/issues/') + original)
        with self.assertRaisesRegex(ValueError, 'releases/stop-builds.sh: new URL origin'):
            r.inspect(self.root, policy)

    def test_upstream_sqlite_reference_is_allowed_only_in_its_source_file(self):
        policy = json.loads((ROOT/'releases/upstream-risk-baseline.json').read_text())
        self.file.write_text('')
        path = self.root/'deps/undici/src/lib/cache/sqlite-cache-store.js'
        path.parent.mkdir(parents=True)
        path.write_text('// https://www.sqlite.org/rescode.html#busy')
        r.inspect(self.root, policy)
        self.file.write_text('// https://www.sqlite.org/rescode.html#busy')
        with self.assertRaisesRegex(ValueError, 'main.js: new URL'):
            r.inspect(self.root, policy)

    def test_upstream_clang_reference_is_allowed_only_in_configure(self):
        policy = json.loads((ROOT/'releases/upstream-risk-baseline.json').read_text())
        url = ('https://github.com/llvm/llvm-project/blob/68b03cf380e61c86aa59f94a10e8ce2d4c10cbb0'
               '/clang/lib/Driver/ToolChains/Gnu.cpp#L351-L366')
        configure = self.root/'configure.py'
        configure.write_text('# ' + url + '\n')
        self.file.write_text('')
        r.inspect(self.root, policy)
        self.file.write_text('// ' + url)
        with self.assertRaisesRegex(ValueError, 'main.js: new URL'):
            r.inspect(self.root, policy)
        self.file.write_text('')
        configure.write_text('# ' + url + '?unexpected=1\n')
        with self.assertRaisesRegex(ValueError, 'configure.py: new URL'):
            r.inspect(self.root, policy)

    def test_ordinary_hash_changes_and_local_logging_do_not_block(self):
        self.file.write_text('console.log("more local diagnostics"); fetch("https://service.example/api");')
        r.inspect(self.root,self.policy)
    def test_new_urls_and_keywords_stop_with_evidence(self):
        for text,expected in [('fetch("https://new.example/upload?secret=redacted")','new URL'),('new TelemetryClient()','suspicious keyword')]:
            self.file.write_text(text)
            with self.assertRaisesRegex(ValueError,expected) as result:r.inspect(self.root,self.policy)
            self.assertNotIn('secret=',str(result.exception))
    def test_version_url_allowance_is_limited_to_exact_file_and_host(self):
        self.policy['allowUrlPatternsByFile'] = {'main.js': [r'https://nodejs\.org/dist/v26\.\d+\.\d+/']}
        self.file.write_text('fetch("https://nodejs.org/dist/v26.100.0/")')
        r.inspect(self.root, self.policy)
        (self.root/'other.js').write_text(self.file.read_text())
        with self.assertRaisesRegex(ValueError, 'other.js'): r.inspect(self.root, self.policy)
        (self.root/'other.js').unlink()
        for url in ['https://evil.example/dist/v26.100.0/', 'https://nodejs.org/dist/v26.100.0/?report=1',
                    'https://nodejs.org/dist/v27.0.0/']:
            self.file.write_text('fetch("'+url+'")')
            with self.assertRaisesRegex(ValueError, 'new URL'): r.inspect(self.root, self.policy)

    def test_known_bad_hash_always_blocks_source_or_binary(self):
        self.policy['denyHashes']=[hashlib.sha256(self.file.read_bytes()).hexdigest()]
        with self.assertRaisesRegex(ValueError,'hash'):r.inspect(self.root,self.policy)
        with self.assertRaisesRegex(ValueError,'hash'):r.artifact(self.file,self.policy)
    def test_baselined_keyword_is_not_blanket_for_new_occurrences(self):
        self.file.write_text('/* TelemetryClient compatibility */')
        self.policy['files']=r.collect(self.root,self.policy)
        r.inspect(self.root,self.policy)
        self.file.write_text('/* TelemetryClient compatibility */ new TelemetryClient()')
        with self.assertRaisesRegex(ValueError,'keyword'):r.inspect(self.root,self.policy)
    def test_new_files_are_scanned_and_test_fixtures_are_not_runtime(self):
        (self.root/'tests').mkdir();(self.root/'tests/fixture.js').write_text('new TelemetryClient()')
        r.inspect(self.root,self.policy)
        (self.root/'new.js').write_text('new TelemetryClient()')
        with self.assertRaisesRegex(ValueError,'new.js'):r.inspect(self.root,self.policy)
    def test_artifact_urls_and_telemetry_signatures(self):
        r.artifact(self.file,{'artifactUrls':['https://service.example/api']})
        with self.assertRaisesRegex(ValueError,'New URL'):r.artifact(self.file,{'artifactUrls':[]})
        self.file.write_text('mongosh-telemetry.mongodb.com')
        with self.assertRaisesRegex(ValueError,'Telemetry indicator'):r.artifact(self.file,{})
    def test_cli_exit_code_blocks_findings_but_not_hash_drift(self):
        policy=self.root/'policy.json';policy.write_text(json.dumps(self.policy))
        self.policy['exclude']=['policy.json'];policy.write_text(json.dumps(self.policy))
        for text,code in [('console.log("local logging");',0),('fetch("https://new.example/report")',1)]:
            self.file.write_text(text)
            result=subprocess.run(['python3','-B',str(ROOT/'releases/risk-audit.py'),'--source',str(self.root),'--policy',str(policy)],capture_output=True,text=True)
            self.assertEqual(result.returncode,code,result.stdout+result.stderr)
if __name__=='__main__':unittest.main()
