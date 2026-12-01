# frozen_string_literal: true

require 'rails_helper'
describe Tramway::Config do
  let(:config) { described_class.instance }

  describe '#entities=' do
    context 'when collection is not empty' do
      let(:entities) { %w[Podcast Episode] }

      before do
        config.entities = entities
      end

      it 'sets entities as an array of Tramway::Configs::Entity objects' do
        expect(config.entities).to be_an(Array)
        expect(config.entities.length).to eq(entities.length)
        expect(config.entities).to all(be_a(Tramway::Configs::Entity))
      end
    end
  end

  describe 'entities' do
    context 'with empty collection' do
      before do
        config.entities = []
      end

      it 'returns an empty array if no entities have been set' do
        expect(config.entities).to eq([])
      end
    end

    context 'with non-empty collection' do
      context 'when entities are default' do
        let(:entities) { %w[Podcast Episode] }

        before do
          config.entities = entities
        end

        it 'returns the previously set entities' do
          expect(config.entities.map(&:name)).to eq(entities)
        end
      end

      context 'with customized entities' do
        context 'when index page exists' do
          let(:entities) do
            [
              {
                name: :post,
                pages: [
                  {
                    action: :index,
                    scope: :published
                  }
                ]
              }
            ]
          end

          before do
            config.entities = entities
          end

          it 'returns the index page' do
            post_entity = config.entities.find { |entity| entity.name == 'post' }
            scope = post_entity.pages.find { |page| page.action == 'index' }.scope

            expect(scope).to eq 'published'
          end
        end
      end
    end
  end

  describe '#navbar' do
    after { config.navbar = {} }

    it 'is empty by default, with Font Awesome 6 enabled' do
      config.navbar = {}

      expect(config.navbar).to be_a(Tramway::Configs::Navbar)
      expect(config.navbar.title).to be_nil
      expect(config.navbar.icon).to be_nil
      expect(config.navbar.font_awesome_url).to eq(Tramway::Configs::Navbar::DEFAULT_FONT_AWESOME_URL)
    end

    it 'stores the configured brand' do
      config.navbar = { title: 'Зона свободы', icon: 'fa-solid fa-heart', title_link: '/home' }

      expect(config.navbar.title).to eq('Зона свободы')
      expect(config.navbar.icon).to eq('fa-solid fa-heart')
      expect(config.navbar.title_link).to eq('/home')
    end
  end
end
