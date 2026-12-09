# Exercise the actual reusable workflow steps without a GitHub token or real logs.
require 'yaml'
require 'tmpdir'
require 'fileutils'
require 'open3'

workflow = YAML.safe_load(File.read('.github/workflows/secret-scanning-logs.yml'))
steps = workflow.fetch('jobs').fetch('scan').fetch('steps')
abort 'unexpected permissions' unless workflow.fetch('permissions') == {'actions' => 'read'}
abort 'unexpected external action' if steps.any? { |step| step.key?('uses') }
abort 'unexpected runner' unless workflow.fetch('jobs').fetch('scan').fetch('runs-on') == 'ubuntu-24.04'

def execute_step(steps, id, env, expected = true)
  step = steps.find { |candidate| candidate['id'] == id } or abort "missing #{id}"
  _out, _err, status = Open3.capture3(env, 'bash', '-c', step.fetch('run'))
  abort "unexpected result for #{id}" unless status.success? == expected
end

Dir.mktmpdir do |temp|
  env = {'RUNNER_TEMP' => temp}
  root = File.join(temp, 'workflow-log-scan')
  Dir.mkdir(root)
  execute_step(steps, 'install', env)
  execute_step(steps, 'smoke', env)
  archive = File.join(root, 'logs.zip')
  script = <<~PYTHON
    import sys, zipfile
    path, mode = sys.argv[1:]
    with zipfile.ZipFile(path, "w", compression=zipfile.ZIP_DEFLATED) as z:
        if mode == "valid":
            z.writestr("../escape.txt", "Build completed.")
        elif mode == "empty":
            pass
        elif mode == "oversized":
            z.writestr("big.txt", b"x" * (10 * 1024 * 1024 + 1))
        elif mode == "binary":
            z.writestr("bad.txt", bytes([0, 255]))
        elif mode == "symlink":
            entry = zipfile.ZipInfo("link")
            entry.create_system = 3
            entry.external_attr = 0o120777 << 16
            z.writestr(entry, "target")
  PYTHON
  %w[valid empty oversized binary symlink].each do |mode|
    FileUtils.rm_rf(File.join(root, 'logs'))
    abort 'fixture generation failed' unless system('python3', '-c', script, archive, mode)
    execute_step(steps, 'prepare', env, mode == 'valid')
    if mode == 'valid'
      abort 'flattening failed' unless File.read(File.join(root, 'logs', 'log-00000.txt')) == 'Build completed.'
      abort 'archive path escaped' if File.exist?(File.join(root, 'escape.txt'))
    end
  end
  execute_step(steps, 'cleanup', env)
  abort 'cleanup failed' if File.exist?(root)
end
puts 'Workflow log scan scanner and archive regression fixtures passed.'
