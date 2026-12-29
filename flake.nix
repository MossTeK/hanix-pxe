{
  description = "PXE and TFTP service as a scheduler-managed HaNix application";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.11";

  outputs = { self, nixpkgs, ... }:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs { inherit system; };
      package = pkgs.writeShellApplication {
        name = "hanix-pxe";
        runtimeInputs = [ pkgs.python3 ];
        text = ''exec python3 ${./server.py} "$@"'';
      };
      iconPackage = pkgs.runCommand "hanix-pxe-icon" { } ''
        install -Dm444 ${./assets/hanix-app.svg} "$out/share/hanix/icon.svg"
      '';
      lightIconPackage = pkgs.runCommand "hanix-pxe-light-icon" { } ''
        install -Dm444 ${./assets/hanix-app-light.svg} "$out/share/hanix/icon.svg"
      '';
    in {
      packages.${system} = { default = package; hanixIcon = iconPackage; hanixIconLight = lightIconPackage; };
      nixosModules.default = ./module.nix;
      hanixApps.pxe = {
        title = "PXE Boot Server";
        description = "Network boot services for HaNix nodes.";
        icon = "/assets/apps/pxe.svg";
        lightIcon = "/assets/apps/light/pxe.svg";
        iconAsset = iconPackage;
        lightIconAsset = lightIconPackage;
        sourceRevision = if self ? rev then self.rev else if self ? dirtyRev then self.dirtyRev else "uncommitted";
        schemaVersion = 1;
        appId = "hanix.pxe";
        instanceId = "pxe";
        version = "0.1.0";
        systems = [ system ];
        capabilities = { web = true; sso = false; storage = false; vip = false; };
        module = self.nixosModules.default;
        inherit package;
        units = [ "hanix-pxe.service" "dnsmasq.service" ];
        mainUnit = "hanix-pxe.service";
        port = 8081;
        readiness = "http";
        readinessPath = "/health";
        startupTimeout = 30;
        shutdownTimeout = 15;
        resources = { cpuShares = 50; memoryBytes = 67108864; };
        dependencies = [ ];
        storage = [ ];
      };
      checks.${system}.application = pkgs.runCommand "hanix-pxe-application" {
        nativeBuildInputs = [ pkgs.python3 ];
      } ''
        python3 -m py_compile ${./server.py}
        test -e ${./module.nix}
        test -x ${package}/bin/hanix-pxe
        test -s ${iconPackage}/share/hanix/icon.svg
        test -s ${lightIconPackage}/share/hanix/icon.svg
        test -e ${pkgs.ipxe}/ipxe.efi
        test -e ${pkgs.ipxe}/undionly.kpxe
        touch $out
      '';
    };
}
