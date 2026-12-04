# taskfiles

Remote [Taskfiles](https://taskfile.dev) to share tasks across projects.

## Usage

See [Include shared tasks](https://taskfile.dev/docs/remote-taskfiles#including-remote-taskfiles).

```yaml
version: '3'

vars:
  TASKFILES: https://raw.githubusercontent.com/t-silvers/taskfiles/<commit-sha>/taskfiles

includes:
  format-lint:
    taskfile: '{{.TASKFILES}}/presets/format-lint/Taskfile.yml'
    internal: true
  openspec:
    taskfile: '{{.TASKFILES}}/tools/openspec/Taskfile.yml'
    internal: true
```
