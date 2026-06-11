import pulumi
import pulumi_azure_native as azure_native

# ------------------------------------
# Config
# ------------------------------------
config = pulumi.Config()
location = config.get("location") or "eastus"

# ------------------------------------
# Resource Group
# ------------------------------------
rg = azure_native.resources.ResourceGroup(
    "kml_rg_main-5a85d252cb3b4ba3",
    location=location,
)

# ------------------------------------
# Container Registry
# ------------------------------------
acr = azure_native.containerregistry.Registry(
    "onlineboutiqueacr",
    resource_group_name=rg.name,
    location=rg.location,
    sku=azure_native.containerregistry.SkuArgs(
        name="Basic",           # or "Standard" — both allowed per your spec
    ),
    admin_user_enabled=True,    # needed to push/pull images manually
)

# ------------------------------------
# Exports
# ------------------------------------
pulumi.export("acr_name",        acr.name)
pulumi.export("acr_login_server", acr.login_server)
pulumi.export("resource_group",  rg.name)