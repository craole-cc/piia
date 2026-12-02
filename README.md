# craole-cc/pi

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
- Next: mobile remote via the `remote-pi` package, then a relay override and
  service modules.

## Quickstart

```bash
nix run github:craole-cc/pi -- --version
```

## Use in a system flake

```nix
{
  inputs.pi.url = "github:craole-cc/pi";

  outputs = { home-manager, pi, ... }: {
    homeConfigurations.me = home-manager.lib.homeManagerConfiguration {
      modules = [
        pi.homeManagerModules.default
        {
          programs.pi = {
            enable = true;
            defaults = {
              provider = "anthropic";
              model = "claude-sonnet-4-5";
            };
            environment.credentialFiles = [ "$HOME/Private/pi.env" ];
          };
        }
      ];
    };
  };
}
```

An overlay (`overlays.default`) adds the same wrapped package as
`pkgs.craole-pi`.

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
| `environment.{packages,credentialFiles}` | PATH additions and dotenv sources |

## Safety notes

- Third-party Pi packages execute code inside the agent. Review before
  enabling; the catalog here is limited to skills you can read in this repo.
- The default `remote-pi` relay is third-party infrastructure and can read
  message content in transit. Plan to self-host the relay for anything
  sensitive; that lands with the remote work.
- Credentials arrive as dotenv files at runtime. Values never enter the Nix
  store; only paths do.

## License

MIT. Vendored skills keep their upstream licenses.
