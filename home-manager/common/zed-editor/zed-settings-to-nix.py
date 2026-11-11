import json


def to_nix(v, ind=0):
    sp = "  " * ind
    if isinstance(v, dict):
        if not v:
            return "{ }"
        items = []
        for k, x in v.items():
            key = (
                k if (k.replace("_", "").isalnum() and not k[0].isdigit()) else f'"{k}"'
            )
            items.append(f"{sp}  {key} = {to_nix(x, ind + 1)};")
        return "{\n" + "\n".join(items) + f"\n{sp}}}"
    if isinstance(v, list):
        return "[ ]" if not v else f"[ {', '.join(to_nix(x) for x in v)} ]"
    if v is True:
        return "true"
    if v is False:
        return "false"
    if v is None:
        return "null"
    if isinstance(v, str):
        return json.dumps(v)
    return str(v)


print(to_nix(json.load(open("/home/zachary/.config/zed/settings.json"))))
