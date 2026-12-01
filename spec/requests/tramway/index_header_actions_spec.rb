# frozen_string_literal: true

require 'rails_helper'

describe 'Index header actions', type: :request do
  it 'renders decorator header actions inside the page header, opposite the title' do
    allow(Tramway::BaseDecorator).to receive(:index_header_actions).and_return(lambda { |_collection|
      '<a id="extra">Extra</a>'.html_safe
    })

    get '/admin/articles'

    expect(response.body).to match(/tramway-page-header__top.*?<h1.*?<div class="tramway-actions">.*?id="extra"/m)
  end
end
