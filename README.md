# OpenCode Rune for Nix

Packages the [OpenCode Rune desktop client](https://github.com/anomalyco/opencode/tree/dev/packages/desktop)
from upstream's prebuilt Linux `dev` DEBs for `x86_64-linux` and `aarch64-linux`.
The package installs `opencode-rune`, its desktop entry, URL handler and icons.
Rune's bundled CLI stays private to the app, so a separate `opencode` command
can coexist with it.

## Run or install

From this checkout, with Nix flakes enabled:

```sh
nix run .
nix build .
nix profile install .
```

`nix build .` creates `result/bin/opencode-rune`. Installing the package also
makes the launcher available to desktop environments that read your profile's
`share/applications` directory.

## NixOS and Home Manager

Add this checkout as an input to your configuration flake, adjusting the path:

```nix
inputs.opencode-rune = {
  url = "path:/absolute/path/to/opencode-rune.nix";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

With `inputs` in scope, use the package directly in a Home Manager module:

```nix
home.packages = [
  inputs.opencode-rune.packages.${pkgs.stdenv.hostPlatform.system}.default
];
```

Or use the overlay in a NixOS module:

```nix
nixpkgs.overlays = [ inputs.opencode-rune.overlays.default ];
environment.systemPackages = [ pkgs.opencode-rune ];
```

`package.nix` can also be used directly with `pkgs.callPackage ./package.nix { }`.
Keep `release.json` next to it.

## Graphics and optional engines

Rune needs a graphics driver. On hosts without a NixOS Vulkan driver directory
or explicit Vulkan driver settings, the launcher adds Nixpkgs' Mesa drivers.
If your system already provides working Vulkan drivers, you can omit this extra
dependency with `pkgs.opencode-rune.override { withMesaFallback = false; }`.

Upstream downloads the optional browser and Office preview engines on demand.
These separate executables are outside the Nix package and may need additional
runtime support on NixOS.

## Update and verify

Run the updater from the checkout root. Nix supplies the tools for `update.sh`,
which resolves the latest dev build and records the version and SHA-256 hashes
of both versioned DEBs in `release.json`. The Nixpkgs pin lives in `flake.lock`.

```sh
nix run .#update
nix flake check
nix run . -- --version
```

The native build validates the desktop entry and checks the versions of Rune
and its bundled CLI. To exercise rendering without connecting to a live server:

```sh
nix run . -- --server http://127.0.0.1:9 --scene no-server --snap /tmp/opencode-rune.png
```
