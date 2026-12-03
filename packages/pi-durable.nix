{pkgs, ...}: {
  #? `pi-durable` is not a Pi extension or skill. It is the
  #? `@earendil-works/pi-durable` TypeScript library for embedding Pi's
  #? agent loop in your own application. This output builds a small CLI
  #? scaffold you can extend; it does not change the behavior of the
  #? `pi` coding agent.
  pi-durable = pkgs.buildNpmPackage {
    pname = "pi-durable-app";
    version = "0.1.0";
    src = ../applications/pi-durable;
    npmDepsHash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
    nativeBuildInputs = with pkgs; [nodejs_22];
    installPhase = ''
      mkdir -p "$out/bin"
      cp -r dist "$out/"
      cat > "$out/bin/pi-durable-app" <<'EOF'
      #!/usr/bin/env node
      import("$out/dist/index.js").then((m) => m.main(process.argv.slice(2)));
      EOF
      chmod +x "$out/bin/pi-durable-app"
    '';
  };
}
