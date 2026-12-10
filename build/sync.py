#!/usr/bin/env python3
"""Fetch the AOSP 1.0 tree (FroyoComb reconstruction) without the `repo` tool.

Every project is pinned to an exact commit in FroyoComb's android-1.0.xml, so
each one is a shallow `git fetch <sha>`. Also fetches the arm-eabi-4.4.0
toolchain from donut (needed by vendor_mlx's bionic-armv7-tls patch) and the
MLX vendor tree.

usage: sync.py SRC_DIR [-j N]
"""
import argparse, os, re, shutil, subprocess, sys, tarfile, io, urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor

MANIFEST = ('https://raw.githubusercontent.com/froyocomb/android/'
            'i-cant-believe-its-not-android/android-1.0.xml')
TOOLCHAIN = ('https://android.googlesource.com/platform/prebuilt/+archive/'
             'refs/heads/donut-release/linux-x86/toolchain/arm-eabi-4.4.0.tar.gz')
MLX = 'https://github.com/MLXProjects/android_vendor_mlx'
MLX_REV = '1.0'
SKIP = {'kernel'}          # 2.6.25 kernel source: not needed, we use the stock kernel

def run(cmd, cwd=None):
    for attempt in range(4):
        r = subprocess.run(cmd, cwd=cwd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        if r.returncode == 0:
            return
        err = r.stdout.decode(errors='replace')
    raise RuntimeError('%s failed in %s:\n%s' % (' '.join(cmd), cwd, err))

def fetch(src, remotes, default, p):
    path = p.get('path', p.get('name'))
    dest = os.path.join(src, path)
    rev = p.get('revision', default.get('revision'))
    remote = remotes[p.get('remote', default.get('remote'))]
    url = remote.rstrip('/') + '/' + p.get('name')
    if os.path.isdir(os.path.join(dest, '.git')):
        return 'have  ' + path
    os.makedirs(dest, exist_ok=True)
    run(['git', 'init', '-q'], dest)
    if re.fullmatch(r'[0-9a-f]{40}', rev):
        run(['git', 'fetch', '-q', '--depth=1', url, rev], dest)
    else:
        run(['git', 'fetch', '-q', '--depth=1', url, 'refs/heads/%s' % rev], dest)
    run(['git', '-c', 'advice.detachedHead=false', 'checkout', '-q', 'FETCH_HEAD'], dest)
    for c in p.findall('copyfile'):
        shutil.copyfile(os.path.join(dest, c.get('src')), os.path.join(src, c.get('dest')))
    return 'fetch ' + path

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('src')
    ap.add_argument('-j', type=int, default=6)
    a = ap.parse_args()
    os.makedirs(a.src, exist_ok=True)

    xml = urllib.request.urlopen(MANIFEST).read()
    open(os.path.join(a.src, 'android-1.0.xml'), 'wb').write(xml)
    root = ET.fromstring(xml)
    remotes = {r.get('name'): r.get('fetch') for r in root.findall('remote')}
    default = root.find('default').attrib
    projects, seen = [], set()
    for p in root.findall('project'):
        path = p.get('path', p.get('name'))
        if path in SKIP or path in seen:
            continue
        seen.add(path); projects.append(p)
    print('%d projects' % len(projects), flush=True)

    with ThreadPoolExecutor(a.j) as ex:
        for msg in ex.map(lambda p: fetch(a.src, remotes, default, p), projects):
            print(msg, flush=True)

    tc = os.path.join(a.src, 'prebuilt/linux-x86/toolchain/arm-eabi-4.4.0')
    if not os.path.isdir(os.path.join(tc, 'bin')):
        print('fetch arm-eabi-4.4.0 toolchain', flush=True)
        os.makedirs(tc, exist_ok=True)
        data = urllib.request.urlopen(TOOLCHAIN).read()
        with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz') as t:
            t.extractall(tc)

    mlx = os.path.join(a.src, '.mlx')
    if not os.path.isdir(mlx):
        run(['git', 'clone', '-q', '--depth=1', '-b', MLX_REV, MLX, mlx])
    print('sync done', flush=True)

if __name__ == '__main__':
    main()
