# Pi AI (piia)

Pi coding agent distribution: one flake that wraps upstream Pi with a
declarative harness, a curated skills catalog, and (in progress) mobile remote
access. Built to be consumed two ways: `nix run` on a plain-Nix host, or as an
input of a system flake.

Upstream Pi comes from its own flake
(`github:earendil-works/pi/stable`); this repo never rebuilds it. Architecture
is inspired by [nixpi](https://github.com/mateusdcc/nixpi); the module code
follows the dotDots `lix` conventions.

## Status

- Pi package wrapper with dotenv credentials, PATH environment, and startup
  provider/model flags.
- Skills catalog: local skills from `skills/` plus pinned OpenAI curated
  skills (`gh-fix-ci`, `gh-address-comments`).
- Home Manager module wiring settings, models, extensions, skills, and
  AGENTS.md into `~/.pi/agent`.
- Mobile remote via the `remote-pi` package: declared in settings.json with a
  pinned version, optional relay override through `REMOTE_PI_RELAY`.
- Next: the dotDots migration.

## Quickstart

```bash
nix run github:craole-cc/piia -- --version
```

## Use in a system flake

The flake exposes `homeModules`, `nixosModules`, and `darwinModules`, each
with a `default` and a `pi` alias. Modules are self-contained: no special
arguments are required from the consumer.

```nix
{
  inputs.pi.url = "github:craole-cc/piia";

  outputs = { home-manager, pi, ... }: {
    homeConfigurations.me = home-manager.lib.homeManagerConfiguration {
      modules = [
        pi.homeModules.default
        {
          programs.pi = {
            enable = true;
            defaults = {
              provider = "anthropic";
              model = "claude-sonnet-4-5";
            };
            remote = {
              enable = true;
              # Point at your own relay instead of the community one.
              # relayUrl = "https://relay.example.com";
            };
          };
        }
      ];
    };
  };
}
```

On NixOS, `imports = [ pi.nixosModules.default ];` ships the wrapped package
in `environment.systemPackages`. The agent-directory wiring (settings, skills,
extensions) belongs to the Home Manager module, so run Home Manager wherever
you want those files.

`overlays.default` re-exports upstream Pi's overlay, so `pkgs.pi` is the
unwrapped agent this distribution wraps.

## Remote on a headless box

`remote.enable` declares the package and Pi installs it on first launch. To
drive your phone from an always-on machine:

1. Enable `remote`, then launch Pi once and run `/remote-pi` to pair (the QR
   appears in the terminal; scan it with the mobile app).
2. On a headless host, allow the user service to outlive login:
   `loginctl enable-linger $USER`.
3. Let the extension install its own daemon: `/remote-pi install` writes the
   `remote-pi-supervisord` user unit. Upstream owns that unit, including its
   resolved paths, so the flake does not template it.

Set `remote.relayUrl` to your own relay first if you would rather not use the
community one.

## Inspect Skills In The REPL

From the repository root, run `nix repl`, then load the flake and inspect its
catalogue (replace the system if needed):

```nix
:lf .
lib.x86_64-linux.skills.names
lib.x86_64-linux.skills.contents.nix-style
```

Reading a skill may build its directory or fetch the pinned curated source.

## Options

All under `programs.pi`:

| Option | Purpose |
|---|---|
| `enable` | Turn the distribution on for this host |
| `package` | Upstream Pi package to wrap; defaults to the `stable` input |
| `defaults.{provider,model,thinkingLevel}` | Startup defaults, also written to settings.json |
| `settings` | Additional settings.json content |
| `packages` | Pi package declarations, e.g. `npm:remote-pi@0.7.0` |
| `extensions` | Files linked into `extensions/` |
| `skills` | Skill directories linked into `skills/` |
| `instructions` | AGENTS.md text; null writes nothing |
| `models` | Custom providers rendered as models.json |
| `remote.enable` | Declare `npm:remote-pi` in settings.json |
| `remote.version` | Pinned remote-pi version; null floats |
| `remote.relayUrl` | Exported as `REMOTE_PI_RELAY`; null keeps the community relay |
| `environment.{packages,credentialFiles}` | PATH additions and dotenv sources |

## Safety notes

- Third-party Pi packages execute code inside the agent. Review before
  enabling; the catalog here is limited to skills you can read in this repo.
- The default `remote-pi` relay is third-party infrastructure and can read
  message content in transit. The launcher exports `REMOTE_PI_RELAY` when
  `remote.relayUrl` is set, so a self-hosted relay needs no per-user setup.
- Credentials arrive as dotenv files at runtime. Values never enter the Nix
  store; only paths do.

## License

MIT. Vendored skills keep their upstream licenses.
