#!/usr/bin/env python3
"""元のproject.godotを変えず、観察v051をローカルMacアプリへ書き出す。"""
import argparse
import hashlib
import json
import plistlib
import re
from pathlib import Path
import shutil
import subprocess
import tempfile

REPO = Path(__file__).resolve().parents[1]
GODOT = Path('/Applications/Godot.app/Contents/MacOS/Godot')

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output', type=Path)
    parser.add_argument('--revision', default='')
    args = parser.parse_args()
    if args.revision and not re.fullmatch(r'[a-z0-9][a-z0-9-]{0,23}', args.revision):
        parser.error('revisionは英小文字・数字・ハイフンで指定してください')
    revision = args.revision
    label = '蝉Final 川辺の観察 v051' + (' ' + revision if revision else '')
    output = (args.output or Path('/Users/mizumori/SemiFinal/builds/macOS/v051' + ('-' + revision if revision else ''))).expanduser().resolve()
    output.mkdir(parents=True, exist_ok=True)
    app = output / ('SemiFinal_Observation_v051' + ('_' + revision if revision else '') + '.app')
    if app.exists():
        parser.error(f'既存のアプリを残すため、別の出力フォルダを指定してください: {app}')
    template = Path.home() / 'Library/Application Support/Godot/export_templates/4.6.2.stable/macos.zip'
    if not template.exists():
        parser.error('Godot 4.6.2の公式macOS書き出しテンプレートが必要です。')
    with tempfile.TemporaryDirectory(prefix='semifinal-export-') as scratch:
        staged = Path(scratch) / 'godot'
        shutil.copytree(REPO / 'godot', staged, ignore=shutil.ignore_patterns('.godot', '*.tmp'))
        project = staged / 'project.godot'
        text=project.read_text().replace('run/main_scene="res://main.tscn"', 'run/main_scene="res://observation/expansion/loading_observation.tscn"')
        text=text.replace('[rendering]', '[rendering]\n\ntextures/vram_compression/import_etc2_astc=true')
        project.write_text(text)
        # 同じ利用者フォルダを使い、元のGodot観察の写真・設定を共有する。
        preset = '''[preset.0]
name="macOS Observation"
platform="macOS"
runnable=true
export_filter="all_resources"
include_filter="*.json"
exclude_filter="observation/tests/*,observation/expansion/tests/*,sounds/*"
export_path=""
script_export_mode=2

[preset.0.options]
export/distribution_type=1
binary_format/architecture="universal"
application/bundle_identifier="com.mizumori.semifinal.observation.v051"
application/short_version="0.51.0"
application/version="0.51.0"
application/app_name="蝉Final 観察 v051"
application/category="Games"
codesign/codesign=3
codesign/identity="-"
notarization/notarization=0
'''
        preset = preset.replace('application/app_name="蝉Final 観察 v051"', 'application/app_name="' + label + '"')
        if revision: preset = preset.replace('com.mizumori.semifinal.observation.v051"', 'com.mizumori.semifinal.observation.v051.' + revision + '"')
        (staged / 'export_presets.cfg').write_text(preset)
        for name, command in [
            ('import.log', [str(GODOT), '--headless', '--editor', '--path', str(staged), '--import']),
            ('export.log', [str(GODOT), '--headless', '--path', str(staged), '--export-release', 'macOS Observation', str(app)]),
        ]:
            print(name, flush=True)
            with (output / name).open('w') as log:
                subprocess.run(command, stdout=log, stderr=subprocess.STDOUT, check=True, timeout=240)
        for name in ['import.log', 'export.log']:
            log = (output / name).read_text()
            if 'SCRIPT ERROR:' in log or '\nERROR:' in log:
                raise RuntimeError(f'書き出しログを確認してください: {output / name}')
    executables = list((app / 'Contents/MacOS').iterdir())
    if len(executables) != 1:
        raise RuntimeError('アプリの実行ファイルを確認してください')
    executable = executables[0]
    # 実行ファイル・PCKの日本語名でcodesignの検証に失敗したため、内部名を揃える。
    info_path = app / 'Contents/Info.plist'
    info = plistlib.loads(info_path.read_bytes())
    original = info['CFBundleExecutable']
    executable = executable.rename(app / 'Contents/MacOS/SemiFinalObservation')
    (app / 'Contents/Resources' / (original + '.pck')).rename(app / 'Contents/Resources/SemiFinalObservation.pck')
    info['CFBundleExecutable'] = 'SemiFinalObservation'
    info['CFBundleName'] = label
    info['CFBundleDisplayName'] = label
    info_path.write_bytes(plistlib.dumps(info))
    subprocess.run(['codesign', '--force', '--deep', '--sign', '-', '--timestamp=none', str(app)], check=True)
    subprocess.run(['codesign', '--verify', '--deep', '--strict', str(app)], check=True)
    record = {'stage': 51, 'revision': revision, 'scene': 'res://observation/expansion/loading_observation.tscn',
              'app': str(app), 'binary': str(executable), 'source_root': str(REPO),
              'binary_sha256': hashlib.sha256(executable.read_bytes()).hexdigest(),
              'template_sha256': hashlib.sha256(template.read_bytes()).hexdigest(),
              'signing': 'macOS codesign ad-hoc for local testing', 'notarized': False,
              'audio': 'deferred, not connected', 'original_project_unchanged': True}
    (output / 'build.json').write_text(json.dumps(record, ensure_ascii=False, indent=2) + '\n')
    print(app, flush=True)

if __name__ == '__main__':
    main()
