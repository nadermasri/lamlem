"""Makes the face model file that people add to Lamlem. Not part of the build.

    python3.13 -m venv venv
    venv/bin/pip install torch==2.7.0 torchvision==0.22.0 coremltools==9.0 onnx==1.24.0 onnx2torch==1.5.15 numpy==2.5.5
    curl -LO https://huggingface.co/fal/AuraFace-v1/resolve/main/glintr100.onnx
    venv/bin/python scripts/face-model.py glintr100.onnx Faces.mlpackage

Then put Faces.mlpackage, the Apache 2.0 license and a notice in one folder and pack it:

    aa archive -d folder -o Lamlem-face-model-1.aar -a lzfse

FaceModel.swift holds the checksum of the result, so a new file needs a new checksum there.
"""
import hashlib
import sys

import coremltools as ct
import coremltools.optimize.coreml as cto
import numpy as np
import onnx
import torch
from onnx2torch import convert

SOURCE_SHA256 = "a7933ea5330113b01c9b60351d8f4c33003f145d8470ac5f0e52ee2effe25c60"

source, target = sys.argv[1:]
with open(source, "rb") as file:
    if hashlib.sha256(file.read()).hexdigest() != SOURCE_SHA256:
        sys.exit("This is not the AuraFace v1 file the app was tested with.")

network = convert(onnx.load(source)).eval()
traced = torch.jit.trace(network, torch.zeros(1, 3, 112, 112), check_trace=False)
model = ct.convert(
    traced,
    inputs=[ct.TensorType(name="face", shape=(1, 3, 112, 112), dtype=np.float32)],
    outputs=[ct.TensorType(name="embedding", dtype=np.float32)],
    minimum_deployment_target=ct.target.macOS14,
    compute_precision=ct.precision.FLOAT16,
    convert_to="mlprogram",
)
weights = cto.OpLinearQuantizerConfig(mode="linear_symmetric", granularity="per_channel")
model = cto.linear_quantize_weights(model, cto.OptimizationConfig(global_config=weights))
model.author = "fal (AuraFace v1), converted for Lamlem"
model.license = "Apache License 2.0"
model.save(target)
