import subprocess
import sys
import logging
import os

logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)s %(message)s")
log = logging.getLogger(__name__)

ACR_NAME         = os.environ.get("ACR_NAME", "onlineboutiquekml")
ACR_LOGIN_SERVER = f"{ACR_NAME}.azurecr.io"
IMAGE_TAG        = os.environ.get("IMAGE_TAG", "v1")

SERVICES = [
    "frontend",
    "productcatalogservice",
    "cartservice",
    "checkoutservice",
    "recommendationservice",
    "shippingservice",
    "currencyservice",
    "paymentservice",
    "emailservice",
    "adservice",
    "loadgenerator",
]

EXTERNAL_IMAGES = [
    {"source": "redis:alpine", "target": "redis-cart"},
]

def run(cmd, step):
    log.info(f"[{step}] running: {' '.join(cmd)}")
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        log.error(f"[{step}] FAILED:\n{result.stderr}")
        sys.exit(1)
    log.info(f"[{step}] OK")

def acr_login():
    run(["az", "acr", "login", "--name", ACR_NAME], step="acr-login")

def tag_and_push_services():
    for svc in SERVICES:
        source = f"online-boutique-aks-{svc}:latest"   # ← fixed prefix
        target = f"{ACR_LOGIN_SERVER}/{svc}:{IMAGE_TAG}"
        run(["docker", "tag",  source, target], step=f"tag/{svc}")
        run(["docker", "push", target],          step=f"push/{svc}")

def tag_and_push_external():
    for img in EXTERNAL_IMAGES:
        source = img["source"]
        target = f"{ACR_LOGIN_SERVER}/{img['target']}:{IMAGE_TAG}"
        run(["docker", "tag",  source, target], step=f"tag/{img['target']}")
        run(["docker", "push", target],          step=f"push/{img['target']}")

def verify():
    run(
        ["az", "acr", "repository", "list",
         "--name", ACR_NAME, "--output", "table"],
        step="verify"
    )

if __name__ == "__main__":
    log.info(f"Starting ACR push → {ACR_LOGIN_SERVER} tag={IMAGE_TAG}")
    acr_login()
    tag_and_push_services()
    tag_and_push_external()
    verify()
    log.info("All images pushed successfully")