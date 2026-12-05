set -e
cd "$(dirname "$(readlink -f "$0")")"

if [ "$(id -u)" -ne 0 ]; then
    exec sudo "$0" "$@"
fi

set +e
[ -f /etc/profile.d/pynq_venv.sh ] && source /etc/profile.d/pynq_venv.sh
[ -f /etc/profile.d/xrt_setup.sh ] && source /etc/profile.d/xrt_setup.sh
set -e

PY_BIN="/usr/local/share/pynq-venv/bin/python3"
if [ ! -x "$PY_BIN" ]; then
    PY_BIN="$(command -v python3)"
fi

mkdir -p datasets results

if [ ! -x ./neural_spike_os ] || { [ -f sw/main.c ] && [ sw/main.c -nt ./neural_spike_os ]; }; then
    echo "[BUILD] Compiling neural_spike_os with gcc..."
    make -C sw
    cp sw/neural_spike_os ./neural_spike_os
fi

ARGS=(neural_spike_hdmi.bit --os)
if [ $# -ge 1 ]; then
    if [ "$1" = "builtin" ] || [ "$1" = "--builtin" ]; then
        ARGS+=(--source builtin)
    elif [ -f "$1" ]; then
        ARGS+=(--dataset "$1")
    elif [ -f "datasets/$1" ]; then
        ARGS+=(--dataset "datasets/$1")
    else
        ARGS+=("$@")
    fi
fi

echo "=================================================================="
echo " Launching NeuralSpike Lite-OS on ZCU104 HDMI TX (1280x720@60Hz)"
echo " Workdir  : $(pwd)"
echo " Datasets : $(ls -1 datasets 2>/dev/null | wc -l) files in ./datasets/"
echo " Results  : auto-saved in ./results/ (accessible via ls / scp)"
echo "=================================================================="

trap 'if [ -n "$SUDO_UID" ]; then chown -R "$SUDO_UID:$SUDO_GID" results 2>/dev/null || true; fi' EXIT
"$PY_BIN" pynq_run.py "${ARGS[@]}"
