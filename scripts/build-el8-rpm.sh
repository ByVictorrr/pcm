#!/bin/bash
# Build an EL8 RPM whose install prefix matches the path compiled into pcm-iio.
# CMAKE_INSTALL_PREFIX must be /usr at configure time. Overriding it only at
# install time leaves the binary looking in /usr/local/share/pcm.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
build=${root}/build
stage=${root}/stage
out=${root}/out
prefix=/usr
jobs=$(nproc)
if [ "$jobs" -gt 32 ]; then jobs=32; fi
ver=$(date +%Y%m%d)
rel=1.g$(git -C "$root" rev-parse --short=12 HEAD)

cmake -S "$root" -B "$build" \
  -DPCM_NO_STATIC_LIBASAN=ON \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX="$prefix"
cmake --build "$build" -j"$jobs"

rm -rf "$stage"
DESTDIR="$stage" cmake --install "$build" --prefix "$prefix"
rm -rf \
  "$stage/usr/include" \
  "$stage/usr/lib64/libgtest"* \
  "$stage/usr/lib64/libgmock"* \
  "$stage/usr/lib64/cmake/GTest" \
  "$stage/usr/lib64/pkgconfig/gtest"* \
  "$stage/usr/lib64/pkgconfig/gmock"*

test -x "$stage/usr/sbin/pcm-iio"
test -f "$stage/usr/share/pcm/opCode-6-143.txt"
if strings "$stage/usr/sbin/pcm-iio" | grep -F '/usr/local/share/pcm' >/dev/null; then
  echo "pcm-iio still looks in /usr/local/share/pcm" >&2
  exit 1
fi

top=${root}/rpmbuild
rm -rf "$top"
mkdir -p "$top"/{BUILD,RPMS,SOURCES,SPECS,SRPMS}
spec=$top/SPECS/pcm.spec
cat > "$spec" << EOF
Name:           pcm
Version:        ${ver}
Release:        ${rel}%{?dist}
Summary:        Intel Performance Counter Monitor
License:        BSD-3-Clause
BuildArch:      x86_64

%description
Intel PCM EL8 package. pcm-iio is configured with CMAKE_INSTALL_PREFIX=/usr
so the installed binary loads event files from /usr/share/pcm.

%install
rm -rf %{buildroot}
mkdir -p %{buildroot}
cp -a ${stage}/usr %{buildroot}/

%files
EOF
(cd "$stage" && find usr -type f -o -type l | sed 's|^|/|' | sort) >> "$spec"

rpmbuild --define "_topdir $top" -bb "$spec"
mkdir -p "$out"
cp -a "$top"/RPMS/*/*.rpm "$out"/
ls -l "$out"
rpm -qpl "$out"/*.rpm | grep -F '/usr/share/pcm/opCode-6-143.txt'
rpm -qpl "$out"/*.rpm | grep -F '/usr/sbin/pcm-iio'
