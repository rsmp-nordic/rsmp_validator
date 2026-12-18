require 'rsmp'
require 'yaml'

describe 'Validator workflow matrices' do
  Dir[File.expand_path('../../.github/workflows/*.yaml', __dir__)].each do |path|
    workflow = YAML.load_file(path)
    workflow.fetch('jobs').each_value do |job|
      matrix = job.dig('strategy', 'matrix')
      next unless matrix&.key?('core')

      if path.end_with?('_full.yaml')
        it "excludes exactly the incompatible pairs in #{workflow['name']}" do
          pairs = matrix.fetch('core').product(matrix.fetch('sxl'))
          incompatible = pairs.reject { |core, tlc| RSMP::Schema.sxl_supports_core?('tlc', tlc, core) }
          excluded = matrix.fetch('exclude', []).map { |pair| pair.values_at('core', 'sxl') }

          expect(excluded.sort).to be == incompatible.sort
        end
      else
        it "uses compatible Core versions for #{workflow['name']}" do
          config = File.expand_path("../../config/sites/#{File.basename(path)}", __dir__)
          tlc = YAML.load_file(config).fetch('sxls').fetch('tlc')
          incompatible = matrix.fetch('core').reject { |core| RSMP::Schema.sxl_supports_core?('tlc', tlc, core) }

          expect(incompatible).to be == []
        end
      end
    end
  end
end
