# frozen_string_literal: true

require 'tramway/navbar'

module Tramway
  module Helpers
    # Provides navbar helpers for ActionView
    module NavbarHelper
      def tramway_navbar(with_entities: true, direction: :vertical, **options)
        @tramway_navbar_direction = direction.presence&.to_sym || :vertical
        initialize_navbar(with_entities:)

        yield @navbar if block_given?

        options[:direction] = direction if options[:direction].nil?
        assign_navbar_items(options)

        render_navbar_component(options)
      end

      # Links Font Awesome 6 (configurable via `config.navbar.font_awesome_url`; blank disables it)
      def tramway_font_awesome_stylesheet
        url = Tramway.config.navbar.font_awesome_url.presence
        return unless url

        stylesheet_link_tag url, 'data-turbo-track': 'reload'
      end

      private

      def initialize_navbar(with_entities:)
        @navbar = Tramway::Navbar.new self, with_entities:
      end

      def assign_navbar_items(options)
        navbar_items = @navbar.items
        navbar_items.each do |(key, value)|
          case key
          when :left, :right
            :"#{key}_items"
          else
            key
          end => key_to_merge

          options.merge! key_to_merge => value
        end
      end

      def render_navbar_component(options)
        render(Tramway::NavbarComponent.new(**options))
      end
    end
  end
end
