# frozen_string_literal: true

module Tramway
  module Configs
    # Navbar brand settings: `Tramway.config.navbar`
    class Navbar < Dry::Struct
      # Font Awesome 6 (free). Entity icons and `nav.item icon:` use `fa-solid ...` classes that need it.
      DEFAULT_FONT_AWESOME_URL = 'https://cdnjs.cloudflare.com/ajax/libs/font-awesome/6.5.2/css/all.min.css'

      attribute? :title, Types::Coercible::String
      attribute? :icon, Types::Coercible::String
      attribute? :title_link, Types::Coercible::String
      attribute? :font_awesome_url, Types::Coercible::String.default(DEFAULT_FONT_AWESOME_URL)
    end
  end
end
