{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    zig2nix.url = "github:Cloudef/zig2nix";
  };
  outputs = { zig2nix, ... }: let
    flake-utils = zig2nix.inputs.flake-utils;
  in flake-utils.lib.eachDefaultSystem (system:
      let
        env = zig2nix.outputs.zig-env.${system} { zig = zig2nix.outputs.packages.${system}.zig-0_17_1; };
        buildInputs = with env.pkgs; [
          libx11
          libxcursor
          libxi
          libxrandr
          libxkbcommon
          wayland
          alsa-lib
          libGL
        ];
      in {
        apps.default = env.app [] "zig build run -- \"$@\"";

        apps.build = env.app [] "zig build \"$@\"";

        devShells.default = env.mkShell {
          nativeBuildInputs = buildInputs;
        };
      }
    );
}
