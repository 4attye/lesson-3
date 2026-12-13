from pathlib import Path
import torch
from torchvision.models import mobilenet_v2, MobileNet_V2_Weights


def main() -> None:
    model_dir = Path("model")
    model_dir.mkdir(parents=True, exist_ok=True)
    output_path = model_dir / "model.pt"

    weights = MobileNet_V2_Weights.DEFAULT
    model = mobilenet_v2(weights=weights)
    model.eval()

    dummy_input = torch.randn(1, 3, 224, 224)

    with torch.no_grad():
        traced_model = torch.jit.trace(model, dummy_input)

    traced_model.save(str(output_path))
    print(f"Модель успішно експортовано у {output_path}")


if __name__ == "__main__":
    main()