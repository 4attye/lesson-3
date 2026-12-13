# Containerized PyTorch (TorchScript) Image Classification

Навчальний проєкт із пакування моделі класифікації зображень (`MobileNetV2`, експортованої у формат TorchScript) у два варіанти Docker-контейнерів: стандартний (`fat`) та оптимізований multi-stage (`slim`).

## Вимоги
- Ubuntu 22.04 / 24.04 (або інший Linux-дистрибутив)
- Docker Engine та Docker Compose V2 (`docker compose`)
- Python 3.13+ (`torch`, `torchvision`, `pillow`)

## Джерело тестового зображення
Файл `example.jpg` завантажено з офіційного репозиторію прикладів PyTorch Hub:
`https://raw.githubusercontent.com/pytorch/hub/master/images/dog.jpg`

## Швидкий старт

### 1. Підготовка середовища
```bash
chmod +x scripts/install_dev_tools.sh
./scripts/install_dev_tools.sh
```
Результати перевірки та встановлення записуються у install.log.


### 2. Експорт моделі у TorchScript
```
python3.13 export_model.py
```
Створює файл model/model.pt.


### 3. Локальний запуск inference
```
python3.13 app/inference.py example.jpg
```

### 4. Збірка Docker-образів
```
docker build -f Dockerfile.fat -t ml-infer-fat:1.0 .
docker build -f Dockerfile.slim -t ml-infer-slim:1.0 .
```

### 5. Запуск inference у контейнерах
```
docker run --rm -v "$(pwd)/example.jpg:/app/input.jpg:ro" ml-infer-fat:1.0 /app/input.jpg
docker run --rm -v "$(pwd)/example.jpg:/app/input.jpg:ro" ml-infer-slim:1.0 /app/input.jpg
```

### Приклад виводу
```
Результати inference для 'input.jpg':
  1. class_id=258 (Samoyed) — confidence=0.3091
  2. class_id=259 (Pomeranian) — confidence=0.0510
  3. class_id=261 (keeshond) — confidence=0.0159
```

### Різниця між fat та slim образами
```
Dockerfile.fat: базується на повному образі python:3.13 (~1 ГБ базового шару), встановлює компілятори (build-essential), утиліти (git, vim, curl) та зберігає кеш pip.

Dockerfile.slim: використовує multi-stage збірку на базі python:3.13-slim. На етапі builder встановлюються Python-залежності в окрему директорію `/install` (`--prefix=/install`) без кешу (--no-cache-dir), а у runtime-етап копіюються лише скомпільовані залежності, код app/ та модель model/model.pt.
```
