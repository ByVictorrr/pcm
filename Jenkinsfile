// Build Intel PCM on any EL8 agent. Socket count is detected at run time.
// This job does not need 16 sockets. pcm-latency allows 64. pcm-memory allows 256.

pipeline {
    agent {
        docker {
            image 'almalinux:8'
            args '-u root'
        }
    }
    options {
        timestamps()
    }
    stages {
        stage('deps') {
            steps {
                sh '''
                    dnf install -y gcc gcc-c++ cmake make openssl-devel git python3
                    git submodule update --init --recursive
                '''
            }
        }
        stage('socket cap') {
            steps {
                sh '''
                    python3 - << "PY"
import pathlib, re, sys
bad = []
for p in pathlib.Path("src").rglob("*"):
    if p.suffix not in {".h", ".cpp", ".c"}:
        continue
    for m in re.finditer(r"(?i)max_sockets\s*=\s*(\d+)", p.read_text(errors="ignore")):
        n = int(m.group(1))
        if n < 16:
            bad.append(f"{p}: {n}")
if bad:
    print("socket cap below 16")
    print("\n".join(bad))
    sys.exit(1)
print("socket caps allow 16")
PY
                '''
            }
        }
        stage('build') {
            steps {
                sh '''
                    cmake -S . -B build \
                      -DPCM_NO_STATIC_LIBASAN=ON \
                      -DCMAKE_BUILD_TYPE=Release \
                      -DCMAKE_INSTALL_PREFIX=/usr
                    cmake --build build -j"$(nproc)"
                    rm -rf stage
                    DESTDIR="$PWD/stage" cmake --install build --prefix /usr
                    ./build/bin/pcm-iio --version
                '''
            }
        }
    }
    post {
        success {
            archiveArtifacts artifacts: 'stage/**', fingerprint: true
        }
    }
}
