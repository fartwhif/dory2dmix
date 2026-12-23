# Dory 2.0 (dmix) — llama.cpp with PR #32766 (shan18/nemotron-academia @ 957aeb2)
# Build happens IN the docker ecosystem (this stage); the runtime image only
# carries the binaries. Model is NOT baked in and NOT mounted — it lives on
# /mnt/data (HDD) and is copied into the container at start, so the HDD is
# never touched by the running container.
FROM nvidia/cuda:13.2.1-devel-ubuntu24.04 AS build

RUN apt-get update && apt-get install -y git cmake build-essential libcurl4-openssl-dev \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /src
RUN git clone --branch nemotron-academia https://github.com/shan18/llama.cpp.git . \
    && git checkout 957aeb2e512bf105175ef5992d61d4e1842c9755

# RTX 3050 = Ampere, compute capability 8.6. Build stubs resolve libcuda.so.1.
RUN echo "/usr/local/cuda/lib64/stubs" > /etc/ld.so.conf.d/cuda-stubs.conf && ldconfig

RUN cmake -B build \
    -DGGML_CUDA=ON \
    -DCMAKE_CUDA_ARCHITECTURES=86 \
    -DCMAKE_BUILD_TYPE=Release \
    && cmake --build build --target llama-server --parallel

FROM nvidia/cuda:13.2.1-runtime-ubuntu24.04
RUN apt-get update && apt-get install -y libgomp1 wireguard-tools iproute2 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /src/build/bin/ ./
COPY wireguard/wg0.conf.template /etc/wireguard/wg0.conf.template
COPY entrypoint.sh /app/entrypoint.sh
RUN chmod +x /app/entrypoint.sh

EXPOSE 52343

ENTRYPOINT ["/app/entrypoint.sh"]

CMD [ \
    "-m",                  "/models/Nemotron-Labs-Dory2.0-4B-2.7G-DMix-Q4_K_M.gguf", \
    "-ngl",                "999", \
    "-c",                  "32768", \
    "-np",                 "1", \
    "-fa",                 "on", \
    "--jinja", \
    "--temp",              "1.0", \
    "--top-p",             "0.95", \
    "--top-k",             "0", \
    "--min-p",             "0", \
    "--override-kv",       "dory2.num_loops=int:2", \
    "--host",              "0.0.0.0", \
    "--port",              "52343" \
]
