# frozen_string_literal: true

require 'rails_helper'

describe 'Navbar brand on CRUD pages', type: :request do
  after { Tramway.config.navbar = {} }

  it 'shows Tramway and the first letter by default' do
    get '/admin/articles'

    expect(response.body).to match(/tramway-navbar__brand.*?Tramway/m)
    expect(response.body).to include('tramway-navbar__brand-icon')
  end

  it 'shows the configured title, brand icon and loads Font Awesome 6' do
    Tramway.config.navbar = { title: 'Зона свободы', icon: 'fa-solid fa-heart' }

    get '/admin/articles'

    expect(response.body).to include('Зона свободы')
    expect(response.body).to match(/tramway-navbar__brand-icon[^>]*>\s*<i[^>]*fa-solid fa-heart/)
    expect(response.body).to include(Tramway::Configs::Navbar::DEFAULT_FONT_AWESOME_URL)
    expect(response.body).to include('fa-solid fa-newspaper')
  end

  it 'does not load Font Awesome 6 when its url is blank' do
    Tramway.config.navbar = { font_awesome_url: '' }

    get '/admin/articles'

    expect(response.body).not_to include('font-awesome/6')
  end
end
