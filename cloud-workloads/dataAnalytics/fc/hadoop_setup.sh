#!/usr/bin/env bash

set -euo pipefail

# install java
apt-get install -y openjdk-11-jdk

# ===== Config (mirrors your Dockerfile) =====
HADOOP_VERSION="${HADOOP_VERSION:-2.10.2}"
HADOOP_HOME="/opt/hadoop-${HADOOP_VERSION}"
HADOOP_CONF_DIR="${HADOOP_HOME}/etc/hadoop"
HADOOP_LOG_DIR="${HADOOP_HOME}/logs"
HADOOP_YARN_HOME="${HADOOP_HOME}"

# Use sudo if not running as root
SUDO=''
if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO='sudo'
  else
    echo "Please run as root or install sudo." >&2
    exit 1
  fi
fi

echo "==> Installing dependencies (curl rsync ssh python3)..."
$SUDO apt-get update -y
DEBIAN_FRONTEND=noninteractive $SUDO apt-get install -y --no-install-recommends \
  curl rsync ssh python3
$SUDO rm -rf /var/lib/apt/lists/*

# ===== Install Hadoop =====
URL="https://downloads.apache.org/hadoop/common/hadoop-${HADOOP_VERSION}/hadoop-${HADOOP_VERSION}.tar.gz"
if [ ! -d "${HADOOP_HOME}" ]; then
  echo "==> Downloading and extracting Hadoop ${HADOOP_VERSION} to /opt..."
  curl -fsSL "${URL}" | $SUDO tar -xzC /opt
else
  echo "==> Hadoop ${HADOOP_VERSION} already present at ${HADOOP_HOME}; skipping download."
fi

# Ensure log dir exists
$SUDO mkdir -p "${HADOOP_LOG_DIR}"
# Give current user write permission to logs (optional, helps local dev)
if command -v id >/dev/null 2>&1; then
  $SUDO chown -R "$(id -u):$(id -g)" "${HADOOP_LOG_DIR}" || true
fi

# ===== Configure JAVA_HOME (like your Dockerfile) =====
if command -v javac >/dev/null 2>&1; then
  JAVA_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"
  echo "==> Detected JAVA_HOME: ${JAVA_HOME}"

  # Mirror Dockerfile intent: write JAVA_HOME to shell config
  # (Dockerfile used '>' which overwrote ~/.bashrc; here we *append* to avoid clobbering your config)
  if ! grep -q '^export JAVA_HOME=' "${HOME}/.bashrc" 2>/dev/null; then
    echo "export JAVA_HOME=${JAVA_HOME}" >> "${HOME}/.bashrc"
  else
    sed -i "s|^export JAVA_HOME=.*|export JAVA_HOME=${JAVA_HOME}|" "${HOME}/.bashrc" || true
  fi

  # Update Hadoop's hadoop-env.sh
  $SUDO sed -i "s|^[#[:space:]]*export JAVA_HOME.*|export JAVA_HOME=${JAVA_HOME}|" \
    "${HADOOP_CONF_DIR}/hadoop-env.sh"
else
  cat >&2 <<'EOF'
WARNING: 'javac' not found. A JDK is required for Hadoop.
Install one and re-run the JAVA_HOME configuration step, e.g.:
  sudo apt-get update && sudo apt-get install -y default-jdk
Then run this script again (or manually set JAVA_HOME in ~/.bashrc and hadoop-env.sh).
EOF
fi
# ===== Set Hadoop environment variables (runtime + persistence) =====
export HADOOP_VERSION HADOOP_HOME HADOOP_CONF_DIR HADOOP_LOG_DIR HADOOP_YARN_HOME

PROFILE_SNIPPET="# Hadoop environment
export HADOOP_VERSION=${HADOOP_VERSION}
export HADOOP_HOME=${HADOOP_HOME}
export HADOOP_CONF_DIR=${HADOOP_CONF_DIR}
export HADOOP_LOG_DIR=${HADOOP_LOG_DIR}
export HADOOP_YARN_HOME=${HADOOP_YARN_HOME}
"

# Persist for all users if possible; otherwise append to current user's .bashrc
if [ -d /etc/profile.d ] && $SUDO test -w /etc/profile.d 2>/dev/null; then
  echo "==> Persisting Hadoop env to /etc/profile.d/hadoop.sh ..."
  printf "%s" "${PROFILE_SNIPPET}" | $SUDO tee /etc/profile.d/hadoop.sh >/dev/null
else
  echo "==> Appending Hadoop env to ${HOME}/.bashrc ..."
  {
    echo
    printf "%s" "${PROFILE_SNIPPET}"
  } >> "${HOME}/.bashrc"
fi

echo "==> Hadoop ${HADOOP_VERSION} installation/configuration complete."
echo "    Open a new shell or 'source ~/.bashrc' to get the environment variables."
