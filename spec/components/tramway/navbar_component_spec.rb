# frozen_string_literal: true

require 'rails_helper'

describe Tramway::NavbarComponent, type: :component do
  context 'with title checks' do
    it 'renders title' do
      render_inline(described_class.new(title: 'Purple Magic'))

      expect(page).to have_text 'Purple Magic'
    end
  end

  context 'with mobile controls' do
    it 'renders a bottom close button for mobile menu' do
      render_inline(described_class.new(title: 'Purple Magic'))

      expect(page).to have_button 'Close'
      expect(page).not_to have_css '#mobile-menu-close-button', text: '⨯'
    end
  end

  context 'with desktop direction controls' do
    it 'defaults to the expanded vertical desktop layout' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      desktop_navbar_css = [
        '#desktop-navbar.tramway-navbar.tramway-navbar--bar.flex.flex-col.px-4.py-3.sm\\:px-6',
        '#desktop-navbar.md\\:fixed.md\\:left-0.md\\:top-0.md\\:z-40.md\\:w-72',
        '[data-expanded="true"]'
      ].join

      expect(page).to have_css desktop_navbar_css
      expect(page).to have_css '#desktop-navbar-header'
      expect(page).to have_css '#desktop-navbar-content'
      expect(page).to have_css '#desktop-navbar-toggle-button[aria-label="Collapse sidebar"]'
      expect(page).to have_css '.tramway-navbar-desktop-vertical'
    end

    it 'renders the mobile toggle on vertical navigation too' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css '#mobile-menu-button'
    end

    it 'renders the vertical items list inside the padded nav area' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css '#desktop-navbar-content ul.tramway-navbar-desktop-vertical-list'
    end

    it 'uses a left chevron icon when expanded' do
      render_inline(described_class.new(title: 'Purple Magic', left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css '#desktop-navbar-toggle-icon.fa.fa-chevron-left'
    end

    it 'renders the horizontal desktop root contract' do
      render_inline(
        described_class.new(
          title: 'Purple Magic',
          direction: :horizontal,
          left_items: ["<a href='/test'>Test</a>".html_safe]
        )
      )

      expect(page).to have_css '#desktop-navbar[data-direction="horizontal"]'
    end

    it 'renders separate left and right desktop groups when horizontal is requested' do
      render_inline(
        described_class.new(
          title: 'Purple Magic',
          direction: :horizontal,
          left_items: ["<a href='/test'>Test</a>".html_safe]
        )
      )

      expect(page).to have_css '#desktop-navbar > .flex > ul.hidden.md\\:flex.items-center.space-x-4:first-of-type'
      expect(page).to have_css '#desktop-navbar > .flex > ul.hidden.md\\:flex.items-center.space-x-4:last-of-type'
    end

    it 'keeps the mobile menu button available in horizontal mode' do
      render_inline(
        described_class.new(
          title: 'Purple Magic',
          direction: :horizontal,
          left_items: ["<a href='/test'>Test</a>".html_safe]
        )
      )

      expect(page).not_to have_css '#desktop-navbar-content'
      expect(page).not_to have_css '#desktop-navbar-toggle-button'
      expect(page).to have_css '#mobile-menu-button'
    end
  end

  context 'with mobile nav items' do
    it 'uses larger touch targets for nav items' do
      render_inline(described_class.new(left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css('#mobile-menu a[href="/test"]', text: 'Test')
    end
  end

  context 'with items checks' do
    it 'renders left items' do
      render_inline(described_class.new(left_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css 'nav'
    end

    it 'renders right items' do
      render_inline(described_class.new(right_items: ["<a href='/test'>Test</a>".html_safe]))

      expect(page).to have_css 'nav'
    end

    it 'renders left and right items' do
      links = ["<a href='/test'>Test</a>".html_safe]

      render_inline(described_class.new(right_items: links, left_items: links))

      expect(page).to have_css 'nav'
    end
  end

  context 'with brand configuration' do
    after { Tramway.config.navbar = {} }

    it 'renders the first letter of the title by default' do
      render_inline(described_class.new(title: 'Purple Magic'))

      expect(page).to have_css '.tramway-navbar__brand-icon', text: 'P'
      expect(page).not_to have_css '.tramway-navbar__brand-icon i'
    end

    it 'renders the configured icon instead of the letter' do
      Tramway.config.navbar = { title: 'Зона свободы', icon: 'fa-solid fa-heart', title_link: '/home' }

      render_inline(described_class.new)

      expect(page).to have_css '.tramway-navbar__brand-icon i.fa-solid.fa-heart[aria-hidden]'
      expect(page).not_to have_css '.tramway-navbar__brand-icon', text: 'З'
      expect(page).to have_css "a.tramway-navbar__brand[href='/home']", text: 'Зона свободы'
    end

    it 'prefers explicit options over the configuration' do
      Tramway.config.navbar = { title: 'Зона свободы', icon: 'fa-solid fa-heart', title_link: '/home' }

      render_inline(described_class.new(title: 'Other', icon: 'fa-solid fa-star', title_link: '/other'))

      expect(page).to have_css "a.tramway-navbar__brand[href='/other']", text: 'Other'
      expect(page).to have_css '.tramway-navbar__brand-icon i.fa-star'
      expect(page).not_to have_css 'i.fa-heart'
    end
  end
end
