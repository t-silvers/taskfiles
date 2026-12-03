# taskfiles

Remote [Taskfiles](https://taskfile.dev) to share tasks across projects.

## Usage

See [Include shared tasks](https://taskfile.dev/docs/remote-taskfiles#including-remote-taskfiles).

```yaml
version: '3'

vars:
  TASKFILES: https://raw.githubusercontent.com/t-silvers/taskfiles/<commit-sha>/taskfiles

includes:
  biome: '{{.TASKFILES}}/tools/biome/Taskfile.yml'
  mise:
    taskfile: '{{.TASKFILES}}/tools/mise/Taskfile.yml'
    internal: true
```
