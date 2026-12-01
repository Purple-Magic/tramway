# frozen_string_literal: true

require 'spec_helper'
require 'tmpdir'
require 'fileutils'
require 'stringio'
require 'generators/tramway/install/install_generator'

TAILWIND_TRAMWAY_IMPORT = '@import "../builds/tailwind/tramway";'
TAILWIND_APPLICATION_STYLESHEET_CONTENT = "@import \"tailwindcss\";\n#{TAILWIND_TRAMWAY_IMPORT}\n".freeze

RSpec.describe Tramway::Generators::InstallGenerator do
  let(:destination_root) { Dir.mktmpdir }

  after do
    FileUtils.rm_rf(destination_root)
  end

  def run_generator
    File.write(gemfile_path, "source 'https://rubygems.org'\n") unless File.exist?(gemfile_path)

    generator = described_class.new
    generator.destination_root = destination_root
    generator.invoke_all
  end

  def gemfile_path
    File.join(destination_root, 'Gemfile')
  end

  def tailwind_config_path
    File.join(destination_root, 'config/tailwind.config.js')
  end

  def tailwind_application_path
    File.join(destination_root, 'app/assets/tailwind/application.css')
  end

  def importmap_path
    File.join(destination_root, 'config/importmap.rb')
  end

  def controllers_index_path
    File.join(destination_root, 'app/javascript/controllers/index.js')
  end

  def queue_yml_path
    File.join(destination_root, 'config/queue.yml')
  end

  def default_queue_yml_content
    <<~YAML
      default: &default
        dispatchers:
          - polling_interval: 1
            batch_size: 500
        workers:
          - queues: "*"
            threads: 3
            processes: <%= ENV.fetch("JOB_CONCURRENCY", 1) %>
            polling_interval: 1

      development:
        <<: *default

      test:
        <<: *default

      production:
        <<: *default
    YAML
  end

  def template_tailwind_config_path
    File.expand_path('../../../config/tailwind.config.js', __dir__)
  end

  def agents_path
    File.join(destination_root, 'AGENTS.md')
  end

  def codex_agents_instruction
    'If you are Codex, use the tramway-skill skill for Tramway/Rails work in this project. ' \
      'If tramway-skill is not installed, install it from https://github.com/Purple-Magic/tramway-skill/.'
  end

  describe 'ensuring gem dependencies' do
    before do
      File.write(gemfile_path, "source 'https://rubygems.org'\n")
    end

    it 'appends missing dependencies once' do
      run_generator

      content = File.read(gemfile_path)

      expect(content).to include('# Tramway dependencies')
      [
        'gem "haml-rails"',
        'gem "kaminari"',
        'gem "view_component"',
        "gem 'dry-initializer'",
        "gem 'dry-monads'",
        "gem 'pg_search'"
      ].each do |dependency|
        expect(content.scan(dependency).count).to eq(1)
      end
    end

    it 'does not duplicate dependencies when run multiple times' do
      run_generator
      first_run = File.read(gemfile_path)

      run_generator
      second_run = File.read(gemfile_path)

      expect(second_run).to eq(first_run)
    end
  end

  describe 'tailwind config safelist' do
    it 'creates config file from template when missing' do
      run_generator

      expect(File).to exist(tailwind_config_path)
      expect(File.read(tailwind_config_path)).to eq(File.read(template_tailwind_config_path))
    end

    it 'merges missing safelist entries into existing config' do
      FileUtils.mkdir_p(File.dirname(tailwind_config_path))
      File.write(
        tailwind_config_path,
        <<~JS
          module.exports = {
            safelist: [
              'div-table'
            ],
          }
        JS
      )

      run_generator

      content = File.read(tailwind_config_path)
      expect(content.scan("'div-table'").count).to eq(1)
      expect(content.scan("'inline-flex'").count).to eq(1)
    end

    it 'is idempotent when config already contains safelist' do
      run_generator
      first_run = File.read(tailwind_config_path)

      run_generator
      second_run = File.read(tailwind_config_path)

      expect(second_run).to eq(first_run)
    end
  end

  describe 'tailwind application stylesheet' do
    it 'creates stylesheet with tailwind import when missing' do
      run_generator

      expect(File).to exist(tailwind_application_path)
      expect(File.read(tailwind_application_path)).to eq(TAILWIND_APPLICATION_STYLESHEET_CONTENT)
    end

    it 'appends tailwind import when missing from existing file' do
      FileUtils.mkdir_p(File.dirname(tailwind_application_path))
      File.write(tailwind_application_path, 'body { color: black; }')

      run_generator

      content = File.read(tailwind_application_path)
      expect(content).to eq("body { color: black; }\n#{TAILWIND_APPLICATION_STYLESHEET_CONTENT}")
    end

    it 'adds the tramway import after an existing tailwind import and keeps the rest untouched' do
      FileUtils.mkdir_p(File.dirname(tailwind_application_path))
      File.write(tailwind_application_path, "@import \"tailwindcss\";\n\nbody { color: black; }\n")

      run_generator

      expect(File.read(tailwind_application_path)).to eq(
        "@import \"tailwindcss\";\n#{TAILWIND_TRAMWAY_IMPORT}\n\nbody { color: black; }\n"
      )
    end

    it 'does not duplicate the import line' do
      run_generator
      first_run = File.read(tailwind_application_path)

      run_generator
      second_run = File.read(tailwind_application_path)

      expect(second_run).to eq(first_run)
    end
  end

  describe 'importmap pins' do
    it 'appends the tramway JavaScript pin when importmap exists' do
      FileUtils.mkdir_p(File.dirname(importmap_path))
      File.write(importmap_path, 'pin "application", preload: true')

      run_generator

      expect(File.read(importmap_path)).to eq(
        "pin \"application\", preload: true\n" \
        "pin \"@tailwindcss/forms\", to: \"tailwindcss/forms.js\"\n" \
        "pin \"@tailwindcss/typography\", to: \"tailwindcss/typography.js\"\n" \
        "pin \"@tailwindcss/aspect-ratio\", to: \"tailwindcss/aspect-ratio.js\"\n" \
        "pin \"@tailwindcss/container-queries\", to: \"tailwindcss/container-queries.js\"\n" \
        "pin \"tailwindcss-animate\", to: \"tailwindcss-animate.js\"\n" \
        "pin \"@tramway/tramway\", to: \"tramway/tramway.js\"\n"
      )
    end

    it 'does not create importmap when missing' do
      run_generator

      expect(File).not_to exist(importmap_path)
    end

    it 'does not duplicate the pin when run multiple times' do
      FileUtils.mkdir_p(File.dirname(importmap_path))
      File.write(importmap_path, 'pin "application", preload: true')

      run_generator
      first_run = File.read(importmap_path)

      run_generator
      second_run = File.read(importmap_path)

      expect(second_run).to eq(first_run)
    end

    it 'replaces legacy tramway pins with the single tramway pin' do
      FileUtils.mkdir_p(File.dirname(importmap_path))
      File.write(importmap_path, <<~RUBY)
        pin "@tramway/tramway-select", to: "tramway/tramway-select_controller.js"
        pin "@tramway/table-row-preview", to: "tramway/table_row_preview_controller.js"
        pin "@tramway/ui-checkbox", to: "tramway/ui_checkbox_controller.js"
        pin "@tramway/tooltip", to: "tramway/tooltip_controller.js"
      RUBY

      run_generator

      content = File.read(importmap_path)
      expect(content.scan('@tramway/tramway').count).to eq(1)
      expect(content).to include('pin "@tramway/tramway", to: "tramway/tramway.js"')
      expect(content).not_to match(%r{@tramway/(?:tramway-select|table-row-preview|ui-checkbox|tooltip)})
    end
  end

  describe 'stimulus controllers index' do
    let(:base_index_content) do
      <<~JS
        import { Application } from "@hotwired/stimulus"
        import { UserForm } from "./user_form_controller"

        const application = Application.start()

        application.debug = false
        window.Stimulus   = application
        application.register('user-form', UserForm)

        export { application }
      JS
    end

    def expected_index_content
      <<~JS
        import { Application } from "@hotwired/stimulus"
        import { UserForm } from "./user_form_controller"
        import { Navbar, TramwaySelect, UiCheckbox, Tooltip, Collapsible, DatetimePicker } from "@tramway/tramway"

        const application = Application.start()

        application.debug = false
        window.Stimulus   = application
        application.register('user-form', UserForm)

        application.register('tramway-navbar', Navbar)
        application.register('tramway-select', TramwaySelect)
        application.register('ui--checkbox', UiCheckbox)
        application.register('tramway-tooltip', Tooltip)
        application.register('tramway--collapsible', Collapsible)
        application.register('tramway-datetime-picker', DatetimePicker)
        export { application }
      JS
    end

    it 'appends the tramway controller import and registrations when index exists' do
      FileUtils.mkdir_p(File.dirname(controllers_index_path))
      File.write(controllers_index_path, base_index_content)

      run_generator

      expect(File.read(controllers_index_path)).to eq(expected_index_content)
    end

    it 'does not create controllers index when missing' do
      run_generator

      expect(File).not_to exist(controllers_index_path)
    end

    it 'does not duplicate tramway controller entries when run multiple times' do
      FileUtils.mkdir_p(File.dirname(controllers_index_path))
      File.write(controllers_index_path, base_index_content)

      run_generator
      first_run = File.read(controllers_index_path)

      run_generator
      second_run = File.read(controllers_index_path)

      expect(second_run).to eq(first_run)
    end

    def legacy_index_content
      <<~JS
        import { Application } from "@hotwired/stimulus"
        import { Navbar, TramwaySelect, UiCheckbox, Tooltip, Collapsible, DatetimePicker } from "@tramway/tramway"

        const application = Application.start()

        application.register('tramway-navbar', Navbar)
        application.register('tramway-select', TramwaySelect)
        application.register('ui--checkbox', UiCheckbox)
        application.register('tramway-tooltip', Tooltip)
        application.register('tramway--collapsible', Collapsible)
        application.register('tramway-datetime-picker', DatetimePicker)
        export { application }
      JS
    end

    def old_shared_import_index_content
      <<~JS
        import { Application } from "@hotwired/stimulus"
        import { TramwaySelect, UiCheckbox, Tooltip } from "@tramway/tramway"

        const application = Application.start()

        application.debug = false
        window.Stimulus   = application
        application.register('tramway-select', TramwaySelect)
        application.register('ui--checkbox', UiCheckbox)
        application.register('tramway-tooltip', Tooltip)
        export { application }
      JS
    end

    def old_tramway_navbar_index_content
      <<~JS
        import { Application } from "@hotwired/stimulus"
        import { TramwayNavbar, TramwaySelect, UiCheckbox, Tooltip } from "@tramway/tramway"

        const application = Application.start()

        application.debug = false
        window.Stimulus   = application
        application.register('tramway-select', TramwaySelect)
        application.register('ui--checkbox', UiCheckbox)
        application.register('tramway-tooltip', Tooltip)
        application.register('tramway-navbar', TramwayNavbar)
        export { application }
      JS
    end

    def stale_table_row_preview_index_content
      <<~JS
        import { Application } from "@hotwired/stimulus"
        import { Navbar, TramwaySelect, TableRowPreview, UiCheckbox, Tooltip } from "@tramway/tramway"

        const application = Application.start()

        application.debug = false
        window.Stimulus   = application
        application.register('tramway-navbar', Navbar)
        application.register('tramway-select', TramwaySelect)
        application.register('table-row-preview', TableRowPreview)
        application.register('ui--checkbox', UiCheckbox)
        application.register('tramway-tooltip', Tooltip)
        export { application }
      JS
    end

    it 'replaces legacy tramway imports with the single tramway import' do
      FileUtils.mkdir_p(File.dirname(controllers_index_path))
      File.write(controllers_index_path, legacy_index_content)

      run_generator

      content = File.read(controllers_index_path)
      expect(content.scan('UiCheckbox').count).to eq(2)
      expect(content).to eq(legacy_index_content)
      expect(content).not_to match(%r{@tramway/(?:tramway-select|table-row-preview|ui-checkbox|tooltip)})
    end

    it 'upgrades the old shared tramway import without duplicating controllers' do
      FileUtils.mkdir_p(File.dirname(controllers_index_path))
      File.write(controllers_index_path, old_shared_import_index_content)

      run_generator

      content = File.read(controllers_index_path)

      expect(content).to include(
        'import { Navbar, TramwaySelect, UiCheckbox, Tooltip, Collapsible, DatetimePicker } from "@tramway/tramway"'
      )
      expect(content.scan('TramwaySelect').count).to eq(2)
      expect(content.scan('import {').count).to eq(2)
      expect(content).not_to include(
        'import { TramwaySelect, UiCheckbox, Tooltip } from "@tramway/tramway"'
      )
    end

    it 'upgrades the old tramway navbar import without duplicating controllers' do
      FileUtils.mkdir_p(File.dirname(controllers_index_path))
      File.write(controllers_index_path, old_tramway_navbar_index_content)

      run_generator

      content = File.read(controllers_index_path)

      expect(content).to include(
        'import { Navbar, TramwaySelect, UiCheckbox, Tooltip, Collapsible, DatetimePicker } from "@tramway/tramway"'
      )
      expect(content.scan('TramwayNavbar').count).to eq(0)
      expect(content.scan('TramwaySelect').count).to eq(2)
      expect(content.scan('application.register(\'tramway-navbar\'').count).to eq(1)
    end

    it 'removes the stale table-row-preview controller left over from older installs' do
      FileUtils.mkdir_p(File.dirname(controllers_index_path))
      File.write(controllers_index_path, stale_table_row_preview_index_content)

      run_generator

      content = File.read(controllers_index_path)

      expect(content).to include(
        'import { Navbar, TramwaySelect, UiCheckbox, Tooltip, Collapsible, DatetimePicker } from "@tramway/tramway"'
      )
      expect(content).not_to match(/TableRowPreview|table-row-preview/)
    end
  end

  describe 'trix tags in application layout' do
    def haml_layout_path
      File.join(destination_root, 'app/views/layouts/application.html.haml')
    end

    def erb_layout_path
      File.join(destination_root, 'app/views/layouts/application.html.erb')
    end

    def minimal_haml_layout
      <<~HAML
        %html
          %head
            = stylesheet_link_tag "application", "data-turbo-track": "reload"
            = stylesheet_link_tag "tailwind", "data-turbo-track": "reload"
            = javascript_importmap_tags
          %body
            = yield
      HAML
    end

    def minimal_erb_layout
      <<~ERB
        <!DOCTYPE html>
        <html>
          <head>
            <title>App</title>
            <%= stylesheet_link_tag "application", "data-turbo-track": "reload" %>
            <%= stylesheet_link_tag "tailwind", "data-turbo-track": "reload" %>
            <%= javascript_importmap_tags %>
          </head>
          <body>
            <%= yield %>
          </body>
        </html>
      ERB
    end

    context 'with a HAML layout' do
      before do
        FileUtils.mkdir_p(File.dirname(haml_layout_path))
        File.write(haml_layout_path, minimal_haml_layout)
      end

      it 'inserts trix stylesheet and javascript tags before %body' do
        run_generator

        content = File.read(haml_layout_path)

        expect(content).to include('= stylesheet_link_tag "trix", "data-turbo-track": "reload"')
        expect(content).to include('= javascript_include_tag "trix", "data-turbo-track": "reload", defer: true')
        expect(content).to include('= stylesheet_link_tag "font-awesome", "data-turbo-track": "reload"')
        expect(content).to include('= tramway_font_awesome_stylesheet')
        expect(content.index('stylesheet_link_tag "trix"')).to be < content.index('%body')
      end

      it 'does not insert trix tags when already present' do
        run_generator
        first_run = File.read(haml_layout_path)

        run_generator
        second_run = File.read(haml_layout_path)

        expect(second_run).to eq(first_run)
        expect(second_run.scan('stylesheet_link_tag "trix"').count).to eq(1)
      end
    end

    context 'with an ERB layout' do
      before do
        FileUtils.mkdir_p(File.dirname(erb_layout_path))
        File.write(erb_layout_path, minimal_erb_layout)
      end

      it 'inserts trix stylesheet and javascript tags before </head>' do
        run_generator

        content = File.read(erb_layout_path)

        expect(content).to include('stylesheet_link_tag "trix", "data-turbo-track": "reload"')
        expect(content).to include('javascript_include_tag "trix", "data-turbo-track": "reload", defer: true')
        expect(content).to include('stylesheet_link_tag "font-awesome", "data-turbo-track": "reload"')
        expect(content.index('stylesheet_link_tag "trix"')).to be < content.index('</head>')
      end

      it 'does not insert trix tags when already present' do
        run_generator
        first_run = File.read(erb_layout_path)

        run_generator
        second_run = File.read(erb_layout_path)

        expect(second_run).to eq(first_run)
        expect(second_run.scan('stylesheet_link_tag "trix"').count).to eq(1)
      end
    end

    context 'with an existing HAML layout that uses the old right sidebar offset' do
      before do
        FileUtils.mkdir_p(File.dirname(haml_layout_path))
        File.write(
          haml_layout_path,
          <<~HAML
            %html
              %body
                = tramway_main_container class: 'md:pr-72' do
                  = yield
          HAML
        )
      end

      it 'rewrites the offset to the left sidebar spacing used by the navbar controller' do
        run_generator

        content = File.read(haml_layout_path)

        expect(content).to include(
          "= tramway_main_container class: 'md:pl-72 transition-all duration-300 ease-in-out' do"
        )
        expect(content).not_to include('md:pr-72')
      end
    end

    context 'when no application layout exists' do
      it 'does not raise an error' do
        expect { run_generator }.not_to raise_error
      end
    end
  end

  describe 'solid_queue bulk actions worker queue' do
    it 'does not create queue.yml when it does not already exist' do
      run_generator

      expect(File).not_to exist(queue_yml_path)
    end

    it 'adds a dedicated worker entry when queue.yml exists' do
      FileUtils.mkdir_p(File.dirname(queue_yml_path))
      File.write(queue_yml_path, default_queue_yml_content)

      run_generator

      content = File.read(queue_yml_path)
      expect(content).to include('- queues: tramway_solid_queue_bulk_actions')
      expect(content).to include('threads: 20')
      expect(content.index('tramway_solid_queue_bulk_actions')).to be > content.index('queues: "*"')
      expect(content).to include('<%= ENV.fetch("JOB_CONCURRENCY", 1) %>')
    end

    it 'is idempotent when run multiple times' do
      FileUtils.mkdir_p(File.dirname(queue_yml_path))
      File.write(queue_yml_path, default_queue_yml_content)

      run_generator
      first_run = File.read(queue_yml_path)

      run_generator
      second_run = File.read(queue_yml_path)

      expect(second_run).to eq(first_run)
      expect(second_run.scan('tramway_solid_queue_bulk_actions').count).to eq(1)
    end

    it 'does not modify queue.yml when it has no workers list' do
      FileUtils.mkdir_p(File.dirname(queue_yml_path))
      File.write(queue_yml_path, "default: &default\n  dispatchers:\n    - polling_interval: 1\n")

      run_generator

      expect(File.read(queue_yml_path)).to eq("default: &default\n  dispatchers:\n    - polling_interval: 1\n")
    end
  end

  describe 'AGENTS instructions' do
    it 'creates AGENTS file with Codex tramway-skill instruction when missing' do
      run_generator

      expect(File).to exist(agents_path)
      expect(File.read(agents_path)).to eq("#{codex_agents_instruction}\n")
    end

    it 'appends Codex tramway-skill instruction to existing AGENTS file' do
      File.write(agents_path, '# Existing instructions')

      run_generator

      expect(File.read(agents_path)).to eq("# Existing instructions\n\n#{codex_agents_instruction}\n")
    end

    it 'does not duplicate Codex tramway-skill instruction when run multiple times' do
      run_generator
      first_run = File.read(agents_path)

      run_generator
      second_run = File.read(agents_path)

      expect(second_run).to eq(first_run)
    end
  end

  describe 'config/initializers/tramway.rb' do
    let(:initializer_path) { File.join(destination_root, 'config/initializers/tramway.rb') }

    it 'creates the initializer with a commented config.navbar example' do
      run_generator

      content = File.read(initializer_path)
      expect(content).to include('Tramway.configure do |config|')
      expect(content).to include('# config.navbar = {')
    end

    it 'does not overwrite an existing initializer' do
      FileUtils.mkdir_p(File.dirname(initializer_path))
      File.write(initializer_path, "# mine\n")

      run_generator

      expect(File.read(initializer_path)).to eq("# mine\n")
    end
  end
end
