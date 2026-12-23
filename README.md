# dory2dmix

NVIDIA Nemotron-Labs **Dory 2.0 4B (2.7 GB, Q4_K_M "dmix")** served by
llama.cpp in a Docker container, with a WireGuard tunnel into the mesh.

The llama.cpp build is the **Dory 2.0 support PR** —
[ggml-org/llama.cpp#32766](https://github.com/ggml-org/llama.cpp/pull/32766)
(branch `nemotron-academia`, commit `957aeb2e`) — compiled with CUDA in a
multi-stage Docker build. The model itself is never baked into the image and
never mounted at runtime: it is copied once from the HDD at container start,
so the running server never touches the disk.

## Why this setup is great for 6 GB CUDA GPUs

The whole model is 2.7 GB and runs fully offloaded (`-ngl 999`) with a 32k
context, so a **6 GB card** (a plain RTX 3050 with 6 GB VRAM) has plenty of headroom for
the KV cache and CUDA overhead — no quantization-down, no context starvation,
no CPU fallback. This is the cheapest way to run Dory 2.0 on 6 GB VRAM.

Note: the **dmix** variant is a derivative of the upstream Nemotron-Dory
weights — good, but not as good as the upstream weights themselves. See the
video below for details.

Measured on a 6 GB RTX 3050: **~30 tokens/s decode**.

## Run

```sh
cp .env.example .env   # fill in the WireGuard + API key values
docker compose up -d --build
```

The server listens on port 52343 with the baked-in args:

```
llama-server -m Nemotron-Labs-Dory2.0-4B-2.7G-DMix-Q4_K_M.gguf -ngl 999 -c 32768 -np 1 -fa on \
  --jinja --temp 1.0 --top-p 0.95 --top-k 0 --min-p 0 --override-kv "dory2.num_loops=int:2"
```

## Model

`Nemotron-Labs-Dory2.0-4B-2.7G-DMix-Q4_K_M.gguf` — see the
[model card](https://huggingface.co/nvidia/Nemotron-Labs-Dory2.0-4B) and the
walkthrough video: https://www.youtube.com/watch?v=GrhK1VCOiGE

## Notes

- Dory 2.0 is a reasoning/looped hybrid model; short `max_tokens` can land
  entirely in `reasoning_content`.
- The WireGuard peer address and VPS endpoint live in `.env` (gitignored).
