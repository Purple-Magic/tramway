# frozen_string_literal: true

require 'rails/generators'
require 'fileutils'
require_relative 'font_awesome_helpers'
require_relative 'layout_helpers'
require_relative 'solid_queue_helpers'

module Tramway
  module Generators
    # nodoc
    # rubocop:disable-next Metrics/ModuleLength
    module InstallGeneratorHelpers
      TAILWIND_TRAMWAY_IMPORT = '@import "../builds/tailwind/tramway";'

      TAILWIND_APPLICATION_STYLESHEET_CONTENT =
        "@import \"tailwindcss\";\n#{TAILWIND_TRAMWAY_IMPORT}\n".freeze

      private

      def gem_dependencies
        @gem_dependencies ||= [
          { name: 'haml-rails', declaration: 'gem "haml-rails"' },
          { name: 'kaminari', declaration: 'gem "kaminari"' },
          { name: 'view_component', declaration: 'gem "view_component"' },
          { name: 'dry-initializer', declaration: "gem 'dry-initializer'" },
          { name: 'dry-monads', declaration: "gem 'dry-monads'" },
          { name: 'pg_search', declaration: "gem 'pg_search'" }
        ]
      end

      def gemfile_path
        @gemfile_path ||= File.join(destination_root, 'Gemfile')
      end

      def gemfile_contains?(name)
        return false unless File.exist?(gemfile_path)

        content = File.read(gemfile_path)
        content.match?(/^\s*gem ['"]#{Regexp.escape(name)}['"]/)
      end

      def tailwind_config_path
        @tailwind_config_path ||= File.join(destination_root, 'config/tailwind.config.js')
      end

      def gem_tailwind_config_path
        @gem_tailwind_config_path ||= File.expand_path('../../../../config/tailwind.config.js', __dir__)
      end

      def tailwind_application_stylesheet_path
        @tailwind_application_stylesheet_path ||= File.join(destination_root, 'app/assets/tailwind/application.css')
      end

      def tailwind_css_import_line
        '@import "tailwindcss";'
      end

      # Keeps the host's own CSS untouched and only makes sure the Tailwind import is followed by the
      # Tramway engine stylesheet (tokens and `tramway-*` primitives).
      def with_tramway_stylesheet_import(content)
        return content if content.include?(TAILWIND_TRAMWAY_IMPORT)

        unless content.include?(tailwind_css_import_line)
          return "#{content}\n#{TAILWIND_APPLICATION_STYLESHEET_CONTENT}"
        end

        content.sub(tailwind_css_import_line, "#{tailwind_css_import_line}\n#{TAILWIND_TRAMWAY_IMPORT}")
      end

      def importmap_path
        @importmap_path ||= File.join(destination_root, 'config/importmap.rb')
      end

      def controllers_index_path
        @controllers_index_path ||= File.join(destination_root, 'app/javascript/controllers/index.js')
      end

      def importmap_tramway_pin
        'pin "@tramway/tramway", to: "tramway/tramway.js"'
      end

      def importmap_tailwind_requirements
        [
          'pin "@tailwindcss/forms", to: "tailwindcss/forms.js"',
          'pin "@tailwindcss/typography", to: "tailwindcss/typography.js"',
          'pin "@tailwindcss/aspect-ratio", to: "tailwindcss/aspect-ratio.js"',
          'pin "@tailwindcss/container-queries", to: "tailwindcss/container-queries.js"',
          'pin "tailwindcss-animate", to: "tailwindcss-animate.js"'
        ].join("\n")
      end

      def importmap_tramway_pins
        [
          importmap_tailwind_requirements,
          importmap_tramway_pin
        ]
      end

      def stimulus_controller_imports
        [
          'import { Navbar, TramwaySelect, UiCheckbox, Tooltip, Collapsible, DatetimePicker } from "@tramway/tramway"'
        ]
      end

      def stimulus_controller_registrations
        [
          "application.register('tramway-navbar', Navbar)",
          "application.register('tramway-select', TramwaySelect)",
          "application.register('ui--checkbox', UiCheckbox)",
          "application.register('tramway-tooltip', Tooltip)",
          "application.register('tramway--collapsible', Collapsible)",
          "application.register('tramway-datetime-picker', DatetimePicker)"
        ]
      end

      def initializer_content
        <<~RUBY
          # frozen_string_literal: true

          Tramway.configure do |config|
            # config.entities = [:user]

            # Navbar brand. Every key is optional.
            # config.navbar = {
            #   title: 'My App',                  # brand title (default: 'Tramway')
            #   icon: 'fa-solid fa-heart',        # Font Awesome 6 classes shown instead of the title's first letter
            #   title_link: '/',                  # where the brand links to (default: '/')
            #   font_awesome_url: '...'           # Font Awesome 6 stylesheet (default: cdnjs; '' disables it)
            # }
          end
        RUBY
      end

      def agents_file_path
        @agents_file_path ||= File.join(destination_root, 'AGENTS.md')
      end

      def codex_agents_instruction
        'If you are Codex, use the tramway-skill skill for Tramway/Rails work in this project. ' \
          'If tramway-skill is not installed, install it from https://github.com/Purple-Magic/tramway-skill/.'
      end

      def create_tailwind_config
        create_file tailwind_config_path, File.read(gem_tailwind_config_path)
      end

      def extract_safelist_entries(content)
        section = safelist_section(content)
        return [] if section.nil?

        section.scan(/'([^']+)'/).flatten.map(&:strip).reject(&:empty?).uniq
      end

      def safelist_section(content)
        open_index, close_index = safelist_bracket_range(content)
        return nil unless open_index

        content[(open_index + 1)...close_index]
      end

      def insert_entries(content, entries)
        _open_index, closing_index = safelist_bracket_range(content)
        return content unless closing_index

        indentation = closing_indentation(content, closing_index)
        formatted_entries = entries.map { |entry| "#{indentation}'#{entry}',\n" }.join

        needs_leading_newline = content[closing_index - 1] != "\n"
        insertion = String.new
        insertion << "\n" if needs_leading_newline
        insertion << formatted_entries

        content.dup.insert(closing_index, insertion)
      end

      # Finds the `[`/`]` pair that delimits the `safelist` array, ignoring brackets that
      # appear inside quoted entries (e.g. `'md:transition-[width]'`) since a naive regex
      # would otherwise stop at the first `]`, wherever it occurs.
      def safelist_bracket_range(content)
        start_index = content =~ /safelist\s*:\s*\[/
        return [nil, nil] unless start_index

        open_index = content.index('[', start_index)
        close_index = matching_bracket_index(content, open_index)

        [open_index, close_index]
      end

      def matching_bracket_index(content, open_index)
        depth = 0

        content[open_index..].to_enum(:scan, /'[^']*'|"[^"]*"|[\[\]]/).each do
          token = Regexp.last_match[0]
          next unless ['[', ']'].include?(token)

          depth += token == '[' ? 1 : -1
          return open_index + Regexp.last_match.end(0) - 1 if depth.zero?
        end

        nil
      end

      def closing_indentation(content, index)
        line_start = content.rindex("\n", index - 1) || 0
        line = content[line_start..index]
        line[/^\s*/] || '  '
      end

      def append_codex_agents_instruction(content)
        separator = agents_separator(content)
        "#{content}#{separator}#{codex_agents_instruction}\n"
      end

      def agents_separator(content)
        return '' if content.empty?

        content.end_with?("\n") ? "\n" : "\n\n"
      end

      def append_missing_imports(content)
        content = remove_legacy_stimulus_imports(content)
        content = normalize_tramway_stimulus_imports(content)
        missing_imports = stimulus_controller_imports.reject { |line| content.include?(line) }
        return content if missing_imports.empty?

        import_lines = content.each_line.with_index.filter_map do |line, index|
          index if line.lstrip.start_with?('import ')
        end
        insert_missing_imports(content, missing_imports.join("\n"), import_lines)
      end

      def insert_missing_imports(content, imports, import_lines)
        insertion = "#{imports}\n"
        updated = content.dup

        return updated.prepend(insertion) unless import_lines.any?

        insertion_index = updated.lines[0..import_lines.max].join.length
        updated.insert(insertion_index, insertion)
        updated
      end

      def normalize_tramway_stimulus_imports(content)
        tramway_import_lines = content.each_line.select { |line| tramway_stimulus_import_line?(line) }
        return content unless tramway_import_lines.any?
        return content if normalized_tramway_import_lines?(tramway_import_lines)

        content.each_line.reject { |line| tramway_stimulus_import_line?(line) }.join
      end

      def append_missing_registrations(content)
        content = normalize_tramway_stimulus_registrations(content)
        missing_registrations = stimulus_controller_registrations.reject { |line| content.include?(line) }
        return content if missing_registrations.empty?

        insertion = "#{missing_registrations.join("\n")}\n"
        export_match = /^(?:export\s*\{[^}]+\}\s*;?\s*)$/m.match(content)

        return content.dup.insert(export_match.begin(0), insertion) if export_match

        updated = content.dup
        updated << "\n" unless updated.empty? || updated.end_with?("\n")
        updated << insertion
        updated
      end

      def remove_legacy_stimulus_imports(content)
        legacy_imports = [
          'import { TramwaySelect } from "@tramway/tramway-select"',
          'import { TableRowPreview } from "@tramway/table-row-preview"',
          'import { UiCheckbox } from "@tramway/checkbox"',
          'import { UiCheckbox } from "@tramway/ui-checkbox"',
          'import { Tooltip } from "@tramway/tooltip"'
        ]

        content.each_line.reject { |line| legacy_imports.include?(line.strip) }.join
      end

      def tramway_stimulus_import_line?(line)
        line.strip.match?(%r{^import \{.*\} from ["']@tramway/tramway["']$})
      end

      def normalize_tramway_stimulus_registrations(content)
        tramway_registration_lines = content.each_line.select { |line| tramway_stimulus_registration_line?(line) }
        return content if tramway_registration_lines.sort == stimulus_controller_registrations.sort
        return content unless tramway_registration_lines.any?

        content.each_line.reject { |line| tramway_stimulus_registration_line?(line) }.join
      end

      def tramway_stimulus_registration_line?(line)
        tramway_registration_prefixes.any? { |prefix| line.strip.start_with?(prefix) }
      end

      def normalized_tramway_import_lines?(tramway_import_lines)
        tramway_import_lines.one? && tramway_import_lines.first.strip == stimulus_controller_imports.first
      end

      def tramway_registration_prefixes
        [
          "application.register('tramway-navbar'",
          "application.register('tramway-select'",
          "application.register('table-row-preview'",
          "application.register('ui--checkbox'",
          "application.register('tramway-tooltip'",
          "application.register('tramway--collapsible'",
          "application.register('tramway-datetime-picker'"
        ]
      end

      def remove_legacy_importmap_pins(content)
        content.each_line.reject { |line| legacy_importmap_pins.include?(line.strip) }.join
      end

      def legacy_importmap_pins
        double_quoted_legacy_importmap_pins + single_quoted_legacy_importmap_pins
      end

      def double_quoted_legacy_importmap_pins
        [
          'pin "@tramway/tramway-select", to: "tramway/tramway-select_controller.js"',
          'pin "@tramway/table-row-preview", to: "tramway/table_row_preview_controller.js"',
          'pin "@tramway/checkbox", to: "tramway/ui_checkbox_controller.js"',
          'pin "@tramway/ui-checkbox", to: "tramway/ui_checkbox_controller.js"',
          'pin "@tramway/tooltip", to: "tramway/tooltip_controller.js"'
        ]
      end

      def single_quoted_legacy_importmap_pins
        [
          "pin '@tramway/tramway-select', to: 'tramway/tramway-select_controller.js'",
          "pin '@tramway/table-row-preview', to: 'tramway/table_row_preview_controller.js'",
          "pin '@tramway/checkbox', to: 'tramway/ui_checkbox_controller.js'",
          "pin '@tramway/ui-checkbox', to: 'tramway/ui_checkbox_controller.js'",
          "pin '@tramway/tooltip', to: 'tramway/tooltip_controller.js'"
        ]
      end

      def with_agents_update_fallback
        yield
      rescue StandardError => e
        say_status(:warning, "Skipping AGENTS.md update: #{e.message}")
      end
    end

    # Installs Tramway dependencies and app wiring for a host Rails app.
    class InstallGenerator < Rails::Generators::Base
      include InstallGeneratorHelpers
      include InstallGeneratorFontAwesomeHelpers
      include InstallGeneratorLayoutHelpers
      include InstallGeneratorSolidQueueHelpers

      desc 'Installs Tramway dependencies and Tailwind safelist configuration.'

      def ensure_agents_file
        with_agents_update_fallback do
          return create_file(agents_file_path, "#{codex_agents_instruction}\n") unless File.exist?(agents_file_path)

          content = File.read(agents_file_path)
          return if content.include?(codex_agents_instruction)

          updated = append_codex_agents_instruction(content)
          return if updated == content

          File.write(agents_file_path, updated, mode: 'w:UTF-8')
        end
      end

      def ensure_initializer
        path = File.join(destination_root, 'config/initializers/tramway.rb')
        return if File.exist?(path)

        create_file path, initializer_content
      end

      def ensure_dependencies
        missing_dependencies = gem_dependencies.reject do |dependency|
          gemfile_contains?(dependency[:name])
        end

        return if missing_dependencies.empty?

        append_to_file 'Gemfile', <<~GEMS

          # Tramway dependencies
          #{missing_dependencies.pluck(:declaration).join("\n")}

        GEMS
      end

      def ensure_tailwind_safelist
        return create_tailwind_config unless File.exist?(tailwind_config_path)

        source_entries = extract_safelist_entries(File.read(gem_tailwind_config_path))
        target_content = File.read(tailwind_config_path)
        target_entries = extract_safelist_entries(target_content)

        missing_entries = source_entries - target_entries
        return if missing_entries.empty?

        File.write(tailwind_config_path, insert_entries(target_content, missing_entries))
      end

      def ensure_tailwind_application_stylesheet
        path = tailwind_application_stylesheet_path
        FileUtils.mkdir_p(File.dirname(path))

        return create_file(path, TAILWIND_APPLICATION_STYLESHEET_CONTENT) unless File.exist?(path)

        content = File.read(path)
        updated = with_tramway_stylesheet_import(content)
        File.write(path, updated) if updated != content
      end

      def ensure_importmap_pin
        return unless File.exist?(importmap_path)

        content = remove_legacy_importmap_pins(File.read(importmap_path))
        missing_pins = importmap_tramway_pins.reject { |pin| content.include?(pin) }
        File.write(importmap_path, content) if content != File.read(importmap_path)
        return if missing_pins.empty?

        File.open(importmap_path, 'a') do |file|
          file.write("\n") unless content.empty? || content.end_with?("\n")
          file.write("#{missing_pins.join("\n")}\n")
        end
      end

      def ensure_stimulus_controller_registration
        return unless File.exist?(controllers_index_path)

        content = File.read(controllers_index_path)
        updated = append_missing_imports(content)
        updated = append_missing_registrations(updated)
        return if updated == content

        File.write(controllers_index_path, updated)
      end

      def ensure_trix_in_application_layout
        if File.exist?(application_layout_haml_path)
          ensure_font_awesome_in_haml_layout
          ensure_trix_in_haml_layout
        elsif File.exist?(application_layout_erb_path)
          ensure_font_awesome_in_erb_layout
          ensure_trix_in_erb_layout
        end
      end

      def ensure_navbar_sidebar_offset_in_application_layout
        ensure_navbar_sidebar_offset
      end

      def ensure_solid_queue_bulk_actions_queue
        return unless File.exist?(queue_yml_path)

        content = File.read(queue_yml_path)
        return if content.include?(TRAMWAY_SOLID_QUEUE_BULK_ACTIONS_QUEUE)

        updated = insert_tramway_solid_queue_worker(content)
        File.write(queue_yml_path, updated) if updated != content
      end
    end
  end
end
