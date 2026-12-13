import sys
from pathlib import Path
import torch
from PIL import Image
from torchvision.models import MobileNet_V2_Weights


def run_inference(image_path: str, model_path: str = "model/model.pt") -> None:
    img_file = Path(image_path)
    if not img_file.is_file():
        raise FileNotFoundError(f"Зображення не знайдено: {img_file}")

    device = torch.device("cpu")
    model = torch.jit.load(model_path, map_location=device)
    model.eval()

    weights = MobileNet_V2_Weights.DEFAULT
    preprocess = weights.transforms()
    categories = weights.meta["categories"]

    with Image.open(img_file) as img:
        input_tensor = preprocess(img.convert("RGB")).unsqueeze(0).to(device)

    with torch.inference_mode():
        logits = model(input_tensor)
        probabilities = torch.nn.functional.softmax(logits[0], dim=0)

    top3_prob, top3_catid = torch.topk(probabilities, 3)

    print(f"Результати для '{img_file.name}':")
    for i in range(3):
        class_id = int(top3_catid[i].item())
        confidence = float(top3_prob[i].item())
        print(f"  {i + 1}. class_id={class_id} ({categories[class_id]}) — confidence={confidence:.4f}")


if __name__ == "__main__":
    if len(sys.argv) < 2:
        print("Використання: python app/inference.py <шлях_до_зображення>")
        sys.exit(1)

    run_inference(sys.argv[1])