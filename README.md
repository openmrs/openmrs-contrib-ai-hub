# openmrs-contrib-ai-hub

Builds the images for the `emr-3-ai-hub` stack in
[openmrs-contrib-ansible-docker-compose](https://github.com/openmrs/openmrs-contrib-ansible-docker-compose):
RefApp 3 with ChartSearchAI, QueryStore on Elasticsearch, a synthetic HIV dataset and
`openmrs-ai-engine`. Everything the stack needs is baked into these images, so a host holds only
the compose file and its `.env`.

| Image | Source | Contents |
|---|---|---|
| `openmrsinfra/openmrs-ai-engine` | `images/engine`, `engine/` | The clinical answer service ChartSearchAI calls |
| `openmrsinfra/ai-hub-init` | `images/init` | One-shot jobs: HIV baseline restore and OpenMRS configuration |
| `openmrsinfra/ai-hub-backend` | `images/backend` | RefApp 3 `nightly-chartsearch` backend with an entrypoint for baseline-restored databases |
| `openmrsinfra/ai-hub-litellm` | `images/litellm` | LiteLLM proxy routing the engine to Anthropic models |
| `openmrsinfra/ai-hub-hiv-baseline` | copied, see below | MariaDB dump and pre-embedded Elasticsearch snapshot |

## Publishing

`build.yml` tests every image on pull requests. Pushes to `main` publish `:nightly` and
`:<short sha>`; a nightly schedule republishes `:nightly` so `ai-hub-backend` follows its base
image. `release.yml` publishes `:<version>` (and `:latest`) and tags the release.

`copy-baseline.yml` copies the HIV baseline artifact to Docker Hub. Run it by hand when a new
dataset is published.

Both need the `DOCKER_HUB_USERNAME` and `DOCKER_HUB_TOKEN` secrets for `openmrsinfra`.

## Sources from elsewhere

- `engine/` is a [git subtree](https://git-scm.com/book/en/v2/Git-Tools-Advanced-Merging#_subtree_merge)
  of [pmanko/openmrs-ai-engine](https://github.com/pmanko/openmrs-ai-engine). To update it:

  ```sh
  git subtree pull --prefix engine https://github.com/pmanko/openmrs-ai-engine.git main --squash
  ```

- `vendor/med-agent-hub` is a submodule of [pmanko/med-agent-hub](https://github.com/pmanko/med-agent-hub),
  whose packages the engine depends on. It must stay at the commit `engine/pyproject.toml` pins;
  CI fails otherwise. After a subtree pull that changes the pin:

  ```sh
  git -C vendor/med-agent-hub fetch && git -C vendor/med-agent-hub checkout <pinned sha>
  git add vendor/med-agent-hub
  ```

Clone with `git clone --recurse-submodules`, or run `git submodule update --init` after cloning.

## Testing locally

```sh
pytest                                   # registry client tests; -m "not network" to stay offline
docker build -t ai-hub-init:test images/init
tests/smoke.sh init ai-hub-init:test     # engine | init | litellm | backend
docker build -f images/engine/Dockerfile -t ai-hub-engine:test .
```
