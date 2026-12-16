"""Export the categorical SB3 actor only, with input-major dense weights."""
import argparse
import json
from pathlib import Path

import torch
from stable_baselines3 import PPO

from lane_env import ROOT


def export(model, path):
    layers = [*model.policy.mlp_extractor.policy_net, model.policy.action_net]
    if [type(layer) for layer in layers] != [torch.nn.Linear, torch.nn.ReLU] * 2 + [torch.nn.Linear]:
        raise ValueError("Expected a two-hidden-layer ReLU actor")
    width = len(model.lane_schema["obs_names"])
    if [layer.out_features for layer in layers[::2]] != [64, 32, len(model.lane_schema["actions"])]:
        raise ValueError("Unexpected actor dimensions")
    if layers[0].in_features != width or model.observation_space.shape != (width,):
        raise ValueError("Unexpected observation count")
    data = {"format": 2, **model.lane_schema, "mean": [0.] * width, "std": [1.] * width,
            "layers": [{"w": layer.weight.detach().cpu().T.tolist(),
                        "b": layer.bias.detach().cpu().tolist()} for layer in layers[::2]]}
    tmp = path.with_suffix(".tmp")
    tmp.write_text(json.dumps(data, allow_nan=False, separators=(",", ":")), encoding="utf8")
    tmp.replace(path)
    return data


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("checkpoint", type=Path)
    parser.add_argument("--output", type=Path, default=ROOT / "data/bot_lane_policy.json")
    args = parser.parse_args()
    export(PPO.load(args.checkpoint, device="cpu"), args.output)
