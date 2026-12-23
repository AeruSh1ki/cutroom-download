#!/bin/sh
set -eu
cat assets/windows.part-* > public/Cutroom-Windows.zip
sha256sum -c checksum.txt
