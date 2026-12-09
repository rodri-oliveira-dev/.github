# Validate the narrow dangerous-triggers exception before distribution.
require 'yaml'

TEMPLATE = 'workflow-templates/secret-scanning-logs.yml'
SCANNER = 'rodri-oliveira-dev/.github/.github/workflows/secret-scanning-logs.yml@f04d6b0d5d7098ddefe3a981e9db90c55615e71e'

def validate(text)
  data = YAML.safe_load(text, aliases: false)
  return false unless data.is_a?(Hash) && data.keys.sort == %w[jobs name on permissions]
  return false unless data['name'] == 'Secret Scanning - Workflow Logs'
  return false unless text.lines.grep(/zizmor: ignore/).map(&:strip) == ['"on": # zizmor: ignore[dangerous-triggers]']
  return false unless text.include?('# SECURITY:') && text.include?('Re-review this exception')
  return false unless data['permissions'] == {'actions' => 'read'}
  event = data['on']
  return false unless event.is_a?(Hash) && event.keys == ['workflow_run']
  trigger = event['workflow_run']
  return false unless trigger.is_a?(Hash) && trigger.keys.sort == %w[types workflows]
  return false unless trigger['types'] == ['completed']
  names = trigger['workflows']
  return false unless names.is_a?(Array) && !names.empty? &&
                      names.all? { |name| name.is_a?(String) && !name.strip.empty? } &&
                      names.uniq == names && !names.include?(data['name'])
  data['jobs'] == {
    'scan' => {
      'name' => 'Scan source workflow logs',
      'uses' => SCANNER,
      'with' => {'run_id' => '${{ github.event.workflow_run.id }}'}
    }
  }
rescue Psych::Exception
  false
end

original = File.read(TEMPLATE)
abort 'approved template violates contract' unless validate(original)
mutations = {
  'write token' => original.sub('actions: read', 'actions: write'),
  'extra permission' => original.sub('actions: read', "actions: read\n  contents: read"),
  'extra trigger' => original.sub('  workflow_run:', "  push:\n  workflow_run:"),
  'early trigger' => original.sub('- completed', '- requested'),
  'recursive trigger' => original.sub('- CI', '- Secret Scanning - Workflow Logs'),
  'duplicate trigger' => original.sub('- CI', "- CI\n      - CI"),
  'mutable reference' => original.sub(/@[0-9a-f]{40}/, '@v1'),
  'different SHA' => original.sub(/@[0-9a-f]{40}/, '@' + 'a' * 40),
  'inherited secrets' => original.sub('    with:', "    secrets: inherit\n    with:"),
  'untrusted input' => original.sub('github.event.workflow_run.id', 'github.event.workflow_run.head_sha'),
  'additional job' => original + "  extra:\n    runs-on: ubuntu-latest\n    steps:\n      - run: echo unexpected\n",
  'missing suppression' => original.sub(' # zizmor: ignore[dangerous-triggers]', ''),
  'broad suppression' => original.sub('ignore[dangerous-triggers]', 'ignore[dangerous-triggers,template-injection]')
}
mutations.each do |label, changed|
  abort "fixture did not change: #{label}" if changed == original
  abort "unsafe template accepted: #{label}" if validate(changed)
end
puts "Consumer template contract passed (#{mutations.size} negative fixtures)."
