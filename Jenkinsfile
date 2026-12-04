// Build Intel PCM on any EL8 agent and package a working RPM.
// Socket count is detected at run time. This job does not need 16 sockets.
// pcm-latency allows 64. pcm-memory allows 256.
// CMAKE_INSTALL_PREFIX must be /usr at configure time so pcm-iio finds
// /usr/share/pcm/opCode-*.txt after the RPM is installed.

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
                    dnf install -y gcc gcc-c++ cmake make openssl-devel git python3 rpm-build binutils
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
        stage('rpm') {
            steps {
                sh './scripts/build-el8-rpm.sh'
            }
        }
    }
    post {
        success {
            archiveArtifacts artifacts: 'out/*.rpm', fingerprint: true
        }
    }
}
