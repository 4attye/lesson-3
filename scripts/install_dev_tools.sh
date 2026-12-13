#!/usr/bin/env bash
set -euo pipefail

LOG_FILE="install.log"
exec > >(tee -a "$LOG_FILE") 2>&1


# Перевірка Docker
if docker --version >/dev/null 2>&1; then
    echo "[OK] Docker вже встановлено: $(docker --version)"
else
    echo "[INFO] Docker не налаштовано. Встановлення через офіційний репозиторій Docker..."
    sudo apt-get update
    sudo apt-get install -y ca-certificates curl gnupg
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor --yes -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    sudo apt-get update
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    sudo usermod -aG docker "$USER" || true
    echo "[OK] Docker встановлено: $(docker --version)"
fi

# Перевірка Docker Compose V2
if docker compose version >/dev/null 2>&1; then
    echo "[OK] Docker Compose V2 доступний: $(docker compose version)"
else
    echo "[INFO] Встановлення docker-compose-plugin..."
    sudo apt-get update && sudo apt-get install -y docker-compose-plugin
    echo "[OK] Docker Compose V2 встановлено: $(docker compose version)"
fi

# Перевірка Python >= 3.13
PYTHON_BIN=""
for candidate in python3.13 python3; do
    if command -v "$candidate" >/dev/null 2>&1; then
        if "$candidate" -c "import sys; sys.exit(0 if sys.version_info >= (3, 13) else 1)" 2>/dev/null; then
            PYTHON_BIN="$candidate"
            break
        fi
    fi
done

if [ -z "$PYTHON_BIN" ]; then
    echo "[INFO] Python >= 3.13 не знайдено. Додавання PPA deadsnakes та встановлення..."
    sudo apt-get update
    sudo apt-get install -y software-properties-common
    sudo add-apt-repository -y ppa:deadsnakes/ppa
    sudo apt-get update
    sudo apt-get install -y python3.13 python3.13-venv python3.13-dev
    PYTHON_BIN="python3.13"
fi
echo "[OK] Використовується Python: $($PYTHON_BIN --version)"

# Перевірка pip
if ! "$PYTHON_BIN" -m pip --version >/dev/null 2>&1; then
    echo "[INFO] Встановлення pip для $PYTHON_BIN..."
    curl -sS https://bootstrap.pypa.io/get-pip.py -o /tmp/get-pip.py
    "$PYTHON_BIN" /tmp/get-pip.py
    rm -f /tmp/get-pip.py
fi
echo "[OK] pip версія: $("$PYTHON_BIN" -m pip --version)"

# Перевірка та встановлення ML-бібліотек
REQUIRED_PKGS=("torch" "torchvision" "PIL")
MISSING=0
for pkg in "${REQUIRED_PKGS[@]}"; do
    if ! "$PYTHON_BIN" -c "import $pkg" >/dev/null 2>&1; then
        MISSING=1
        break
    fi
done

if [ "$MISSING" -eq 1 ]; then
    echo "[INFO] Встановлення залежностей..."
    "$PYTHON_BIN" -m pip install --upgrade pip --break-system-packages 2>/dev/null || "$PYTHON_BIN" -m pip install --upgrade pip
    if [ -f "requirements.txt" ]; then
        "$PYTHON_BIN" -m pip install -r requirements.txt --break-system-packages 2>/dev/null || "$PYTHON_BIN" -m pip install -r requirements.txt
    else
        "$PYTHON_BIN" -m pip install --index-url https://download.pytorch.org/whl/cpu torch==2.7.0 torchvision==0.22.0 pillow==11.2.1 --break-system-packages
    fi
else
    echo "[OK] Усі ML-бібліотеки (torch, torchvision, pillow) вже встановлені."
fi

# Підсумкова верифікація
echo "Верифікація встановлених компонентів:"
docker --version
docker compose version
"$PYTHON_BIN" --version
"$PYTHON_BIN" -m pip --version
"$PYTHON_BIN" -c "import torch, torchvision, PIL; print(f'torch={torch.__version__}, torchvision={torchvision.__version__}, pillow={PIL.__version__}')"
echo "Перевірку завершено успішно: $(date)"