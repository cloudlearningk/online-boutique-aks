#!/usr/bin/env python3
import subprocess
import sys
import os

# cartservice builds from src/cartservice/src (has its own Dockerfile there)
SERVICES = [
    ("frontend",               "src/frontend",               None),
    ("productcatalogservice",  "src/productcatalogservice",  None),
    ("cartservice",            "src/cartservice/src",        None),
    ("currencyservice",        "src/currencyservice",        None),
    ("paymentservice",         "src/paymentservice",         None),
    ("shippingservice",        "src/shippingservice",        None),
    ("emailservice",           "src/emailservice",           None),
    ("checkoutservice",        "src/checkoutservice",        None),
    ("recommendationservice",  "src/recommendationservice",  None),
    ("adservice",              "src/adservice",              None),
    ("loadgenerator",          "src/loadgenerator",          None),
]


def run(cmd: list[str]) -> bool:
    print(f"\n  $ {' '.join(cmd)}")
    result = subprocess.run(cmd)
    return result.returncode == 0


def main():
    print("=" * 55)
    print("  Online Boutique — ACR Build & Push")
    print("=" * 55)

    acr_name = input("\nEnter your ACR name (without .azurecr.io): ").strip()
    if not acr_name:
        print("ERROR: ACR name cannot be empty.")
        sys.exit(1)

    tag = input("Image tag to use [default: v1]: ").strip() or "v1"
    registry = f"{acr_name}.azurecr.io"
    repo_root = os.path.dirname(os.path.abspath(__file__))

    # Login via Docker so `docker push` is authenticated
    print(f"\nLogging in to {registry} ...")
    if not run(["az", "acr", "login", "--name", acr_name]):
        print("ERROR: ACR login failed. Run 'az login' and try again.")
        sys.exit(1)

    failed = []

    for service, context, platform in SERVICES:
        context_path = os.path.join(repo_root, context)
        if not os.path.isdir(context_path):
            print(f"\nWARNING: skipping {service} — path not found: {context_path}")
            continue

        full_image = f"{registry}/{service}:{tag}"

        print(f"\n{'─'*55}")
        print(f"  [{SERVICES.index((service, context, platform)) + 1}/{len(SERVICES)}] {service}")
        print(f"  image : {full_image}")
        print(f"{'─'*55}")

        # Build
        build_cmd = ["docker", "build", "--platform", "linux/amd64", "-t", full_image, context_path]
        if not run(build_cmd):
            print(f"  ✗ BUILD failed for {service}")
            failed.append(service)
            continue

        # Push
        if not run(["docker", "push", full_image]):
            print(f"  ✗ PUSH failed for {service}")
            failed.append(service)
            continue

        print(f"  ✓ {service} pushed successfully")

    print(f"\n{'='*55}")
    total = len([s for s, c, _ in SERVICES if os.path.isdir(os.path.join(repo_root, c))])
    if not failed:
        print(f"  All {total} images pushed to {registry}")
        print(f"\n  To update kustomization.yaml with new ACR name:")
        print(f"    sed -i '' 's|onlineboutiquekml.azurecr.io|{registry}|g' k8/kustomization.yaml")
        print(f"\n  To deploy:")
        print(f"    kubectl apply -k k8/")
    else:
        print(f"  {total - len(failed)}/{total} succeeded.")
        print(f"  Failed: {', '.join(failed)}")
        sys.exit(1)
    print("=" * 55)


if __name__ == "__main__":
    main()
