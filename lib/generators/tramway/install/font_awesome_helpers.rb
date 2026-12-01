# frozen_string_literal: true

module Tramway
  module Generators
    # nodoc
    module InstallGeneratorFontAwesomeHelpers
      FONT_AWESOME_HAML_LINE = '    = stylesheet_link_tag "font-awesome", "data-turbo-track": "reload"'
      FONT_AWESOME_ERB_LINE = '    <%= stylesheet_link_tag "font-awesome", "data-turbo-track": "reload" %>'
      FONT_AWESOME_6_HAML_LINE = '    = tramway_font_awesome_stylesheet'
      FONT_AWESOME_6_ERB_LINE = '    <%= tramway_font_awesome_stylesheet %>'

      private

      def font_awesome_already_present?(content)
        content.include?('stylesheet_link_tag "font-awesome"') ||
          content.include?("stylesheet_link_tag 'font-awesome'")
      end

      def ensure_font_awesome_in_haml_layout
        update_layout(application_layout_haml_path, /^\s+= stylesheet_link_tag "tailwind"[^\n]*\n/,
                      FONT_AWESOME_HAML_LINE, FONT_AWESOME_6_HAML_LINE)
      end

      def ensure_font_awesome_in_erb_layout
        update_layout(application_layout_erb_path, /^\s+<%= stylesheet_link_tag "tailwind"[^\n]*%>\n/,
                      FONT_AWESOME_ERB_LINE, FONT_AWESOME_6_ERB_LINE)
      end

      # Adds the bundled Font Awesome 4 stylesheet and the Font Awesome 6 one (`tramway_font_awesome_stylesheet`,
      # which the `fa-solid ...` navbar icons need), each only when it is missing.
      def update_layout(path, tailwind_line, font_awesome_line, font_awesome_6_line)
        content = File.read(path)
        updated = content
        updated = updated.sub(tailwind_line) { |match| "#{match}#{font_awesome_line}\n" } unless
          font_awesome_already_present?(updated)
        unless updated.include?('tramway_font_awesome_stylesheet')
          updated = updated.sub(/^[^\n]*stylesheet_link_tag ["']font-awesome["'][^\n]*\n/) do |match|
            "#{match}#{font_awesome_6_line}\n"
          end
        end
        File.write(path, updated) unless updated == content
      end
    end
  end
end
