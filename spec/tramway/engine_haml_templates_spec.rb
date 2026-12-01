# frozen_string_literal: true

require 'rails_helper'
require 'prism'

# Haml parses attribute hashes (e.g. `%p{ data: { a: 1 } }`) with Prism. Prism 2.x emits new brace tokens that
# Haml < 7.5.2 does not balance, so templates fail to compile. This spec compiles every Haml template shipped
# by the gem with the installed Haml/Prism pair.
RSpec.describe Tramway::Engine do
  def self.haml_templates
    Dir[root_path.join('app/**/*.haml').to_s]
  end

  def self.root_path
    described_class.root
  end

  it 'finds Haml templates to check' do
    expect(self.class.haml_templates).not_to be_empty
  end

  haml_templates.each do |path|
    it "compiles #{Pathname.new(path).relative_path_from(root_path)} with Prism #{Prism::VERSION}" do
      compiled = Haml::Engine.new(file: path).call(File.read(path))

      expect(Prism.parse("def template\n#{compiled}\nend")).to be_success
    end
  end

  it 'compiles nested attribute hashes' do
    source = '%input.focus:outline-none.w-full{ type: :text, data: { action: "x" } }'

    expect(Haml::Template.new { source }.render).to include('data-action="x"')
  end
end
