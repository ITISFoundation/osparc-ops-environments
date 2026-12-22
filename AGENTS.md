# Repository instructions

## Git workflow

- Never make changes directly on `main`. Create a dedicated branch and ask
  the user whether to work in a separate git worktree.

## Security

- Secrets never reach output: a credential that hits a console, log or diff
  once is stored in every log system downstream of it, so keep values in
  their designated store and let the ecosystem's mechanisms do the masking
  (`helm secrets`/sops, `no_log`, pydantic `SecretStr`, CI mask variables)
  instead of eyeballing redaction — render manifests reference secret names,
  not values.
  ```yaml
  - name: create db user
    ansible.builtin.user:
      password: "{{ db_pass }}"
    no_log: true # the rendered value is masked in output
  ```
  ```python
  class Settings(BaseSettings):
      db_password: SecretStr # never surfaced by repr or exception messages
  ```


## Dependencies

Every dependency (pip package, CLI tool, etc) must have a version which shall be managed my renovate.
