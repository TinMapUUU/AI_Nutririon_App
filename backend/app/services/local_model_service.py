from __future__ import annotations

import asyncio
import logging
from io import BytesIO
from pathlib import Path
from time import perf_counter
from typing import Any

from PIL import Image

logger = logging.getLogger("uvicorn.error")

MODEL_PATH = Path(__file__).resolve().parents[2] / "models" / "vn_food_classifier.pth"

CLASS_NAMES = [
    "banh_beo",
    "banh_bot_loc",
    "banh_can",
    "banh_canh",
    "banh_chung",
    "banh_cuon",
    "banh_duc",
    "banh_gio",
    "banh_khot",
    "banh_mi",
    "banh_pia",
    "banh_tet",
    "banh_trang_nuong",
    "banh_xeo",
    "bo_kho",
    "bun_bo_hue",
    "bun_dau_mam_tom",
    "bun_mam",
    "bun_rieu",
    "bun_thit_nuong",
    "ca_chien",
    "ca_hap",
    "ca_kho",
    "canh_bi_do",
    "canh_chua",
    "canh_cua",
    "canh_ham",
    "canh_kho_qua",
    "cao_lau",
    "chao_long",
    "com_tam",
    "ech_nuong",
    "ech_xao",
    "goi_cuon",
    "hu_tieu",
    "luon_xao",
    "mi_quang",
    "muc_chien",
    "muc_hap",
    "muc_nuong",
    "muc_xao",
    "nem_chua",
    "pho",
    "rau_cu_luoc",
    "rau_cu_xao",
    "suon_xao",
    "thit_chien",
    "thit_kho",
    "thit_roti",
    "thit_xa_xiu",
    "tom_chien",
    "tom_luoc",
    "tom_nuong",
    "xoi_xeo",
]


class LocalModelService:
    def __init__(self, model_path: str | Path = MODEL_PATH):
        self.model_path = Path(model_path)
        self.device: Any | None = None
        self.model: Any | None = None
        self.transform: Any | None = None
        self._torch: Any | None = None
        self._loaded = False
        self._load_attempted = False
        self._load_lock = asyncio.Lock()

    @property
    def is_loaded(self) -> bool:
        return self._loaded

    @property
    def is_available(self) -> bool:
        return self._loaded and self.model is not None and self.transform is not None

    async def ensure_loaded(self) -> bool:
        """Load the optional classifier once without blocking the event loop."""
        if self.is_available:
            return True

        async with self._load_lock:
            if self.is_available:
                return True
            if self._load_attempted:
                return False

            self._load_attempted = True
            started_at = perf_counter()
            logger.info("LOCAL_MODEL_WARMUP_STARTED")
            try:
                loaded = await asyncio.to_thread(self.load)
            except Exception as exc:
                logger.warning(
                    "LOCAL_MODEL_WARMUP_FAILED error_type=%s",
                    type(exc).__name__,
                )
                return False

            if loaded:
                logger.info(
                    "LOCAL_MODEL_WARMUP_SUCCEEDED duration_ms=%d",
                    int((perf_counter() - started_at) * 1000),
                )
                return True

            logger.warning(
                "LOCAL_MODEL_WARMUP_UNAVAILABLE duration_ms=%d",
                int((perf_counter() - started_at) * 1000),
            )
            return False

    def load(self) -> bool:
        if self.is_available:
            return True

        if not self.model_path.exists():
            logger.warning("Local food classifier file not found: %s", self.model_path)
            return False

        try:
            import torch
            from torchvision import models, transforms
        except ImportError as exc:
            logger.warning("Local food classifier dependencies are not installed: %s", exc)
            return False

        self._torch = torch
        self.device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
        checkpoint = self._load_checkpoint(torch)
        state_dict = self._normalize_state_dict(self._extract_state_dict(checkpoint))

        classifier_key = self._find_classifier_weight_key(state_dict)
        num_classes = int(state_dict[classifier_key].shape[0])
        if num_classes != len(CLASS_NAMES):
            raise ValueError(f"Expected {len(CLASS_NAMES)} classes, got {num_classes}")

        self.model = self._build_resnet18(models, torch, num_classes, classifier_key)
        self.model.load_state_dict(state_dict, strict=True)
        self.model.to(self.device)
        self.model.eval()
        self.transform = transforms.Compose(
            [
                transforms.Resize((224, 224)),
                transforms.ToTensor(),
                transforms.Normalize(
                    mean=[0.485, 0.456, 0.406],
                    std=[0.229, 0.224, 0.225],
                ),
            ]
        )
        self._loaded = True
        logger.info("Loaded local food classifier from %s on %s", self.model_path, self.device)
        return True

    def predict(self, image_bytes: bytes) -> dict[str, Any]:
        if not self.is_available or self._torch is None:
            raise RuntimeError("Local food classifier is not loaded")

        started_at = perf_counter()
        image = Image.open(BytesIO(image_bytes)).convert("RGB")
        input_tensor = self.transform(image).unsqueeze(0).to(self.device)

        with self._torch.no_grad():
            logits = self.model(input_tensor)
            probabilities = self._torch.softmax(logits, dim=1)[0]
            top_confidences, top_indices = self._torch.topk(probabilities, k=3)

        top3 = [
            {
                "class_index": int(index.item()),
                "class_name": CLASS_NAMES[int(index.item())],
                "confidence": float(confidence.item()),
            }
            for confidence, index in zip(top_confidences, top_indices, strict=True)
        ]

        best = top3[0]
        return {
            "class_index": best["class_index"],
            "class_name": best["class_name"],
            "confidence": best["confidence"],
            "top3": top3,
            "inference_time_ms": int((perf_counter() - started_at) * 1000),
        }

    def _load_checkpoint(self, torch: Any) -> Any:
        try:
            return torch.load(self.model_path, map_location=self.device, weights_only=True)
        except TypeError:
            return torch.load(self.model_path, map_location=self.device)

    @staticmethod
    def _extract_state_dict(checkpoint: Any) -> dict[str, Any]:
        if not isinstance(checkpoint, dict):
            raise ValueError("Checkpoint must be a state_dict or contain a state_dict")

        for key in ("state_dict", "model_state_dict", "model"):
            candidate = checkpoint.get(key)
            if isinstance(candidate, dict):
                return candidate

        if checkpoint and all(hasattr(value, "shape") for value in checkpoint.values()):
            return checkpoint

        raise ValueError("Checkpoint does not contain a valid state_dict")

    @staticmethod
    def _normalize_state_dict(state_dict: dict[str, Any]) -> dict[str, Any]:
        normalized = {}
        for key, value in state_dict.items():
            clean_key = key
            for prefix in ("module.", "model.", "net."):
                if clean_key.startswith(prefix):
                    clean_key = clean_key[len(prefix) :]
            normalized[clean_key] = value
        return normalized

    @staticmethod
    def _find_classifier_weight_key(state_dict: dict[str, Any]) -> str:
        if "fc.1.weight" in state_dict:
            return "fc.1.weight"
        if "fc.weight" in state_dict:
            return "fc.weight"

        for key in state_dict:
            if key.endswith("fc.1.weight"):
                return key
        raise ValueError("Checkpoint does not contain fc.1.weight")

    @staticmethod
    def _build_resnet18(models: Any, torch: Any, num_classes: int, classifier_key: str) -> Any:
        try:
            model = models.resnet18(weights=None)
        except TypeError:
            model = models.resnet18(pretrained=False)

        in_features = model.fc.in_features
        if classifier_key == "fc.weight":
            model.fc = torch.nn.Linear(in_features, num_classes)
        else:
            model.fc = torch.nn.Sequential(
                torch.nn.Dropout(p=0.2),
                torch.nn.Linear(in_features, num_classes),
            )
        return model
